--!strict

export type Collider = {
    x: number, y: number, w: number, h: number?,
    one_way: boolean?, enabled: boolean?, previous_x: number?, previous_y: number?,
}

export type JumpAssist = {coyote: number, buffer: number}

local function sweepX(x: number, y: number, target: number, half: number, height: number,
    colliders: {Collider}, skin: number?): (number, Collider?)
    local epsilon = math.max(0, skin or 0)
    local direction = target - x
    local hit: Collider? = nil
    for _, collider in colliders do
        local colliderHeight = collider.h or 0
        if collider.enabled ~= false and not collider.one_way and colliderHeight > 0
            and y > collider.y + epsilon and y - height < collider.y + colliderHeight then
            local left = collider.x - half
            local right = collider.x + collider.w + half
            if direction > 0 and x <= left + epsilon and target > left then
                target, hit = left, collider
            elseif direction < 0 and x >= right - epsilon and target < right then
                target, hit = right, collider
            end
        end
    end
    return target, hit
end

local function sweepY(x: number, y: number, target: number, half: number, height: number,
    colliders: {Collider}, skin: number?, carried: Collider?): (number, Collider?, boolean)
    local epsilon = math.max(0, skin or 0)
    local resolved, earliest = target, math.huge
    local hit: Collider? = nil
    local ceiling = false
    for _, collider in colliders do
        if collider.enabled == false or x + half <= collider.x + epsilon
            or x - half >= collider.x + collider.w - epsilon then
            continue
        end

        local top = collider.y
        local previousTop = if collider == carried then top else collider.previous_y or top
        local relativeTravel = (target - y) - (top - previousTop)
        local colliderHeight = collider.h or 0
        if relativeTravel >= 0 and y <= previousTop + epsilon and target >= top - epsilon then
            local time = if relativeTravel == 0 then 0 else math.max(0, previousTop - y) / relativeTravel
            if time < earliest then
                resolved, hit, ceiling, earliest = top, collider, false, time
            end
        elseif relativeTravel < 0 and not collider.one_way and colliderHeight > 0 then
            local bottom = top + colliderHeight + height
            local previousBottom = previousTop + colliderHeight + height
            if y >= previousBottom - epsilon and target <= bottom + epsilon then
                local time = math.max(0, y - previousBottom) / -relativeTravel
                if time < earliest then
                    resolved, hit, ceiling, earliest = bottom, collider, true, time
                end
            end
        end
    end
    return resolved, hit, ceiling
end

local function carry(x: number, y: number, support: Collider?): (number, number)
    if support and support.enabled ~= false then
        return x + (support.x - (support.previous_x or support.x)),
            y + (support.y - (support.previous_y or support.y))
    end
    return x, y
end

local function jumpTimers(coyote: number, buffer: number, grounded: boolean,
    pressed: boolean, dt: number, assist: JumpAssist): (number, number)
    return if grounded then assist.coyote else math.max(0, coyote - dt),
        if pressed then assist.buffer else math.max(0, buffer - dt)
end

local function cutJump(vy: number, held: boolean, canCut: boolean, releaseSpeed: number): (number, boolean)
    if canCut and not held and vy < -releaseSpeed then
        return -releaseSpeed, false
    end
    return vy, canCut
end

return table.freeze({
    sweep_x = sweepX, sweep_y = sweepY, carry = carry,
    jump_timers = jumpTimers, cut_jump = cutJump,
})
