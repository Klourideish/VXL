local stream = {}
stream.__index = stream

local shapes = {"line", "rect", "ellipse", "triangle"}
local slots = {5, 3, 1, 4, 9, 1, 1, 1, 1}
local maxOperations = 32000
local maxBatches = 9000

local function pack(operations)
    local bytes = 0
    for _, operation in operations do bytes += 1 + 2 * (#operation - 1) end
    local data, offset = buffer.create(bytes), 0
    for _, operation in operations do
        buffer.writeu8(data, offset, operation[1])
        offset += 1
        for i = 2, #operation do
            buffer.writeu16(data, offset, operation[i])
            offset += 2
        end
    end
    return data
end

local function unpackBatch(data)
    local operations, offset = {}, 0
    while offset < buffer.len(data) do
        local code = buffer.readu8(data, offset)
        local operation = table.create(slots[code + 1])
        operation[1] = code
        offset += 1
        for i = 2, slots[code + 1] do
            operation[i] = buffer.readu16(data, offset)
            offset += 2
        end
        operations[#operations + 1] = operation
    end
    return operations
end

function stream.new(canvas, paper, palette)
    local inks = table.clone(palette)
    inks[0] = paper
    return setmetatable({canvas = canvas, inks = inks, journal = {}, count = 0, sealed = false}, stream)
end

local function finish(self)
    if self.stroke then self.canvas:commit() end
    self.stroke = nil
end

function stream:seal()
    finish(self)
    self.sealed = true
end

local function validSequence(operations, open)
    for i, op in operations do
        local code = op[1]
        if code == 0 then
            if open then return false end
            open = true
        elseif code == 1 or code == 2 then
            if not open then return false end
            if code == 2 then open = false end
        elseif open or (code == 8 and i ~= #operations) then
            return false
        end
    end
    return #operations > 0
end

function stream:apply(sequence, operations)
    local accepted = #self.journal
    if self.sealed or sequence ~= accepted + 1
        or accepted >= maxBatches or self.count + #operations > maxOperations
        or not validSequence(operations, self.stroke ~= nil) then
        return accepted, self.sealed
    end
    local canvas, inks = self.canvas, self.inks
    for _, op in operations do
        local code = op[1]
        if code == 0 then
            canvas:begin()
            canvas:stroke(op[2], op[3], op[2], op[3], op[4], inks[op[5]])
            self.stroke = {x = op[2], y = op[3], width = op[4], ink = inks[op[5]]}
        elseif code == 1 then
            local brush = self.stroke
            canvas:stroke(brush.x, brush.y, op[2], op[3], brush.width, brush.ink)
            brush.x, brush.y = op[2], op[3]
        elseif code == 2 then
            finish(self)
        else
            if code == 3 then
                canvas:fill(op[2], op[3], inks[op[4]])
            elseif code == 4 then
                canvas:shape(shapes[op[2] + 1], op[3], op[4], op[5], op[6], op[7], inks[op[8]], op[9] == 1)
            elseif code == 5 then
                canvas:undo()
            elseif code == 6 then
                canvas:redo()
            elseif code == 7 then
                canvas:clear()
            elseif code == 8 then
                self:seal()
                break
            end
        end
    end
    local batch = pack(operations)
    self.journal[sequence] = batch
    self.count += #operations
    return sequence, self.sealed
end

function stream:after(sequence)
    local last = #self.journal
    if sequence >= last then return last, {}, true end
    local operations, heavy, acknowledged = {}, 0, sequence
    for next = sequence + 1, math.min(last, sequence + 24) do
        local batch = unpackBatch(self.journal[next])
        if #operations + #batch > 40 then break end
        local nextHeavy = heavy
        for _, op in batch do
            if op[1] >= 3 and op[1] <= 7 then nextHeavy += 1 end
        end
        if nextHeavy > 4 then break end
        table.move(batch, 1, #batch, #operations + 1, operations)
        heavy, acknowledged = nextHeavy, next
    end
    return acknowledged, operations, acknowledged == last
end

return table.freeze(stream)
