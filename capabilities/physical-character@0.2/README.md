# Physical Character 0.2

Pin `physical-character@0.2` and declare runtime `0.4` or newer. The capability depends on `physics-3d@0.3`. Its 15-part skeleton drives render skins through body poses. Each collision body and joint shares the physics world with the venue and equipment. See `actor.parts` for the named body IDs.

```lua
local Physics = require("physics-3d")
local Athletics: VxlAthleticCharacterModule = require("physical-character")
local world = Physics.world(0, -9.81, 0, 1 / 120)
world:add({mode = "fixed", shape = "box", w = 8, h = 0.5, d = 120, y = -0.25, z = 45})
local athlete = Athletics.spawn(world, {x = -1, y = 0, z = 0, assistance = "casual"})

athlete:drive({
    faceZ = 1, moveZ = 1, maxSpeed = 10, effort = 0.85,
    leftStride = 0.7, jump = false,
})
world:step()
local state = athlete:state()
local hx, hy, hz, qx, qy, qz, qw = world:pose(athlete.parts.head)
```

Call `drive` before each fixed step. Omitting its intent uses default inputs. `moveX` and `moveZ` set the desired world-space movement, and `faceX` and `faceZ` steer the body's facing. `steer` can supply `moveX`. The neutral body faces +Z. Spawn and reset `y` are sole-relative. `maxSpeed` sets the top target in m/s before effort, rhythm, fatigue and posture modify it. `pace` scales that target. `effort` increases attainable speed, force, throw control and grip tension. Sustained high effort consumes stamina, especially while moving or holding a load.

`leftStride` and `rightStride` accept held analogue pressures or booleans. Crossing 0.52 registers a stride. Alternating near the requested cadence builds rhythm and times a foot transfer. Repeated same-side taps lose rhythm. Holding either or both still permits locomotion. `posture` leans the body along its forward axis and `roll` banks it. Excessive lean at speed destabilizes the stance. `crouch` lowers the stance, while `brace` spreads the feet and redistributes control. Assistance accepts `casual`, `standard`, `expert`, or a value from 0 to 1, and adjusts the cadence window, loss of control, air stabilization and grace windows.

`jump` uses a rising edge and buffers it for a short time. `jumpPower` specifies up to 11 m/s of additive upward velocity, scaled by the quality of the takeoff. An airborne athlete keeps their approach momentum with limited horizontal correction. `pitch`, `twist` and `roll` request angular motion about facing-relative axes. The motors steer using quaternion rotation errors and bounded torque, so collision impulses still interrupt the motion. Low balance and impacts reduce motor authority locally, then progress through stumble, ragdoll and contextual recovery. `disrupt(severity, side?, forward?)` authorizes a game-specific loss of balance with an optional kick. `impulse(x, y, z)` adds an impulse in velocity units, distributed across the rig according to segment mass.

Each held grip can request a specific body with `gripTargetLeft` or `gripTargetRight`. The motor seeks a physical surface point, latches within reach and transmits bounded spring forces at both anchors. Fixed and kinematic bodies must opt in with a positive `grip` value. Specify `lift` for an upward reach while carrying. Analogue `lift` values from 0 to 1 control the reach elevation. `attach("left", body, x?, y?, z?)` can initialize an apparatus grip around an authored body-local point. It checks for a real grippable surface within reach. Keep the associated grip input held across following steps. Turning it off or exceeding the force limit lets the apparatus and athlete continue their simulated motion.

`Athletics.poses` contains `run`, `tuck`, `stretch`, `plant`, `arch`, `throw`, `press`, and `swing`. Pass a named pose per tick, use `actor:pose(name, strength)` to keep it selected, or supply an editable table with the same structure. `actor:pose()` selects `run`. An omitted limb retains its normal target. Weights are smoothed inside the motor and `poseWeight` scales the pose's influence.

```lua
athlete:drive({
    pose = {
        chest = {x = -0.32, y = 0.15, z = 0},
        leftHand = {x = -0.10, y = 0.64, z = 0.08},
        rightHand = {x = 0.13, y = 0.64, z = 0.04},
    },
    poseWeight = 0.85,
    pitch = -0.2,
})
```

Hand and foot offsets use body-relative axes in metres at 1.8 m height. Height scales them with the rig. Pelvis and chest offsets are rotation vectors in radians. The feet keep terrain probes and IK in grounded motion, with a constrained foot offset on top. `actor.motion` publishes the visual pose name, weight, exertion, stride phase, cadence and last landing speed. Read `actor:state()` after stepping to refresh the sampled fields. It also reports rhythm quality, takeoffs, landings, approach speed, airtime, and integrated angular travel. Rotations are approximate movement measurements for scoring and presentation.
