--!strict

local deform = require("deform")
local spatial = require("spatial-render")

type Matrix = {number}
type Affine = {a: number, b: number, c: number, d: number, tx: number, ty: number}
type Influence = {bone: number, weight: number}
type Knot = {x: number, y: number, influences: {Influence}}
type Contour = {knots: {Knot}, samples: number, maxBone: number}
type MeshOptions = {indices: {number}?, colors: {string}?, correction_knots: {number}?}

local function matrix(a: number, b: number, c: number, d: number, tx: number, ty: number,
    depth: number?, out: Matrix?): Matrix
    local m = out or table.create(16, 0)
    m[1], m[2], m[3], m[4] = a, b, 0, 0
    m[5], m[6], m[7], m[8] = c, d, 0, 0
    m[9], m[10], m[11], m[12] = 0, 0, 1, 0
    m[13], m[14], m[15], m[16] = tx, ty, depth or 0, 1
    return m
end

local function palette(bones: {Affine}, out: {Matrix}?): {Matrix}
    local output = out or table.create(#bones)
    for index, bone in bones do
        output[index] = matrix(bone.a, bone.b, bone.c, bone.d, bone.tx, bone.ty, nil, output[index])
    end
    for index = #output, #bones + 1, -1 do table.remove(output, index) end
    return output
end

local function cross(points: {number}, a: number, b: number, c: number): number
    local ax, ay = points[a * 2 - 1], points[a * 2]
    return (points[b * 2 - 1] - ax) * (points[c * 2] - ay)
        - (points[b * 2] - ay) * (points[c * 2 - 1] - ax)
end

local function triangulate(points: {number}): {number}
    local count = #points / 2
    assert(count <= 256, "provide indices for contours with more than 256 sampled vertices")
    local ring = table.create(count)
    local area = 0
    for index = 1, count do
        ring[index] = index
        local nextIndex = index % count + 1
        area += points[index * 2 - 1] * points[nextIndex * 2] - points[index * 2] * points[nextIndex * 2 - 1]
    end
    assert(area ~= 0, "contour must enclose a surface")
    local winding = if area > 0 then 1 else -1
    local result = table.create((count - 2) * 3)
    while #ring > 3 do
        local clipped = false
        for index = 1, #ring do
            local a = ring[(index - 2) % #ring + 1]
            local b = ring[index]
            local c = ring[index % #ring + 1]
            if winding * cross(points, a, b, c) <= 1e-8 then continue end
            local contains = false
            for _, candidate in ring do
                if candidate ~= a and candidate ~= b and candidate ~= c
                    and winding * cross(points, a, b, candidate) >= -1e-8
                    and winding * cross(points, b, c, candidate) >= -1e-8
                    and winding * cross(points, c, a, candidate) >= -1e-8
                then
                    contains = true
                    break
                end
            end
            if not contains then
                table.insert(result, a)
                table.insert(result, b)
                table.insert(result, c)
                table.remove(ring, index)
                clipped = true
                break
            end
        end
        assert(clipped, "could not triangulate contour; provide indices or remove overlapping knots")
    end
    for _, index in ring do table.insert(result, index) end
    return result
end

local function mesh(contour: Contour, options: MeshOptions?)
    assert(contour.maxBone <= 128, "spatial-deform supports at most 128 bones")
    local identity = table.freeze({a = 1, b = 0, c = 0, d = 1, tx = 0, ty = 0})
    local bind = table.create(contour.maxBone, identity)
    local points = deform.sample(contour, bind)
    local count = #points / 2
    local corrections = nil
    local correctionKnots = options and options.correction_knots
    if correctionKnots then
        assert(#correctionKnots == #contour.knots * 2, "provide one xy correction for each contour knot")
        local curve = deform.sample(contour, bind, nil, nil, function(posed: {number})
            for index, value in correctionKnots do posed[index] = value end
        end)
        corrections = table.create(count * 3, 0)
        for index = 1, count do
            corrections[index * 3 - 2], corrections[index * 3 - 1] = curve[index * 2 - 1], curve[index * 2]
        end
    end
    local vertices = table.create(count * 3, 0)
    local joints = table.create(count * 4, 1)
    local weights = table.create(count * 4, 0)
    local authored: {[number]: boolean} = {}
    for _, knot in contour.knots do
        for _, influence in knot.influences do
            authored[influence.bone] = true
        end
    end
    local jointIndices: {number} = {}
    for joint in authored do table.insert(jointIndices, joint) end
    table.sort(jointIndices)
    local merged: {[number]: number} = {}
    for index, knot in contour.knots do
        local nextKnot = contour.knots[index % #contour.knots + 1]
        for sub = 0, contour.samples - 1 do
            local vertex = (index - 1) * contour.samples + sub
            local fraction = sub / contour.samples
            vertices[vertex * 3 + 1], vertices[vertex * 3 + 2] = points[vertex * 2 + 1], points[vertex * 2 + 2]
            table.clear(merged)
            for _, influence in knot.influences do
                merged[influence.bone] = (merged[influence.bone] or 0) + influence.weight * (1 - fraction)
            end
            for _, influence in nextKnot.influences do
                merged[influence.bone] = (merged[influence.bone] or 0) + influence.weight * fraction
            end
            local lane = 0
            for _, joint in jointIndices do
                local weight = merged[joint]
                if weight and weight > 0 then
                    lane += 1
                    assert(lane <= 4, "a sampled vertex supports at most four positive influences")
                    joints[vertex * 4 + lane], weights[vertex * 4 + lane] = joint, weight
                end
            end
        end
    end
    return spatial.mesh(vertices, if options and options.indices then options.indices else triangulate(points),
        if options then options.colors else nil, {joints = joints, weights = weights, correction = corrections})
end

return table.freeze({matrix = matrix, palette = palette, mesh = mesh})
