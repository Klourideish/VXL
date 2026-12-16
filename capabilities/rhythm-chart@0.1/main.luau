-- rhythm-chart@0.1: turns a musical analysis (beats, accents, energy, sections) into playable
-- choreography for any lane vocabulary. The game describes its lanes and the physical or
-- manual cost of moving between them; this module decides when notes fall and which lane each
-- note uses. It never plays audio and never judges input.
local beatmap = require("beatmap")

local Chart = {}

local function lcg(seed)
    local state = math.floor(seed or 1) % 2147483647
    if state <= 0 then state += 2147483646 end
    return function()
        state = (state * 48271) % 2147483647
        return state / 2147483647
    end
end

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- First index whose time is at least `t` in a plain ascending list of seconds.
local function firstAtLeast(list, t)
    local lo, hi = 1, #list + 1
    while lo < hi do
        local mid = (lo + hi) // 2
        if list[mid] < t then lo = mid + 1 else hi = mid end
    end
    return lo
end

-- Section lookup for a time.
local function sectionAt(sections, t)
    local found = sections[1]
    for _, s in sections do
        if s.t <= t + 1e-6 then found = s else break end
    end
    return found
end

--[[
analysis: music-library analysis (beats, strength, half, quarter, bar, energy, sections, duration, period).
options:
  lanes      = {{id, weight?, accent? (0..1), level? (0..1), mirror? (lane id)}, ...}
  transition = function(previous, next, gap, difficulty) -> cost (number) or nil to forbid
  difficulty = 0..1
  density    = notes per beat at full energy (default derived from difficulty)
  minGap     = minimum seconds between notes (default derived from difficulty)
  halves     = allow off-beat notes (default difficulty >= .55)
  hold       = {lane, minBeats = 4, maxBeats = 8, count = 3, prepare = 2 (beats of clear space)}
  leadIn     = seconds before the first note (default 3)
  tail       = seconds kept clear at the end (default 2)
  seed       = number
  pause      = optional function called between steps; a caller running generate inside a
               coroutine may yield there to spread the work over several frames
returns {notes = {{t, lane, beat, accent}}, holds = {{t0, t1, lane, pulses = {t...}}}, stats}
]]
function Chart.generate(analysis, options)
    local beats, strength = analysis.beats, analysis.strength
    local half, quarter = analysis.half or {}, analysis.quarter or {}
    local bar, energy = analysis.bar or {}, analysis.energy or {}
    local sections = analysis.sections or {{t = 0, label = "Groove", energy = .6}}
    local difficulty = clamp(options.difficulty or .5, 0, 1)
    local period = analysis.period or ((beats[#beats] - beats[1]) / math.max(1, #beats - 1))
    local minGap = options.minGap or (0.85 - 0.55 * difficulty)
    local density = options.density or (0.35 + 0.8 * difficulty)
    local allowHalves = if options.halves == nil then difficulty >= .55 else options.halves
    local leadIn, tail = options.leadIn or 3, options.tail or 2
    local random = lcg(options.seed or 12345)
    local pause = options.pause or function() end
    local lanes = {}
    for _, lane in options.lanes do
        if (lane.level or 0) <= difficulty + 1e-6 then lanes[#lanes + 1] = lane end
    end
    assert(#lanes > 0, "rhythm-chart needs at least one lane at this difficulty")
    local laneById = {}
    for _, lane in lanes do laneById[lane.id] = lane end

    -- Music starts where the energy first rises meaningfully; never chart silence.
    local first = 1
    for i = 1, #beats do
        if beats[i] >= leadIn and (energy[i] or 1) > .12 then first = i break end
    end
    local finish = analysis.duration - tail

    -- 1. Holds (sustained sequences) at musical lift-off points.
    local holds = {}
    local holdSpec = options.hold
    if holdSpec then
        local candidates = {}
        for k, s in sections do
            local nextSection = sections[k + 1]
            local liftOff = nextSection and (nextSection.label == "Chorus" or nextSection.label == "Drop")
                and nextSection.energy > s.energy + .05
            if liftOff and nextSection.t > leadIn + 4 * period and nextSection.t < finish - 8 * period then
                candidates[#candidates + 1] = {at = nextSection.t, score = nextSection.energy - s.energy + .2, ending = true}
            elseif s.label == "Drop" and s.t > leadIn + 4 * period and s.t < finish - 10 * period then
                candidates[#candidates + 1] = {at = s.t, score = s.energy, ending = false}
            end
        end
        table.sort(candidates, function(a, b) return a.score > b.score end)
        local count = holdSpec.count or 3
        local maxBeats = holdSpec.maxBeats or 8
        local minBeats = holdSpec.minBeats or 4
        local span = math.round(minBeats + (maxBeats - minBeats) * difficulty)
        span = math.max(minBeats, span - span % 2)
        for _, c in candidates do
            if #holds >= count then break end
            -- A build-up hold ends on the downbeat of the chorus; a drop hold starts on it.
            local anchor = firstAtLeast(beats, c.at - 1e-3)
            local startIndex = if c.ending then anchor - span else anchor
            local endIndex = startIndex + span
            if startIndex >= first and endIndex <= #beats and beats[endIndex] < finish then
                local clash = false
                for _, h in holds do
                    if beats[startIndex] < h.t1 + 8 * period and beats[endIndex] > h.t0 - 8 * period then clash = true end
                end
                if not clash then
                    local pulses = {}
                    for i = startIndex, endIndex - 1 do pulses[#pulses + 1] = beats[i] end
                    holds[#holds + 1] = {t0 = beats[startIndex], t1 = beats[endIndex], lane = holdSpec.lane, pulses = pulses,
                        first = startIndex, last = endIndex}
                end
            end
        end
        table.sort(holds, function(a, b) return a.t0 < b.t0 end)
    end
    local prepare = (holdSpec and holdSpec.prepare or 2) * period
    local function blocked(t)
        for _, h in holds do
            if t > h.t0 - prepare - 1e-3 and t < h.t1 + period * .9 then return true end
        end
        return false
    end

    -- 2. Rhythm: choose note times bar by bar, reusing patterns for repeated sections.
    local slots = {}
    local phraseMemory = {}
    local sectionCount = {}
    local currentSection, phraseInSection, barInPhrase = nil, 0, 0
    local i = first
    -- Align to the next downbeat so patterns sit on bar lines.
    while i <= #beats and bar[i] and bar[i] ~= 1 do i += 1 end
    while i <= #beats do
        pause()
        local barStart = i
        local barEnd = math.min(#beats, i + 3)
        local t0 = beats[barStart]
        if t0 >= finish then break end
        local section = sectionAt(sections, t0)
        if section ~= currentSection then
            currentSection = section
            sectionCount[section.label] = (sectionCount[section.label] or 0) + 1
            phraseInSection, barInPhrase = 0, 0
        end
        if barInPhrase == 0 or barInPhrase == 4 then phraseInSection += 1 end
        barInPhrase = barInPhrase % 4 + 1
        local phraseId = section.label .. "#" .. sectionCount[section.label] .. ":" .. phraseInSection
        local key = section.label .. ":" .. phraseInSection .. ":" .. barInPhrase
        local remembered = phraseMemory[key]
        local barEnergy = 0
        for k = barStart, barEnd do barEnergy += energy[k] or .5 end
        barEnergy /= (barEnd - barStart + 1)
        local positions
        if remembered and math.abs(remembered.energy - barEnergy) < .2 then
            positions = remembered.positions
        else
            -- Candidate positions within the bar in beats from the bar start.
            local candidates = {}
            for k = barStart, barEnd do
                local b = k - barStart
                local downbeat = (bar[k] == 1)
                local s = (strength[k] or .5) + (if downbeat then .35 elseif bar[k] == 3 then .15 else 0)
                candidates[#candidates + 1] = {pos = b, score = s + random() * .08}
                if allowHalves and (half[k] or 0) > .35 then
                    candidates[#candidates + 1] = {pos = b + .5, score = (half[k] or 0) * .85 + random() * .05}
                end
                if difficulty > .85 and (quarter[k] or 0) > .6 then
                    candidates[#candidates + 1] = {pos = b + .25, score = (quarter[k] or 0) * .6}
                end
            end
            table.sort(candidates, function(a, b) return a.score > b.score end)
            local want = density * (0.45 + 0.9 * barEnergy) * 4
            if section.label == "Break" or section.label == "Intro" or section.label == "Outro" then want *= .6 end
            if barInPhrase == 4 then want *= 1.15 end
            want = math.max(1, math.floor(want + random() * .9))
            positions = {}
            for _, c in candidates do
                if #positions >= want then break end
                local ok = true
                for _, p in positions do
                    if math.abs(p - c.pos) * period < minGap - 1e-3 then ok = false break end
                end
                if ok then positions[#positions + 1] = c.pos end
            end
            table.sort(positions)
            phraseMemory[key] = {positions = positions, energy = barEnergy}
        end
        for index, p in positions do
            local whole = math.floor(p)
            local k = barStart + whole
            if k <= #beats then
                local base = beats[k]
                local nextBeat = beats[k + 1] or (base + period)
                local t = base + (nextBeat - base) * (p - whole)
                local accent = if p == whole then (strength[k] or .5) + (if bar[k] == 1 then .25 else 0) else (half[k] or .3) * .7
                if t < finish and not blocked(t) and (#slots == 0 or t - slots[#slots].t >= minGap - 1e-3) then
                    slots[#slots + 1] = {t = t, beat = k + (p - whole), accent = clamp(accent, 0, 1),
                        pattern = key .. ":" .. index, phrase = phraseId, mirrorPhrase = barInPhrase == 3}
                end
            end
        end
        i = barStart + 4
    end

    -- 3. Lanes: a beam search over the whole chart that minimises the game's transition cost,
    -- discourages monotony and matches strong accents to emphatic lanes. Repeated phrases keep
    -- their choreography where the transitions allow it.
    local transition = options.transition or function() return 0 end
    local BEAM = 28
    local memory = {}
    local chosen = {}
    local history = {}
    local n = 1
    while n <= #slots do
        local phrase = slots[n].phrase
        local last = n
        while last + 1 <= #slots and slots[last + 1].phrase == phrase do last += 1 end
        local beam = {{cost = 0, lanes = table.clone(history), fixed = #history}}
        for k = n, last do
            pause()
            local slot = slots[k]
            local gap = if k > 1 then slot.t - slots[k - 1].t else 99
            local preferred = memory[slot.pattern]
            local nextBeam = {}
            for _, path in beam do
                local h = path.lanes
                local previous = h[#h]
                for _, lane in lanes do
                    local cost = 0
                    if previous then
                        local step = transition(laneById[previous], lane, gap, difficulty)
                        if step == nil then cost = nil else cost += step end
                    end
                    if cost then
                        cost += (1 - (lane.weight or 1)) * .6
                        cost += math.abs((lane.accent or .5) - slot.accent) * .9
                        for back = 1, math.min(4, #h) do
                            if h[#h - back + 1] == lane.id then cost += (5 - back) * .22 end
                        end
                        if #h >= 2 and h[#h] == lane.id and h[#h - 1] == lane.id then cost += 3 end
                        -- A repeated phrase keeps its choreography so players can learn it.
                        if preferred then cost += if preferred == lane.id then -1.6 else .5 end
                        if slot.mirrorPhrase and #h >= 3 then
                            local echo = laneById[h[#h - 2]]
                            if echo and echo.mirror == lane.id then cost -= .35 end
                        end
                        cost += random() * .12
                        local copy = table.clone(h)
                        copy[#copy + 1] = lane.id
                        nextBeam[#nextBeam + 1] = {cost = path.cost + cost, lanes = copy, fixed = path.fixed}
                    end
                end
            end
            if #nextBeam == 0 then
                slot.dropped = true
            else
                table.sort(nextBeam, function(a, b) return a.cost < b.cost end)
                beam = {}
                for b = 1, math.min(BEAM, #nextBeam) do beam[b] = nextBeam[b] end
            end
        end
        local best = beam[1]
        local pick = best.fixed
        for k = n, last do
            if not slots[k].dropped then
                pick += 1
                chosen[k] = best.lanes[pick]
                if not memory[slots[k].pattern] then memory[slots[k].pattern] = chosen[k] end
            end
        end
        history = {}
        for b = math.max(1, #best.lanes - 3), #best.lanes do history[#history + 1] = best.lanes[b] end
        n = last + 1
    end
    local notes = {}
    for k, slot in ipairs(slots) do
        if chosen[k] then
            notes[#notes + 1] = {t = slot.t, lane = chosen[k], beat = slot.beat, accent = slot.accent}
        end
    end
    local counts = {}
    for _, note in notes do counts[note.lane] = (counts[note.lane] or 0) + 1 end
    return {notes = notes, holds = holds, stats = {notes = #notes, holds = #holds, lanes = counts,
        perMinute = #notes / math.max(1, (analysis.duration - leadIn) / 60)}}
end

-- Encodes notes and hold pulses as a beatmap lane chart. Hold pulses use the hold lane and are
-- grouped back into sequences by `decode`.
function Chart.encode(result)
    local rows = {}
    for _, n in result.notes do rows[#rows + 1] = {t = n.t, lane = n.lane} end
    for _, h in result.holds do
        for _, t in h.pulses do rows[#rows + 1] = {t = t, lane = h.lane} end
        rows[#rows + 1] = {t = h.t1, lane = h.lane}
    end
    table.sort(rows, function(a, b)
        local ta, tb = math.round(a.t * 1000), math.round(b.t * 1000)
        if ta ~= tb then return ta < tb end
        return a.lane < b.lane
    end)
    local unique, last = {}, nil
    for _, r in rows do
        local key = math.round(r.t * 1000) .. ":" .. r.lane
        if key ~= last then unique[#unique + 1] = r end
        last = key
    end
    return beatmap.encode(unique)
end

function Chart.decode(text, laneCount, duration, holdLane, period)
    local rows, err = beatmap.chart(text, laneCount, duration)
    if not rows then return nil, err end
    local notes, holds = {}, {}
    local run = nil
    local function close()
        if run and #run >= 3 then
            local pulses = {}
            for k = 1, #run - 1 do pulses[k] = run[k] end
            holds[#holds + 1] = {t0 = run[1], t1 = run[#run], lane = holdLane, pulses = pulses}
        end
        run = nil
    end
    for _, r in rows do
        if holdLane and r.lane == holdLane then
            if run and r.t - run[#run] <= period * 1.6 then run[#run + 1] = r.t
            else close(); run = {r.t} end
        else
            notes[#notes + 1] = {t = r.t, lane = r.lane}
        end
    end
    close()
    return {notes = notes, holds = holds}
end

return Chart
