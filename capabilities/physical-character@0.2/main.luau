local Physics = require("physics-3d")

local Athletic = {}
local Methods = {}
Methods.__index = Methods

local support = {casual = 0.93, standard = 0.58, expert = 0.16}
local function assistance(value)
    if type(value) == "number" then
        return math.clamp(value, 0, 1)
    end
    return support[value] or support.standard
end

local function vector(x, y, z)
    return table.freeze({x = x, y = y, z = z})
end

-- Hand and foot targets are offsets from the current anatomical targets in metres
-- at 1.8 m height. Chest and pelvis targets are local rotation vectors in radians.
Athletic.poses = table.freeze({
    run = table.freeze({}),
    tuck = table.freeze({
        pelvis = vector(0.28, 0, 0), chest = vector(0.49, 0, 0),
        leftFoot = vector(0.02, 0.42, 0.39), rightFoot = vector(-0.02, 0.48, 0.38),
        leftHand = vector(-0.02, -0.11, 0.34), rightHand = vector(0.02, -0.11, 0.34),
    }),
    stretch = table.freeze({
        chest = vector(-0.17, 0, 0),
        leftFoot = vector(-0.05, -0.09, -0.03), rightFoot = vector(0.05, -0.09, -0.03),
        leftHand = vector(-0.09, 0.77, 0.07), rightHand = vector(0.09, 0.77, 0.07),
    }),
    plant = table.freeze({
        pelvis = vector(0.21, 0, 0), chest = vector(0.30, 0, 0),
        leftFoot = vector(-0.10, 0.07, 0.31), rightFoot = vector(0.11, 0.04, 0.35),
        leftHand = vector(-0.25, 0.22, 0.19), rightHand = vector(0.25, 0.22, 0.19),
    }),
    arch = table.freeze({
        pelvis = vector(-0.25, 0, -0.18), chest = vector(-0.58, 0.22, 0.09),
        leftFoot = vector(-0.11, 0.02, -0.22), rightFoot = vector(0.04, 0.09, -0.18),
        leftHand = vector(-0.45, 0.38, -0.10), rightHand = vector(0.32, 0.55, -0.13),
    }),
    throw = table.freeze({
        pelvis = vector(0.23, 0.23, -0.13), chest = vector(0.18, 0.54, -0.11),
        leftFoot = vector(-0.10, 0.00, 0.22), rightFoot = vector(0.06, 0.03, -0.23),
        leftHand = vector(-0.43, 0.36, 0.10), rightHand = vector(0.04, 0.54, 0.43),
    }),
    press = table.freeze({
        pelvis = vector(0.08, 0, 0), chest = vector(-0.13, 0, 0),
        leftFoot = vector(-0.17, 0, 0.06), rightFoot = vector(0.17, 0, 0.05),
        leftHand = vector(-0.05, 0.72, -0.24), rightHand = vector(0.05, 0.72, -0.24),
    }),
    swing = table.freeze({
        pelvis = vector(-0.17, 0, 0), chest = vector(-0.23, 0, 0),
        leftFoot = vector(-0.03, 0.03, 0.21), rightFoot = vector(0.03, 0.03, 0.21),
        leftHand = vector(-0.07, 0.66, 0.05), rightHand = vector(0.07, 0.66, 0.05),
    }),
})

local poseFields = {"pelvis", "chest", "leftFoot", "rightFoot", "leftHand", "rightHand"}
local axes = {"moveX", "moveZ", "faceX", "faceZ", "posture", "pitch", "twist", "roll"}
local function pressure(value)
    if type(value) == "number" then
        return math.clamp(value, 0, 1)
    end
    return if value then 1 else 0
end

function Methods:drive(intent)
    local input = table.clone(intent or {})
    input.moveX = input.moveX or input.steer
    for _, axis in axes do
        if input[axis] ~= nil then
            input[axis] = math.clamp(input[axis], -1, 1)
        end
    end
    input.leftStride = pressure(input.leftStride)
    input.rightStride = pressure(input.rightStride)
    input.liftAmount = pressure(input.lift)
    input.lift = input.liftAmount > 0.045
    input.assistance = assistance(input.assistance or self.assistance)
    local motion = self.motion
    local name = input.pose or self.action
    local pose = if type(name) == "table" then name else Athletic.poses[name]
    local weight = math.clamp(input.poseWeight or self.actionWeight, 0, 1)
    for _, part in poseFields do
        local goal = pose and pose[part]
        if goal then
            local target = self.targets[part]
            target.x = (goal.x or 0) * weight
            target.y = (goal.y or 0) * weight
            target.z = (goal.z or 0) * weight
            input[part] = target
        end
    end
    self.world:character_athletic_drive(self.id, input)
    motion.pose = if type(name) == "string" then name else "custom"
    motion.weight = weight
    motion.exertion = input.effort or 0.5
end

function Methods:state()
    local state = self.world:character_state(self.id)
    local motion = self.motion
    motion.phase = state.phase
    motion.cadence = state.cadence
    motion.landing = state.landingSpeed
    return state
end

function Methods:pose(action, strength)
    self.action = action or "run"
    self.actionWeight = strength or 1
end

function Methods:attach(side, target, x, y, z)
    if side == "left" then
        side = 1
    elseif side == "right" then
        side = 2
    end
    local anchor = if x ~= nil or y ~= nil or z ~= nil then {x = x or 0, y = y or 0, z = z or 0} else nil
    return self.world:character_athletic_attach(self.id, side, target, anchor)
end

function Methods:impulse(x, y, z)
    self.world:character_athletic_impulse(self.id, x, y, z)
end

function Methods:disrupt(severity, side, forward)
    self.world:character_athletic_disrupt(self.id, severity, side, forward)
end

function Methods:reset(x, y, z, yaw)
    self.world:character_reset(self.id, x, y, z, yaw)
    self:pose("run")
    self:drive({})
    self:state()
end

function Methods:incapacitate()
    self.world:character_incapacitate(self.id)
end

function Methods:remove()
    return self.world:character_remove(self.id)
end

function Athletic.spawn(world, options)
    options = table.clone(options or {})
    if options.ringOut == nil then
        options.ringOut = true
    end
    local id, parts, bind = world:character_spawn(options)
    local targets = {}
    for _, part in poseFields do
        targets[part] = {x = 0, y = 0, z = 0}
    end
    local actor = setmetatable({
        world = world, id = id, root = parts.pelvis, parts = parts, bind = bind,
        action = "run", actionWeight = 1, assistance = assistance(options.assistance),
        motion = {phase = 0, cadence = 0, landing = 0, pose = "run", weight = 1, exertion = 0.5},
        targets = targets,
    }, Methods)
    actor:drive({})
    return actor
end

function Athletic.bind(options)
    return Physics.character_bind(options)
end

return Athletic
