--!strict

type Key = string | number
export type Codec = {
    decode: (payload: string) -> (any, string?),
    encode: (data: any) -> (string?, string?),
}

local function read<T>(defaults: T, codec: {decode: (string) -> (any, string?)}): (T, string?)
    local payload, errorMessage = vxl.save_read()
    if not payload then return defaults, errorMessage end
    local data, decodeError = codec.decode(payload)
    if data == nil then return defaults, decodeError end
    return data, decodeError
end

local function write(data: any, codec: {encode: (any) -> (string?, string?)}): (boolean, string?)
    local payload, errorMessage = codec.encode(data)
    if not payload then return false, errorMessage or "save encoder returned no data" end
    return vxl.save_write(payload)
end

local function json(schema: number, migrate: ((data: any, oldSchema: number) -> (any, string?))?): Codec
    assert(schema >= 1 and schema <= 2147483647 and schema % 1 == 0, "schema must be a positive integer")
    return {
        encode = function(data)
            return vxl.json_encode({schema = schema, data = data})
        end,
        decode = function(payload)
            local envelope, errorMessage = vxl.json_decode(payload)
            if errorMessage then return nil, errorMessage end
            if type(envelope) ~= "table" or envelope.data == nil or type(envelope.schema) ~= "number"
                or envelope.schema < 1 or envelope.schema > schema or envelope.schema % 1 ~= 0
            then
                return nil, "invalid or unsupported save schema"
            end
            if migrate then return migrate(envelope.data, envelope.schema) end
            if envelope.schema ~= schema then return nil, "save needs a schema migration" end
            return envelope.data, nil
        end,
    }
end

local function unlocked(cleared: {[any]: boolean}, requires: (Key | {Key})?): boolean
    if requires == nil then return true end
    if type(requires) ~= "table" then return cleared[requires] == true end
    for _, stage in requires do
        if cleared[stage] ~= true then return false end
    end
    return true
end

local function checkpoint(checkpoints: {[any]: number}, stage: Key, ordinal: number): boolean
    if ordinal <= (checkpoints[stage] or 0) then return false end
    checkpoints[stage] = ordinal
    return true
end

local function bit(index: number): number
    assert(index >= 1 and index <= 32 and index % 1 == 0, "collectible index must be 1 through 32")
    return bit32.lshift(1, index - 1)
end

local function has(mask: number, index: number): boolean
    return bit32.band(mask, bit(index)) ~= 0
end

local function collect(mask: number, index: number): (number, boolean)
    local flag = bit(index)
    return bit32.bor(mask, flag), bit32.band(mask, flag) == 0
end

local function count(mask: number): number
    mask = bit32.band(mask, 0xFFFFFFFF)
    local total = 0
    while mask ~= 0 do
        mask = bit32.band(mask, mask - 1)
        total += 1
    end
    return total
end

local function charge(value: number, active: boolean, dt: number, seconds: number, decay: number): (number, boolean)
    assert(dt >= 0 and seconds > 0 and decay >= 0, "invalid charge timing")
    local nextValue = if active then math.min(1, value + dt / seconds) else math.max(0, value - dt * decay)
    return nextValue, value < 1 and nextValue == 1
end

return table.freeze({
    read = read, write = write, json = json, unlocked = unlocked, checkpoint = checkpoint,
    has = has, collect = collect, count = count, charge = charge,
})
