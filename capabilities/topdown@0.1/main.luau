--!strict

local kinematic = require("kinematic")

export type Solid = {x: number, y: number, w: number, h: number, enabled: boolean?}

local function move(x: number, y: number, dx: number, dy: number,
    halfWidth: number, halfHeight: number, solids: {Solid}): (number, number, Solid?, Solid?)
    local resolvedX, hitX = x, nil
    local resolvedY, hitY = y + halfHeight, nil
    local feet = y + halfHeight
    if dx ~= 0 then
        resolvedX, hitX = kinematic.sweep_x(x, feet, x + dx, halfWidth, 2 * halfHeight, solids)
    end
    if dy ~= 0 then
        resolvedY, hitY = kinematic.sweep_y(resolvedX, feet, feet + dy, halfWidth, 2 * halfHeight, solids)
    end
    return resolvedX, resolvedY - halfHeight, hitX, hitY
end

local function interval(origin: number, delta: number, low: number, high: number): (number, number)
    if delta == 0 then
        if origin < low or origin > high then return math.huge, -math.huge end
        return -math.huge, math.huge
    end
    local first, last = (low - origin) / delta, (high - origin) / delta
    return math.min(first, last), math.max(first, last)
end

local function cast(x: number, y: number, dx: number, dy: number, solids: {Solid}, padding: number?): (number, Solid?)
    local pad = padding or 0
    local fraction, hit = 1, nil
    for _, solid in solids do
        if solid.enabled == false then continue end
        local enteredX, leftX = interval(x, dx, solid.x - pad, solid.x + solid.w + pad)
        local enteredY, leftY = interval(y, dy, solid.y - pad, solid.y + solid.h + pad)
        local entered, left = math.max(0, enteredX, enteredY), math.min(leftX, leftY)
        if entered <= left and (entered < fraction or (entered == fraction and hit == nil)) then
            fraction, hit = entered, solid
        end
    end
    return fraction, hit
end

return table.freeze({move = move, cast = cast})
