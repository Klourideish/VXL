--!strict

export type Phase = "windup" | "active" | "recovery" | "done"

local function updateBuffer(remaining: number, pressed: boolean, duration: number, dt: number): number
    return if pressed then duration else math.max(0, remaining - dt)
end

local function phase(age: number, first: number, last: number, total: number, includeEnd: boolean?): Phase
    if age >= total then return "done" end
    if age < first then return "windup" end
    if age < last or (includeEnd and age == last) then return "active" end
    return "recovery"
end

local function cancelReady(age: number, first: number, last: number, remaining: number): boolean
    return remaining > 0 and age >= first and age < last
end

local function hitstop(remaining: number, dt: number): (number, boolean)
    return math.max(0, remaining - dt), remaining > 0
end

local function crossed(previous: number, age: number, threshold: number): boolean
    return previous < threshold and age >= threshold
end

return table.freeze({
    update_buffer = updateBuffer, phase = phase, cancel_ready = cancelReady,
    hitstop = hitstop, crossed = crossed,
})
