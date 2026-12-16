--!strict

export type Joint = {name: string, parent: string?, x: number?, y: number?}
export type Layer = {joint: string?, path: string?, color: string?, width: number?, draw: ((any) -> ())?}
export type Transform = {x: number?, y: number?, angle: number?, sx: number?, sy: number?}
export type Pose = {[string]: Transform}
export type Easing = "linear" | "smooth" | "in" | "out" | "step"
export type Keyframe = {time: number, pose: Pose, ease: Easing?}
export type Affine = {a: number, b: number, c: number, d: number, tx: number, ty: number}
export type BlendOptions = {mask: {[string]: number}?, shortest_angle: boolean?}
export type TwoBoneOptions = {axis: ("x" | "y")?, bend: number?, min_reach: number?, max_reach: number?}

type JointNode = {name: string, x: number, y: number, chain: {number}, parent: number?, restX: number, restY: number}
type RenderBlock = {pops: number, enters: {number}, layers: {Layer}}
export type Model = {joints: {JointNode}, names: {[string]: number}, blocks: {RenderBlock}, finalPops: number, order: {number}}
export type Clip = {model: Model, frames: {Keyframe}, looping: boolean}

local function new(joints: {Joint}, layers: {Layer}): Model
    local names: {[string]: number} = {}
    local nodes: {JointNode} = table.create(#joints)
    local order: {number} = table.create(#joints)
    local resolved: {[number]: boolean} = {}
    for index, joint in joints do
        assert(joint.name ~= "" and not names[joint.name], "joint names must be unique and nonempty")
        names[joint.name] = index
        local x, y = joint.x or 0, joint.y or 0
        nodes[index] = {name = joint.name, x = x, y = y, chain = {}, restX = x, restY = y}
    end

    local function resolve(index: number): {number}
        local node = nodes[index]
        assert(resolved[index] ~= false, "cyclic joint hierarchy at " .. node.name)
        if resolved[index] then return node.chain end
        resolved[index] = false
        local parent = joints[index].parent
        if parent then
            local parentIndex = names[parent]
            assert(parentIndex, "unknown parent joint " .. parent)
            node.chain = table.clone(resolve(parentIndex))
            node.parent = parentIndex
            node.restX += nodes[parentIndex].restX
            node.restY += nodes[parentIndex].restY
        end
        table.insert(node.chain, index)
        table.insert(order, index)
        resolved[index] = true
        table.freeze(node.chain)
        table.freeze(node)
        return node.chain
    end

    for index in joints do resolve(index) end

    -- Between layers, only exit and enter joints below their common ancestor.
    local previous: {number} = {}
    local blocks: {RenderBlock} = {}
    for _, layer in layers do
        assert((layer.path and layer.color and not layer.draw) or (layer.draw and not layer.path),
            "rig layer needs a colored path or a drawing callback")
        local chain: {number} = {}
        if layer.joint then
            local index = names[layer.joint]
            assert(index, "unknown layer joint " .. layer.joint)
            chain = nodes[index].chain
        end
        local shared = 0
        while shared < #previous and previous[shared + 1] == chain[shared + 1] do
            shared += 1
        end
        local block = blocks[#blocks]
        if not block or shared ~= #previous or shared ~= #chain then
            local enters = table.create(#chain - shared)
            for index = shared + 1, #chain do
                table.insert(enters, chain[index])
            end
            local nextBlock: RenderBlock = {pops = #previous - shared, enters = table.freeze(enters), layers = {}}
            table.insert(blocks, nextBlock)
            block = nextBlock
        end
        table.insert(block.layers, table.freeze(table.clone(layer)))
        previous = chain
    end
    for _, block in blocks do
        table.freeze(block.layers)
        table.freeze(block)
    end
    return table.freeze({joints = table.freeze(nodes), names = table.freeze(names), order = table.freeze(order),
        blocks = table.freeze(blocks), finalPops = #previous})
end

local function transformOf(node: JointNode, pose: Pose): (number, number, number, number, number)
    local joint = pose[node.name]
    if not joint then return node.x, node.y, 0, 1, 1 end
    return node.x + (joint.x or 0), node.y + (joint.y or 0), joint.angle or 0, joint.sx or 1, joint.sy or 1
end

local function draw(model: Model, pose: Pose, x: number, y: number, facing: number?, scale: number?, context: any?)
    local magnitude = scale or 1
    vxl.push()
    vxl.translate(x, y)
    vxl.scale((facing or 1) * magnitude, magnitude)
    for _, block in model.blocks do
        for _ = 1, block.pops do vxl.pop() end
        for _, index in block.enters do
            local tx, ty, angle, sx, sy = transformOf(model.joints[index], pose)
            vxl.push()
            if tx ~= 0 or ty ~= 0 then vxl.translate(tx, ty) end
            if angle ~= 0 then vxl.rotate(angle) end
            if sx ~= 1 or sy ~= 1 then vxl.scale(sx, sy) end
        end
        for _, layer in block.layers do
            if layer.draw then
                vxl.push()
                layer.draw(context)
                vxl.pop()
            else
                vxl.path(layer.path :: string, layer.color :: string, layer.width)
            end
        end
    end
    for _ = 1, model.finalPops do vxl.pop() end
    vxl.pop()
end

local function point(model: Model, pose: Pose, joint: string, x: number, y: number,
    facing: number?, scale: number?, localX: number?, localY: number?): (number, number)
    local index = model.names[joint]
    assert(index, "unknown attachment joint " .. joint)
    local chain = model.joints[index].chain
    local px, py = localX or 0, localY or 0
    for depth = #chain, 1, -1 do
        local tx, ty, angle, sx, sy = transformOf(model.joints[chain[depth]], pose)
        local cosine, sine = math.cos(angle), math.sin(angle)
        px, py = tx + px * sx * cosine - py * sy * sine, ty + px * sx * sine + py * sy * cosine
    end
    local magnitude = scale or 1
    return x + px * magnitude * (facing or 1), y + py * magnitude
end

local function pose(model: Model): Pose
    local out: Pose = {}
    for _, joint in model.joints do
        out[joint.name] = {x = 0, y = 0, angle = 0, sx = 1, sy = 1}
    end
    return out
end

local function clip(model: Model, frames: {Keyframe}, looping: boolean?): Clip
    assert(#frames > 0 and frames[1].time == 0, "a rig clip must start at time zero")
    local keys: {Keyframe} = table.create(#frames)
    local previous = -1
    for index, frame in frames do
        assert(frame.time > previous and frame.time < math.huge, "rig clip times must increase and be finite")
        local copy: Pose = {}
        for joint, transform in frame.pose do
            assert(model.names[joint], "unknown keyframe joint " .. joint)
            copy[joint] = table.freeze(table.clone(transform))
        end
        keys[index] = table.freeze({time = frame.time, ease = frame.ease, pose = table.freeze(copy)})
        previous = frame.time
    end
    return table.freeze({model = model, frames = table.freeze(keys), looping = looping == true})
end

local function ease(amount: number, curve: Easing?): number
    if curve == "smooth" then return amount * amount * (3 - 2 * amount) end
    if curve == "in" then return amount * amount end
    if curve == "out" then return 1 - (1 - amount) * (1 - amount) end
    if curve == "step" then return 0 end
    return amount
end

local function lerp(start: number?, finish: number?, fraction: number, rest: number): number
    local a = start or rest
    local b = finish or rest
    return a + (b - a) * fraction
end

local rest: Transform = table.freeze({})
local tau = math.pi * 2

local function interpolate(name: string, start: Transform, finish: Transform, fraction: number,
    output: Pose, shortest: boolean?)
    local transform = output[name]
    if not transform then
        transform = {}
        output[name] = transform
    end
    local angle = start.angle or 0
    local turn = (finish.angle or 0) - angle
    if shortest and fraction > 0 and fraction < 1 then turn = (turn + math.pi) % tau - math.pi end
    transform.x = lerp(start.x, finish.x, fraction, 0)
    transform.y = lerp(start.y, finish.y, fraction, 0)
    transform.angle = angle + turn * fraction
    transform.sx = lerp(start.sx, finish.sx, fraction, 1)
    transform.sy = lerp(start.sy, finish.sy, fraction, 1)
end

local function sample(animation: Clip, time: number, out: Pose?): Pose
    local frames = animation.frames
    local low, high = 1, #frames
    local duration = frames[high].time
    time = if animation.looping and duration > 0 then time % duration else math.clamp(time, 0, duration)
    while low < high do
        local center = math.ceil((low + high) * 0.5)
        if time < frames[center].time then high = center - 1 else low = center end
    end
    local a, b = frames[low], frames[low + 1]
    local fraction = if b then ease((time - a.time) / (b.time - a.time), b.ease) else 0
    local outPose = out or pose(animation.model)
    for _, joint in animation.model.joints do
        local name = joint.name
        local start = a.pose[name] or rest
        local finish = if b then b.pose[name] or rest else start
        interpolate(name, start, finish, fraction, outPose, false)
    end
    return outPose
end

local function blend(model: Model, from: Pose, to: Pose, weight: number, out: Pose?, options: BlendOptions?): Pose
    local output = out or pose(model)
    local mask = if options then options.mask else nil
    local shortest = if options then options.shortest_angle else false
    local fraction = math.clamp(weight, 0, 1)
    for _, joint in model.joints do
        local name = joint.name
        local amount = if mask then fraction * math.clamp(mask[name] or 0, 0, 1) else fraction
        interpolate(name, from[name] or rest, to[name] or rest, amount, output, shortest)
    end
    return output
end

local function solveTwoBone(dx: number, dy: number, firstLength: number, secondLength: number,
    options: TwoBoneOptions?): (number, number, number)
    local far = firstLength + secondLength
    assert(firstLength > 0 and secondLength > 0 and far < math.huge, "bone lengths must be positive and finite")
    assert(math.abs(dx) < math.huge and math.abs(dy) < math.huge, "bone target must be finite")
    local near = math.abs(firstLength - secondLength)
    local minimum = math.max(near, if options then options.min_reach or 0 else 0)
    local maximum = math.min(far, if options then options.max_reach or far else far)
    assert(minimum <= maximum, "reach range must overlap the reachable interval")
    local direction = if options and options.axis == "y" then -math.atan2(dx, dy) else math.atan2(dy, dx)
    local bend = if options and (options.bend or 1) < 0 then -1 else 1
    local extent = math.max(math.abs(dx), math.abs(dy))
    local distance = if extent > maximum then maximum
        elseif extent == 0 then 0
        else extent * math.sqrt((dx / extent) ^ 2 + (dy / extent) ^ 2)
    local reach = math.clamp(distance, minimum, maximum)
    if reach == 0 then return direction - math.pi * 0.5 * bend, math.pi * bend, reach end
    if reach == far then return direction, 0, reach end
    if reach == near then
        return direction - (if firstLength < secondLength then math.pi * bend else 0), math.pi * bend, reach
    end

    -- Solve against normalized lengths to avoid squaring large world-space coordinates.
    local a, b, r = firstLength / far, secondLength / far, reach / far
    local first = math.acos(math.clamp((a ^ 2 + r ^ 2 - b ^ 2) / (2 * a * r), -1, 1))
    local second = math.acos(math.clamp((b ^ 2 + r ^ 2 - a ^ 2) / (2 * b * r), -1, 1))
    return direction - first * bend, (first + second) * bend, reach
end

local function skinTransforms(model: Model, current: Pose, out: {Affine}?): {Affine}
    local output: {Affine} = out or table.create(#model.joints)
    for _, index in model.order do
        local node = model.joints[index]
        local x, y, angle, sx, sy = transformOf(node, current)
        local cosine, sine = math.cos(angle), math.sin(angle)
        local a, b, c, d = sx * cosine, sx * sine, -sy * sine, sy * cosine

        local parentIndex = node.parent
        if parentIndex then
            local parent = output[parentIndex]
            local parentNode = model.joints[parentIndex]
            -- The output parent maps model-space rest points into the current pose.
            x += parentNode.restX
            y += parentNode.restY
            x, y = parent.a * x + parent.c * y + parent.tx, parent.b * x + parent.d * y + parent.ty
            a, b, c, d = parent.a * a + parent.c * b, parent.b * a + parent.d * b,
                parent.a * c + parent.c * d, parent.b * c + parent.d * d
        end

        local tx, ty = x - a * node.restX - c * node.restY, y - b * node.restX - d * node.restY
        local affine = output[index]
        if affine then
            affine.a, affine.b, affine.c, affine.d, affine.tx, affine.ty = a, b, c, d, tx, ty
        else
            output[index] = {a = a, b = b, c = c, d = d, tx = tx, ty = ty}
        end
    end
    for index = #output, #model.joints + 1, -1 do table.remove(output, index) end
    return output
end

return table.freeze({
    new = new, draw = draw, point = point, pose = pose, clip = clip, sample = sample,
    blend = blend, solve_two_bone = solveTwoBone, skin_transforms = skinTransforms,
})
