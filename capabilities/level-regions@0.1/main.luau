--!strict

export type RegionDefinition = {length: number, rise: number?, checkpoint: boolean?}
export type LevelRegion = {index: number, left: number, right: number, start_y: number, end_y: number}
export type LevelRegions = {regions: {LevelRegion}, checkpoints: {LevelRegion}, left: number, right: number}
export type SignalBus = {
    read: (SignalBus, string) -> boolean,
    write: (SignalBus, string, boolean) -> boolean,
    snapshot: (SignalBus) -> {[string]: boolean},
}

local function compile(definitions: {RegionDefinition}, startX: number?, startY: number?): LevelRegions
    assert(#definitions > 0, "provide at least one level region")
    local regions, checkpoints = {}, {}
    local x, y = startX or 0, startY or 0
    assert(math.abs(x) < math.huge and math.abs(y) < math.huge, "invalid region origin")
    for index, definition in ipairs(definitions) do
        local length, rise = definition.length, definition.rise or 0
        assert(length > 0 and length < math.huge and math.abs(rise) < math.huge, "invalid region dimensions")
        assert(x + length > x and x + length < math.huge and math.abs(y + rise) < math.huge,
            "region boundaries must be finite and strictly increasing")
        local region = {index = index, left = x, right = x + length, start_y = y, end_y = y + rise}
        regions[index] = region
        if index == 1 or definition.checkpoint then table.insert(checkpoints, region) end
        x, y = region.right, region.end_y
    end
    return {regions = regions, checkpoints = checkpoints, left = startX or 0, right = x}
end

local function locate(level: LevelRegions, x: number): LevelRegion
    local lo, hi = 1, #level.regions
    while lo < hi do
        local middle = math.floor((lo + hi) * 0.5)
        if x < level.regions[middle].right then hi = middle else lo = middle + 1 end
    end
    return level.regions[lo]
end

local function signals(initial: {[string]: boolean}?): SignalBus
    local values: {[string]: boolean} = if initial then table.clone(initial) else {}
    return {
        read = function(_, channel) return values[channel] == true end,
        write = function(_, channel, value)
            local changed = (values[channel] == true) ~= value
            if value then values[channel] = true else values[channel] = nil end
            return changed
        end,
        snapshot = function() return table.clone(values) end,
    }
end

return table.freeze({compile = compile, locate = locate, signals = signals})
