# Contraption 0.1

Pin `contraption@0.1` on runtime 0.4. The standard resolver brings in [physics-3d](../physics-3d@0.3/README.md). Keep one rig per solver world. Lengths are metres, mass is kilograms, angles are radians and +Y points up.

A part is a game-owned record with a live body ID, a `kind` string and full local dimensions `w,h,d`. Set `fixed=true` for scenery. Pass the dry `mass` or let the rig read it. Use `fn` to give a named prop a standard function, e.g. `{kind="hairdryer",fn="fan",...}`. Any other body can carry machinery, block a stream, receive impulses or transmit a switch signal.

## First machine

This loose fan becomes a propulsion unit wherever you fasten it. Its bearing, offset and the plank's mass distribution determine the motion.

```luau
local Physics = require("physics-3d")
local Machine = require("contraption")
local dt = 1/120
local w = Physics.world(0,-9.81,0,dt)
w:add({mode="fixed",shape="box",y=-.2,w=20,h=.4,d=20})
local plank = {kind="plank",w=1.5,h=.12,d=.8,mass=2}
plank.body = w:add({shape="box",x=0,y=.07,w=plank.w,h=plank.h,d=plank.d,mass=2,friction=.2})
local fan = {kind="fan",w=.6,h=.6,d=.3,mass=1}
fan.body = w:add({shape="box",x=.28,y=.43,w=fan.w,h=fan.h,d=fan.d,mass=1})
local rig = Machine.new(w,{plank,fan})
assert(rig:connect(plank,fan))
rig:activate(fan,true)

-- Once per solver substep, after controls and before rendering
local events = rig:step(dt)
w:step()
local mass,x,y,z = rig:mass(plank)
local model = rig:matrix(plank)
```

Use `model` as the column-major root of a [spatial assembly](../spatial-assembly@0.1/README.md). Draw each articulated part at its own solver pose. The renderer can animate fan blades or liquid levels from `active` and `liquid/capacity`. The game owns models, interpolation, player reach, placement clearance, connection permissions and scoring.

## Registration and stepping

* `Machine.new(world, parts?)` keeps references to records. `rig:add(part)` registers another unique body. Call `rig:remove(part)` before deleting a body. This detaches links and clears its liquid payload. Setting `broken=true` disables a function, severs attached links and spills its contents at the next step. Choose whether to replace its geometry with debris in the game.
* All solid solver bodies obstruct rays. Register bodies that should receive forces, including relevant [physical-character](../physical-character@0.2/README.md) segments. Grip reactions and locomotion continue in the same world. Enable CCD on small fast bodies at creation. For extra swept trigger history a game can mirror solver poses into [collision](../collision@0.1/README.md).
* `rig:step(dt, contacts?)` samples current poses, consumes the previous solver contacts, applies impulses and returns events. Supply the latest `world:contacts()` if already sampled. Advance the solver yourself with the same fixed interval. Keep contacts in chronological order.
* `rig:mass(part)` returns total kg and world centre X,Y,Z over the connected component, including fixed parts, cord endpoints and liquid. A pulley only redirects tension. Its support belongs to the component if separately connected. External joints and objects resting on a load are outside this graph.
* `rig:activate(part, on?)` toggles or sets a device and returns whether it handled the command. A bell gives a momentary strike. The optional nonnegative `power` multiplier defaults to one and is capped at six.

## Fittings

`rig:connect(a,b,mode?,pulley?,options?)` returns a link or `nil,reason`. A pair accepts one link. Existing placement is preserved. `rig.links` holds records with `a,b,mode,joints,strength,load`, plus cord parameters where relevant. `rig:disconnect(a,b?)` returns the number removed. Omit b to release everything at a, including routed cords.

| Mode | Effect |
| --- | --- |
| `fixed` (default) | Three separated Rapier pins constrain relative position and orientation. |
| `hinge` | A Rapier bearing allows one spin axis. Differently aligned local frames use two separated pins. |
| `drive` | A powered bearing that also admits ordinary objects as rotors. |
| `rope` | Slack until stretched. A winch can shorten the rest length. Pass a pulley part for a two-leg route, false for direct tension, or nil to choose a nearby pulley when connecting. |
| `spring` | Damped extension and compression. An active spring endpoint adds its `stroke` (default .8 m) to the rest length. |

For bearings, pass a world `pivot` and `axis` as named XYZ vectors, e.g. `{pivot={x=0,y=.7,z=0},axis={x=0,y=0,z=1}}` for a seesaw. Defaults use the wheel or axle centre and local +X, otherwise part b. Rigid fittings disable pair contact. Limit the connection gap in your game to match the visible fastener. Do not attach static scenery unless the design permits it.

