--!strict

local lobby = require("lobby")

export type Format = "ffa" | "team" | "asymmetric"
export type Phase = "intro" | "countdown" | "playing" | "results"
export type Participant = {id: number, slot: number, human: boolean, team: number, points: number, wins: number}
export type Placement = {id: number, rank: number, value: number, award: number}
export type Round = {
    id: string, number: number, seed: number, format: Format, phase: Phase,
    time: number, duration: number, remaining: number, countdown: number, results: {Placement},
}
export type Session = {
    players: {Participant}, seed: number, queue: {string}, cursor: number, roundNumber: number, roleCursor: number, round: Round?,
}
export type Award = (placement: Placement, format: Format, playerCount: number, tied: boolean) -> number

local function allocate(joined: {boolean}, size: number): {Participant}
    assert(size >= 1 and size <= 8 and size % 1 == 0, "party size must be an integer from 1 to 8")
    for slot, active in ipairs(joined) do
        if active then size = math.max(size, slot) end
    end
    assert(size <= 8, "party cannot contain slots above eight")
    local players = table.create(size)
    for _, entry in ipairs(lobby.roster(joined, {teams = 1, minimum_per_team = size})) do
        if not entry.bot then
            local slot = entry.slot
            players[slot] = {id = slot, slot = slot, human = true, team = 0, points = 0, wins = 0}
        end
    end
    for id = 1, size do
        if players[id] == nil then
            players[id] = {id = id, slot = 0, human = false, team = 0, points = 0, wins = 0}
        end
    end
    return players
end

local function new(players: {Participant}, seed: number): Session
    assert(#players >= 1 and #players <= 8, "a party needs one to eight participants")
    local normalized = math.floor(seed) % 2147483646 + 1
    return {players = players, seed = normalized, queue = {}, cursor = 0, roundNumber = 0, roleCursor = normalized % #players}
end

local function random(session: Session): number
    session.seed = session.seed * 48271 % 2147483647
    return (session.seed - 1) / 2147483646
end

local function shuffle<T>(session: Session, items: {T}): {T}
    local deck = table.clone(items)
    for i = #deck, 2, -1 do
        local j = 1 + math.floor(random(session) * i)
        deck[i], deck[j] = deck[j], deck[i]
    end
    return deck
end

local function schedule(session: Session, ids: {string}, count: number)
    assert(count >= 0 and count % 1 == 0 and (count == 0 or #ids > 0), "invalid event schedule")
    local seen = {}
    for _, id in ipairs(ids) do
        assert(not seen[id], "event IDs must be unique")
        seen[id] = true
    end
    local queue = table.create(count)
    while #queue < count do
        local deck = shuffle(session, ids)
        if #deck > 1 and deck[1] == queue[#queue] then
            deck[1], deck[2] = deck[2], deck[1]
        end
        for _, id in ipairs(deck) do
            table.insert(queue, id)
            if #queue == count then break end
        end
    end
    session.queue, session.cursor = queue, 0
end

local function nextEvent(session: Session): string?
    local id = session.queue[session.cursor + 1]
    if id then session.cursor += 1 end
    return id
end

local function beginRound(session: Session, id: string, duration: number, format: Format, countdown: number?): Round
    assert(session.round == nil or session.round.phase == "results", "settle the active round before opening another")
    assert(duration > 0 and duration < math.huge and (countdown == nil or (countdown >= 0 and countdown < math.huge)),
        "round duration and countdown must be finite")
    assert(format == "ffa" or format == "team" or format == "asymmetric", "invalid party round format")
    local count = #session.players
    assert(count >= 2 or format == "ffa", "team formats need at least two participants")
    session.roundNumber += 1
    local shift = (session.roundNumber - 1) // 2
    if format == "asymmetric" then
        shift = -session.roleCursor
        session.roleCursor = (session.roleCursor + 1) % count
    end
    for index, player in ipairs(session.players) do
        local seat = (index - 1 + shift) % count
        player.team = if format == "ffa" then 0
            elseif format == "asymmetric" then (if seat == 0 then 1 else 2)
            else (seat + seat // 2) % 2 + 1
    end
    local round: Round = {
        id = id, number = session.roundNumber, seed = math.floor(random(session) * 2147483646) + 1,
        format = format, phase = "intro", time = 0, duration = duration,
        remaining = countdown or 3, countdown = countdown or 3, results = {},
    }
    session.round = round
    return round
end

local function advance(round: Round, dt: number, ready: boolean?): Phase
    if round.phase == "intro" and ready then
        round.phase = if round.countdown == 0 then "playing" else "countdown"
    elseif round.phase == "countdown" then
        round.remaining = math.max(0, round.remaining - dt)
        if round.remaining < 0.000001 then
            round.remaining, round.phase = 0, "playing"
        end
    elseif round.phase == "playing" then
        round.time = math.min(round.duration, round.time + dt)
        if round.duration - round.time < 0.000001 then round.time = round.duration end
    end
    return round.phase
end

local function rank(values: {number}): {Placement}
    local placements = table.create(#values)
    for id, value in ipairs(values) do
        assert(value == value and math.abs(value) < math.huge, "score must be finite")
        placements[id] = {id = id, rank = 1, value = value, award = 0}
    end
    table.sort(placements, function(a, b)
        if a.value == b.value then return a.id < b.id end
        return a.value > b.value
    end)
    for index = 2, #placements do
        if placements[index - 1].value == placements[index].value then
            placements[index].rank = placements[index - 1].rank
        else
            placements[index].rank = index
        end
    end
    return placements
end

local function settle(session: Session, values: {number}, award: Award?): {Placement}?
    local round = session.round
    if not round or round.phase ~= "playing" then return nil end
    local count = #session.players
    assert(#values == count, "a round needs one score per participant")
    local results = rank(values)
    local tied = results[1].value == results[count].value
    for _, placement in ipairs(results) do
        local amount = if award then award(placement, round.format, count, tied) else count - placement.rank + 1
        assert(amount == amount and math.abs(amount) < math.huge, "award must be finite")
        placement.award = amount
    end
    for _, placement in ipairs(results) do
        local player = session.players[placement.id]
        player.points += placement.award
        if placement.rank == 1 and not tied then player.wins += 1 end
    end
    round.results, round.phase = results, "results"
    return results
end

return table.freeze({
    allocate = allocate, new = new, random = random, shuffle = shuffle, schedule = schedule,
    next_event = nextEvent, begin_round = beginRound, advance = advance, rank = rank, settle = settle,
})
