--!strict

export type Action = "up" | "down" | "left" | "right" | "a" | "b" | "x" | "y"
    | "lb" | "rb" | "start" | "select"
export type LobbyOptions = {
    join: Action?,
    leave: Action?,
    start: Action?,
    locked_slot: number?,
}
export type RosterOptions = {
    teams: number?,
    minimum_per_team: number?,
    fill_even: boolean?,
}
export type RosterEntry = {slot: number, team: number, lane: number, bot: boolean}

local function whole(value: number, minimum: number, maximum: number): boolean
    return value >= minimum and value <= maximum and value % 1 == 0
end

local function new(slots: number, initialSlot: number?): {boolean}
    assert(whole(slots, 1, 8), "lobby slot count must be an integer from 1 to 8")
    local joined = table.create(slots, false)
    if initialSlot then
        assert(whole(initialSlot, 1, slots), "initial slot is outside the lobby")
        joined[initialSlot] = true
    end
    return joined
end

local function poll(
    joined: {boolean},
    pressed: (number, Action) -> boolean,
    options: LobbyOptions?,
    onChange: ((number, boolean) -> ())?
): number?
    local join: Action, leave: Action, start: Action = "a", "b", "start"
    if options then
        join = options.join or join
        leave = options.leave or leave
        start = options.start or start
    end
    local locked = if options then options.locked_slot else nil
    for slot, active in ipairs(joined) do
        if pressed(slot, join) and not active then
            joined[slot] = true
            if onChange then onChange(slot, true) end
        elseif active and slot ~= locked and pressed(slot, leave) then
            joined[slot] = false
            if onChange then onChange(slot, false) end
        end
    end
    for slot, active in ipairs(joined) do
        if active and pressed(slot, start) then return slot end
    end
    return nil
end

local function roster(joined: {boolean}, options: RosterOptions?): {RosterEntry}
    local teams = (if options then options.teams else nil) or 2
    local minimum = (if options then options.minimum_per_team else nil) or 0
    assert(whole(teams, 1, 8) and whole(minimum, 0, 8), "invalid roster size")
    local fillEven = options == nil or options.fill_even ~= false
    local members: {RosterEntry} = {}
    local function add(slot: number)
        local index = #members
        members[index + 1] = {slot = slot, team = index % teams + 1, lane = index // teams + 1, bot = slot == 0}
    end
    for slot, active in ipairs(joined) do
        if active then add(slot) end
    end
    local total = math.max(#members, minimum * teams)
    if fillEven then total = math.ceil(total / teams) * teams end
    while #members < total do add(0) end
    return members
end

return table.freeze({new = new, poll = poll, roster = roster})
