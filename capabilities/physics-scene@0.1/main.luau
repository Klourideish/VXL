--!strict

local physics = require("physics")
type World = typeof(physics.world())

export type SceneOptions = {gravity_x: number?, gravity_y: number?, dt: number?}
export type Velocity = {vx: number, vy: number, spin: number?}
export type BodyOptions = {
    shape: "box" | "circle" | "convex",
    mode: ("dynamic" | "fixed" | "kinematic" | "kinematic_velocity")?,
    x: number?, y: number?, angle: number?,
    w: number?, h: number?, radius: number?, vertices: {number}?,
    gravity_scale: number?, damping: number?, angular_damping: number?, friction: number?,
    restitution: number?, mass: number?, ccd: boolean?, sensor: boolean?, lock_rotation: boolean?,
}
export type PinDefinition = {
    kind: "pin", a: string, b: string, ax: number?, ay: number?, bx: number?, by: number?,
}
export type SpringDefinition = {
    kind: "spring", a: string, b: string, length: number, stiffness: number, damping: number,
    options: {ax: number?, ay: number?, bx: number?, by: number?, max_length: number?, max_force: number?, contacts: boolean?}?,
}
export type JointDefinition = PinDefinition | SpringDefinition
type BodyEntry = {id: number, options: BodyOptions}
type JointEntry = {id: number, definition: JointDefinition}
export type Scene = {
    world: World,
    options: SceneOptions,
    bodies: {[string]: BodyEntry},
    joints: {[string]: JointEntry},
    body_order: {string},
    joint_order: {string},
}
export type Snapshot = {
    schema: number,
    options: SceneOptions,
    bodies: {{tag: string, options: BodyOptions, velocity: Velocity?}},
    joints: {{tag: string, definition: JointDefinition}},
}

local function new(options: SceneOptions?): Scene
    local settings: SceneOptions = if options then table.clone(options) else {}
    return {
        world = physics.world(settings.gravity_x, settings.gravity_y, settings.dt),
        options = settings,
        bodies = {},
        joints = {},
        body_order = {},
        joint_order = {},
    }
end

local function copyBody(options: BodyOptions): BodyOptions
    local result = table.clone(options)
    if options.vertices then result.vertices = table.clone(options.vertices) end
    return result
end

local function copyJoint(definition: JointDefinition): JointDefinition
    if definition.kind == "spring" then
        local result = table.clone(definition)
        if definition.options then result.options = table.clone(definition.options) end
        return result
    end
    return table.clone(definition)
end

local function addBody(scene: Scene, tag: string, options: BodyOptions, velocity: Velocity?): number
    assert(tag ~= "" and not scene.bodies[tag], "duplicate or empty physics body tag")
    local definition = copyBody(options)
    local id = scene.world:add(definition)
    if velocity then
        local ok, problem = pcall(function()
            scene.world:set_velocity(id, velocity.vx, velocity.vy, velocity.spin)
        end)
        if not ok then
            scene.world:remove(id)
            error(problem, 2)
        end
    end
    scene.bodies[tag] = {id = id, options = definition}
    table.insert(scene.body_order, tag)
    return id
end

local function body(scene: Scene, tag: string): number?
    local entry = scene.bodies[tag]
    return if entry then entry.id else nil
end

local function removeBody(scene: Scene, tag: string): boolean
    local entry = scene.bodies[tag]
    if not entry then return false end
    local removed = scene.world:remove(entry.id)
    scene.bodies[tag] = nil
    table.remove(scene.body_order, table.find(scene.body_order, tag))
    -- Rapier removes attached joints with the body. Keep the tag registry in sync.
    for index = #scene.joint_order, 1, -1 do
        local jointTag = scene.joint_order[index]
        local definition = scene.joints[jointTag].definition
        if definition.a == tag or definition.b == tag then
            scene.joints[jointTag] = nil
            table.remove(scene.joint_order, index)
        end
    end
    return removed
end

local function addJoint(scene: Scene, tag: string, definition: JointDefinition): number
    assert(tag ~= "" and not scene.joints[tag], "duplicate or empty physics joint tag")
    local a, b = body(scene, definition.a), body(scene, definition.b)
    assert(a and b and a ~= b, "joint endpoints must identify two distinct scene bodies")
    local spec = copyJoint(definition)
    local id: number
    if spec.kind == "pin" then
        id = scene.world:pin(a, b, spec.ax or 0, spec.ay or 0, spec.bx or 0, spec.by or 0)
    else
        assert(spec.kind == "spring", "unsupported physics joint kind")
        id = scene.world:spring(a, b, spec.length, spec.stiffness, spec.damping, spec.options)
    end
    scene.joints[tag] = {id = id, definition = spec}
    table.insert(scene.joint_order, tag)
    return id
end

local function joint(scene: Scene, tag: string): number?
    local entry = scene.joints[tag]
    return if entry then entry.id else nil
end

local function removeJoint(scene: Scene, tag: string): boolean
    local entry = scene.joints[tag]
    if not entry then return false end
    local removed = scene.world:remove_joint(entry.id)
    scene.joints[tag] = nil
    table.remove(scene.joint_order, table.find(scene.joint_order, tag))
    return removed
end

local function capture(scene: Scene): Snapshot
    local snapshot: Snapshot = {schema = 1, options = table.clone(scene.options), bodies = {}, joints = {}}
    for index, tag in ipairs(scene.body_order) do
        local entry = scene.bodies[tag]
        local options = copyBody(entry.options)
        options.x, options.y, options.angle = scene.world:pose(entry.id)
        local vx, vy, spin = scene.world:velocity(entry.id)
        snapshot.bodies[index] = {tag = tag, options = options, velocity = {vx = vx, vy = vy, spin = spin}}
    end
    for index, tag in ipairs(scene.joint_order) do
        snapshot.joints[index] = {tag = tag, definition = copyJoint(scene.joints[tag].definition)}
    end
    return snapshot
end

local function restore(snapshot: Snapshot): Scene
    assert(snapshot.schema == 1, "unsupported physics scene snapshot")
    local scene = new(snapshot.options)
    for _, entry in ipairs(snapshot.bodies) do
        addBody(scene, entry.tag, entry.options, entry.velocity)
    end
    for _, entry in ipairs(snapshot.joints) do
        addJoint(scene, entry.tag, entry.definition)
    end
    return scene
end

return table.freeze({
    new = new,
    add_body = addBody, body = body, remove_body = removeBody,
    add_joint = addJoint, joint = joint, remove_joint = removeJoint,
    capture = capture, restore = restore,
})
