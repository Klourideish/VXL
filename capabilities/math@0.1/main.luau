local function lerp(start, finish, fraction)
    return start + (finish - start) * fraction
end

local function approach(current, target, maxDelta)
    assert(maxDelta >= 0, "max_delta must be nonnegative")
    return current + math.clamp(target - current, -maxDelta, maxDelta)
end

return table.freeze({ clamp = math.clamp, lerp = lerp, approach = approach })
