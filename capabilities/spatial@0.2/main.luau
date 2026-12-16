--!strict

type Entry = {x: number, y: number, right: number, bottom: number, value: any, seen: number}
export type Grid = {
    size: number,
    rows: {[number]: {[number]: {Entry}}},
    entries: {Entry},
    stamp: number,
}

local function cell(size: number, coordinate: number): number
    local key = math.floor(coordinate / size)
    assert(math.abs(key) < 2 ^ 52, "coordinate is outside the spatial grid range")
    return key
end

local function new(cellSize: number): Grid
    assert(cellSize > 0 and cellSize < math.huge, "cell size must be finite and positive")
    return {size = cellSize, rows = {}, entries = {}, stamp = 0}
end

local function clear(grid: Grid)
    table.clear(grid.rows)
    table.clear(grid.entries)
    grid.stamp = 0
end

local function insert(grid: Grid, x: number, y: number, width: number, height: number, value: any)
    assert(width >= 0 and height >= 0 and value ~= nil, "expected nonnegative extents and a value")
    local right, bottom = x + width, y + height
    local size = grid.size
    local firstX, lastX = cell(size, x), cell(size, right)
    local firstY, lastY = cell(size, y), cell(size, bottom)
    assert((lastX - firstX + 1) * (lastY - firstY + 1) <= 65536, "entry spans too many cells")
    local entry = {x = x, y = y, right = right, bottom = bottom, value = value, seen = 0}
    table.insert(grid.entries, entry)
    for cellY = firstY, lastY do
        local row = grid.rows[cellY]
        if not row then
            row = {}
            grid.rows[cellY] = row
        end
        for cellX = firstX, lastX do
            local bucket = row[cellX]
            if not bucket then
                bucket = {}
                row[cellX] = bucket
            end
            table.insert(bucket, entry)
        end
    end
end

local function query(grid: Grid, left: number, top: number, right: number, bottom: number, out: {any}?): {any}
    assert(left <= right and top <= bottom, "query bounds must be ordered")
    local result = out or {}
    table.clear(result)
    grid.stamp += 1
    local stamp, size = grid.stamp, grid.size
    local firstX, lastX = cell(size, left), cell(size, right)
    local firstY, lastY = cell(size, top), cell(size, bottom)
    local function collect(entries: {Entry})
        for _, entry in entries do
            if entry.seen ~= stamp then
                entry.seen = stamp
                if entry.x <= right and entry.right >= left and entry.y <= bottom and entry.bottom >= top then
                    table.insert(result, entry.value)
                end
            end
        end
    end
    -- Wide queries scan entries instead of visiting empty cells.
    if (lastX - firstX + 1) * (lastY - firstY + 1) > math.max(64, #grid.entries * 4) then
        collect(grid.entries)
    else
        for cellY = firstY, lastY do
            local row = grid.rows[cellY]
            if not row then continue end
            for cellX = firstX, lastX do
                local bucket = row[cellX]
                if bucket then collect(bucket) end
            end
        end
    end
    return result
end

return table.freeze({new = new, clear = clear, insert = insert, query = query})
