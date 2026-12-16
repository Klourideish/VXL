--!strict

type Point = {number}
type Segment = {origin: Point, linear: Point, quadratic: Point, cubic: Point}

export type Path = {
    length: number,
    resolution: number,
    segments: {Segment},
    distances: {number},
    positions: {number},
}

local function squaredLength(x: number, y: number, z: number): number
    return x * x + y * y + z * z
end

local function finite(value: number): boolean
    return math.abs(value) < math.huge
end

local function evaluate(segment: Segment, t: number): (number, number, number)
    local a, b, c, p = segment.cubic, segment.quadratic, segment.linear, segment.origin
    return p[1] + ((a[1] * t + b[1]) * t + c[1]) * t,
        p[2] + ((a[2] * t + b[2]) * t + c[2]) * t,
        p[3] + ((a[3] * t + b[3]) * t + c[3]) * t
end

local function new(points: {Point}, resolution: number?): Path
    local steps = resolution or 24
    assert(#points >= 2, "a spatial path needs at least two points")
    assert(steps >= 4 and steps <= 128 and steps % 1 == 0,
        "spatial path resolution must be an integer from 4 through 128")

    local spans: {number} = table.create(#points - 1)
    for i, point in points do
        assert(#point == 3 and finite(point[1]) and finite(point[2]) and finite(point[3]),
            "spatial path points must be finite {x, y, z} triples")
        if i == 1 then continue end
        local last = points[i - 1]
        local spanSquared = squaredLength(point[1] - last[1], point[2] - last[2], point[3] - last[3])
        assert(spanSquared > 0 and finite(spanSquared), "consecutive spatial path points need a finite nonzero separation")
        spans[i - 1] = math.sqrt(math.sqrt(spanSquared))
    end

    local sampleCount = (#points - 1) * steps + 1
    local segments: {Segment} = table.create(#points - 1)
    local positions: {number} = table.create(sampleCount * 3)
    local distances: {number} = table.create(sampleCount)
    local length, sampleIndex = 0, 1
    local lastX, lastY, lastZ = points[1][1], points[1][2], points[1][3]
    distances[1] = 0
    positions[1], positions[2], positions[3] = lastX, lastY, lastZ

    for i = 1, #points - 1 do
        local previous, start, finish, following = points[i - 1], points[i], points[i + 1], points[i + 2]
        local before, span, after = spans[i - 1], spans[i], spans[i + 1]
        local linear, quadratic, cubic = table.create(3), table.create(3), table.create(3)
        for axis = 1, 3 do
            local delta = finish[axis] - start[axis]
            local incoming, outgoing = delta, delta
            -- Convert knot tangents from centripetal time to the segment's unit interval.
            if previous then
                local slope = (start[axis] - previous[axis]) / before
                incoming = (slope * span * span + delta * before) / (before + span)
            end
            if following then
                local slope = (following[axis] - finish[axis]) / after
                outgoing = (slope * span * span + delta * after) / (span + after)
            end
            linear[axis] = incoming
            quadratic[axis] = 3 * delta - 2 * incoming - outgoing
            cubic[axis] = incoming + outgoing - 2 * delta
        end
        local segment = table.freeze({origin = table.freeze(table.clone(start)),
            linear = table.freeze(linear), quadratic = table.freeze(quadratic), cubic = table.freeze(cubic)})
        segments[i] = segment

        for step = 1, steps do
            local x, y, z = evaluate(segment, step / steps)
            local nextLength = length + math.sqrt(squaredLength(x - lastX, y - lastY, z - lastZ))
            assert(nextLength > length and finite(nextLength), "spatial path samples must have increasing finite distance")
            length, sampleIndex = nextLength, sampleIndex + 1
            local offset = (sampleIndex - 1) * 3
            distances[sampleIndex] = length
            positions[offset + 1], positions[offset + 2], positions[offset + 3] = x, y, z
            lastX, lastY, lastZ = x, y, z
        end
    end

    return table.freeze({length = length, resolution = steps, segments = table.freeze(segments),
        distances = table.freeze(distances), positions = table.freeze(positions)})
end

local function intervalAt(distances: {number}, distance: number): number
    local low, high = 1, #distances
    while high - low > 1 do
        local mid = math.floor((low + high) * 0.5)
        if distances[mid] <= distance then low = mid else high = mid end
    end
    return low
end

local function sample(path: Path, distance: number): (number, number, number, number, number, number)
    assert(distance == distance, "spatial path distance cannot be NaN")
    distance = math.clamp(distance, 0, path.length)
    local distances, steps = path.distances, path.resolution
    local interval = intervalAt(distances, distance)
    local fraction = (distance - distances[interval]) / (distances[interval + 1] - distances[interval])
    local segment = path.segments[math.floor((interval - 1) / steps) + 1]
    local t = ((interval - 1) % steps + fraction) / steps
    local x, y, z = evaluate(segment, t)
    local a, b, c = segment.cubic, segment.quadratic, segment.linear
    local tx = (3 * a[1] * t + 2 * b[1]) * t + c[1]
    local ty = (3 * a[2] * t + 2 * b[2]) * t + c[2]
    local tz = (3 * a[3] * t + 2 * b[3]) * t + c[3]
    local tangentLength = math.sqrt(squaredLength(tx, ty, tz))
    if tangentLength == 0 then
        -- An exact reversal can have no derivative at its knot. Use the enclosing chord.
        local offset, positions = (interval - 1) * 3, path.positions
        tx = positions[offset + 4] - positions[offset + 1]
        ty = positions[offset + 5] - positions[offset + 2]
        tz = positions[offset + 6] - positions[offset + 3]
        tangentLength = math.sqrt(squaredLength(tx, ty, tz))
    end
    return x, y, z, tx / tangentLength, ty / tangentLength, tz / tangentLength
end

local function project(path: Path, x: number, y: number, z: number, startDistance: number?, endDistance: number?):
    (number, number)
    assert(finite(x) and finite(y) and finite(z), "spatial path projection needs a finite point")
    local first = math.clamp(startDistance or 0, 0, path.length)
    local last = math.clamp(endDistance or path.length, 0, path.length)
    assert(first <= last, "spatial path projection bounds must be ordered")

    local distances, positions = path.distances, path.positions
    local bestDistance, bestSquared = first, math.huge
    for interval = intervalAt(distances, first), intervalAt(distances, last) do
        local offset = (interval - 1) * 3
        local ax, ay, az = positions[offset + 1], positions[offset + 2], positions[offset + 3]
        local dx, dy, dz = positions[offset + 4] - ax, positions[offset + 5] - ay, positions[offset + 6] - az
        local qx, qy, qz = x - ax, y - ay, z - az
        local start = distances[interval]
        local intervalLength = distances[interval + 1] - start
        local lower = math.max(0, (first - start) / intervalLength)
        local upper = math.min(1, (last - start) / intervalLength)
        local fraction = math.clamp((qx * dx + qy * dy + qz * dz) / squaredLength(dx, dy, dz), lower, upper)
        local squared = squaredLength(qx - dx * fraction, qy - dy * fraction, qz - dz * fraction)
        if squared < bestSquared then
            bestDistance, bestSquared = math.clamp(start + intervalLength * fraction, first, last), squared
        end
    end
    local px, py, pz = sample(path, bestDistance)
    return bestDistance, math.sqrt(squaredLength(x - px, y - py, z - pz))
end

return table.freeze({new = new, sample = sample, project = project})