Cord options include local `anchorA`, `anchorB` (default centres), `rest` (default current route length) and `stiffness` in N/m (850 rope, 180 spring). Forces act at both anchors. The pulley receives their opposite sum. Tension uses reduced mass, length rate and one-step implicit damping. A winch reels at `speed` (default 1.4 m/s) down to `minLength` (.25 m). A cord has no wrapping, sag collision or distributed mass.

Set `strength` on a link or its endpoints to allow rupture. The lower endpoint rating is the default, otherwise links are permanent until released. Cord load is absolute tension or compression. For finite-strength rigid mounts, load is an estimate from residual anchor separation times reduced mass divided by the squared timestep. Tune ratings at the intended solver rate. This estimate misses loads on a perfectly closed joint.

## Moving parts and signals

* A running `motor` splits its `torque` budget (13 Nm) across reachable drive bearings and wheel or axle hinges. It seeks relative `speed` (9 rad/s) with equal and opposite torque on both sides of each bearing. Mount a wheel on a hinge, or fix wheels to a hinged shaft. Native contact friction determines traction. A fixed wheel cannot spin relative to its support. Transmission through the connected frame is idealised, without gear teeth or power supply depletion.
* A `conveyor` grips contacts on its upper side along local +Z. Signed `speed` defaults to 2.6 m/s. Normal impulse, first-collider friction, slip and motor capacity bound the tangential impulse. A loose belt also receives recoil.
* A `switch` relays its state to devices reachable via rigid and bearing links. Bells strike on the on signal. An impact can toggle a switch or strike a `bell`. Contacts must exceed the previous impulse by `threshold` (default .32 N·s) plus a mass-dependent settling allowance. Short cooldowns suppress chatter.
* For handles, doors and drawers, use ordinary solver joints with local limits. A lever needs only a bearing and bodies that can bear on it. The rig doesn't require a recipe or a switch for passive forces.

## Air and water

A fan discharges along local +Z. Nominal `speed` is 18 m/s and `thrust` is 85 N. Nine weighted rays sample the aperture, spread and nearest solid hits in the solver. Distance, inlet angle and misalignment reduce transmission. Each captured ray leaves a tube along the exit axis, with turn reaction applied to the tube. Both fixed and loose tubes work. A sample hitting a registered body pushes at the impact point, limited by slip. The fan experiences recoil even with no target. `rig:air(x,y,z)` returns estimated speed and unit direction XYZ from the last step. Opposing flows can cancel. Samples have finite kernels, so small objects and narrow shadows can be missed.

A `tube` takes flow through either local Y end. A `funnel` accepts water at the +Y rim. For an elbow, `outlet={x=1,y=0,z=0}` turns the upper exit toward local +X. Apertures derive from the declared dimensions. Author hollow collider walls if solids should pass through. Solver rays check the channel for other obstructions.

Give any vessel `capacity` and initial `liquid` in litres. Tanks and buckets default to 65% of bounding volume and start empty. Upright vessels discharge when activated, at `rate` (default 3 L/s) through a +Z spout at rim height. Set `spout` for its reach beyond the front edge. Tipping spills over the low rim once the estimated freeboard runs out. A vertical stream can cross downhill channels before reaching an open rim. Overflow and misses leave the system. Each litre contributes 1 kg via the world's replaceable payload, with box inertia and a centre that rises with fill. Reserve the payload slot of these bodies for the rig.

Both flows have a six-hop budget. Air rays travel at most 7 m per hop and water falls at most 16 m. Transfers are instantaneous approximations. There is no sloshing, mixing, puddle simulation, stream travel time or incoming momentum. The spout itself is an ideal short outlet. Clearance beyond its tip is tested. A collecting rim is rectangular and accepts the incoming centreline.

## Observations

`rig.segments` is refreshed in place each step. Each record has source `a`, endpoints `x,y,z,tx,ty,tz`, and `kind,value`. Air samples report their share of nominal local speed, water reports L/s and rope segments report signed force (also used for springs).

The event array includes calls made since the last step. Each entry has `kind,a,b?,value`, where a and b reference original records. Copy IDs or measurements before serialising.

| Event | Evidence |
| --- | --- |
| connect, disconnect, snap | Endpoints, with estimated load on rupture |
| activate, ring | Device and optional source. Activation gives 0/1. A manual strike emits activation then a ring, subject to cooldown. |
| thrust, drive, convey | Source and affected part, with applied N, Nm or N respectively |
| pull | Cord endpoints and signed force in N |
| transfer, spill | Source, receiver if any and actual litres moved or lost |

For continuous effects, integrate values over time or follow distinct causal edges. Multiple rays can strike one target in a step. Count a meaningful physical result only after observing the recipient's movement or state change.

## Verification
