--!strict

export type Affine = {a: number, b: number, c: number, d: number, tx: number, ty: number}
export type Influence = {bone: number, weight: number}
export type Knot = {x: number, y: number, influences: {Influence}}
export type Contour = {knots: {Knot}, samples: number, maxBone: number}
export type EdgeSampler = (fraction: number, index: number) -> (number, number, number, number)

local maxVertices = 2048

local function new(knots: {Knot}, samples: number?): Contour
    local count = #knots
    local resolution = samples or 3
    assert(count >= 3 and resolution >= 1 and resolution % 1 == 0 and count * resolution <= maxVertices,
        "a contour needs at least three knots and at most 2048 sampled vertices")
    local copy: {Knot} = table.create(count)
    local maxBone = 0
    for index, knot in knots do
        assert(math.abs(knot.x) < math.huge and math.abs(knot.y) < math.huge, "knot coordinates must be finite")
        local total = 0
        local weights: {Influence} = table.create(#knot.influences)
        for _, influence in knot.influences do
            local bone, weight = influence.bone, influence.weight
            assert(bone >= 1 and bone % 1 == 0, "bone indices must be positive integers")
            assert(weight >= 0 and weight < math.huge, "influence weights must be nonnegative and finite")
            if weight > 0 then
                total += weight
                maxBone = math.max(maxBone, bone)
                table.insert(weights, {bone = bone, weight = weight})
            end
        end
        assert(total > 0 and total < math.huge, "each knot needs a finite positive weight sum")
        for _, influence in weights do
            influence.weight /= total
            table.freeze(influence)
        end
        copy[index] = table.freeze({x = knot.x, y = knot.y, influences = table.freeze(weights)})
    end
    return table.freeze({knots = table.freeze(copy), samples = resolution, maxBone = maxBone})
end

local function cubic(a: number, b: number, c: number, d: number, t: number): number
    return b + 0.5 * t * ((c - a) + t * ((2 * a - 5 * b + 4 * c - d) + t * (3 * b - a - 3 * c + d)))
end

local function trim(output: {number}, length: number)
    for index = #output, length + 1, -1 do table.remove(output, index) end
end

local function sample(contour: Contour, bones: {Affine}, out: {number}?, posedKnots: {number}?,
    correct: (({number}) -> ())?): {number}
    local count, resolution = #contour.knots, contour.samples
    assert(#bones >= contour.maxBone, "missing bind-to-pose bone transforms")
    assert(out == nil or out ~= posedKnots, "outline and posed knot buffers must be distinct")
    local posed: {number} = posedKnots or table.create(count * 2)
    local output: {number} = out or table.create(count * resolution * 2)

    for index, knot in contour.knots do
        local x, y = knot.x, knot.y
        local px, py = 0, 0
        for _, influence in knot.influences do
            local bone, weight = bones[influence.bone], influence.weight
            px += (bone.a * x + bone.c * y + bone.tx) * weight
            py += (bone.b * x + bone.d * y + bone.ty) * weight
        end
        posed[index * 2 - 1], posed[index * 2] = px, py
    end
    trim(posed, count * 2)
    if correct then correct(posed) end

    if resolution == 1 then
        for index = 1, count * 2 do output[index] = posed[index] end
    else
        for index = 1, count do
            local a = ((index - 2) % count) * 2 + 1
            local b = (index - 1) * 2 + 1
            local c = (index % count) * 2 + 1
            local d = ((index + 1) % count) * 2 + 1
            for sub = 0, resolution - 1 do
                local t = sub / resolution
                local position = ((index - 1) * resolution + sub) * 2 + 1
                output[position] = cubic(posed[a], posed[b], posed[c], posed[d], t)
                output[position + 1] = cubic(posed[a + 1], posed[b + 1], posed[c + 1], posed[d + 1], t)
            end
        end
    end
    trim(output, count * resolution * 2)
    return output
end

local function ribbon(steps: number, edges: EdgeSampler, out: {number}?): {number}
    assert(steps >= 1 and steps % 1 == 0 and (steps + 1) * 2 <= maxVertices,
        "ribbon steps must be an integer from 1 to 1023")
    local length = (steps + 1) * 4
    local output: {number} = out or table.create(length)
    for index = 0, steps do
        local ax, ay, bx, by = edges(index / steps, index)
        local first, second = index * 2 + 1, length - index * 2 - 1
        output[first], output[first + 1] = ax, ay
        output[second], output[second + 1] = bx, by
    end
    trim(output, length)
    return output
end

local function wave(fraction: number, time: number, amplitude: number, rate: number, lag: number, phase: number?): number
    return math.sin(time * rate - fraction * lag + (phase or 0)) * fraction * amplitude
end

return table.freeze({new = new, sample = sample, ribbon = ribbon, wave = wave})
