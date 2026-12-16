local function numeric(text)
    local value = tonumber(text)
    if value and value == value and math.abs(value) < math.huge then return value end
    return nil
end

local function lines(text, header)
    if type(text) ~= "string" then return nil, "File is missing" end
    local first, rest = string.match(text, "^([^\r\n]*)\r?\n?(.*)$")
    if first ~= header then return nil, "Unsupported beatmap header" end
    return string.gmatch(rest, "[^\r\n]+")
end

local function chart(text, lanes, duration)
    local iter, err = lines(text, "VXLCHART\t1")
    if not iter then return nil, err end
    local notes, lastTime, lastLane = {}, -1, 0
    for line in iter do
        local millis, lane = string.match(line, "^(%d+)\t(%d+)$")
        local t, n = numeric(millis), numeric(lane)
        if not t or not n or t > duration * 1000 + 1 or n < 1 or n > lanes or t < lastTime
            or (t == lastTime and n <= lastLane) or #notes >= 10000 then
            return nil, string.format("Invalid or unordered note at row %d", #notes + 2)
        end
        notes[#notes + 1] = {t = t / 1000, lane = n}
        lastTime, lastLane = t, n
    end
    return notes
end

local function encode(notes)
    local rows = {"VXLCHART\t1"}
    for _, note in ipairs(notes) do
        rows[#rows + 1] = string.format("%d\t%d", math.round(note.t * 1000), note.lane)
    end
    return table.concat(rows, "\n") .. "\n"
end

local function grid(text, duration)
    local iter, err = lines(text, "VXLBEAT\t1")
    if not iter then return nil, err end
    local beats, sections, row = {}, {}, 1
    for line in iter do
        row += 1
        local kind, millis, value = string.match(line, "^([BS])\t(%d+)\t([^\t]+)$")
        local t = numeric(millis)
        local target = if kind == "B" then beats else sections
        if not t or t > duration * 1000 + 1 or (target[#target] and t <= target[#target].t * 1000 + 0.01) then
            return nil, string.format("Invalid or unordered marker at row %d", row)
        end
        if kind == "B" then
            local strength = numeric(value)
            if not strength or strength < 0 or strength > 1 then return nil, "Beat strength must be 0–1" end
            beats[#beats + 1] = {t = t / 1000, strength = strength}
        else
            sections[#sections + 1] = {t = t / 1000, name = value}
        end
    end
    return {beats = beats, sections = sections}
end

local function lowerBound(rows, time)
    local lo, hi = 1, #rows + 1
    while lo < hi do
        local mid = math.floor((lo + hi) / 2)
        if rows[mid].t < time then lo = mid + 1 else hi = mid end
    end
    return lo
end

local function phase(beats, time, period)
    local nextBeat = lowerBound(beats, time + 0.000001)
    local last, following = beats[nextBeat - 1], beats[nextBeat]
    if last and following then
        return math.clamp((time - last.t) / (following.t - last.t), 0, 1), last.strength, nextBeat - 1
    end
    local anchor = last or following
    local elapsed = (time - (if anchor then anchor.t else 0)) / period
    return elapsed % 1, if anchor then anchor.strength else 0, nextBeat - 1 + math.floor(elapsed)
end

return table.freeze({chart = chart, encode = encode, grid = grid, lower_bound = lowerBound, phase = phase})
