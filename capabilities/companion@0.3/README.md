# Pocket ink surfaces

> Preview restriction. Room hosting is disabled unless you explicitly set `VXL_ALLOW_COMPANION=1` before launch. Use a trusted private network only. No Android application is supplied. Pocket-specific calls are included for API reference. See [security](../../SECURITY.md).

Pin `companion@0.3` with runtime `0.4` and use Pocket 0.1.2 or later. The capability hosts a Companion browser room and Pocket scene protocol 1. An addressed Pocket scene can describe an opaque drawing surface. Pocket draws local pixel edits immediately. The game applies the same operations on the host and decides when the artwork is submitted and shown.

## Room size and identity

The host supports `companion.open({title = "My table", max_players = 20, pocket_only = true})`. Choose a limit from 1 to 20. Omitting it retains the eight-seat default. Also set the project's `players_max` to its supported maximum. Earlier hosts reject values above eight. This extension uses the existing Pocket protocol, including Pocket 0.5.1.

Address views and game records by the stable `player.id` in `room:players()`. IDs can exceed the room size after departures. A disconnected seat remains reserved for its resume token. A permanent departure releases the seat. In the Play launcher's Players tab, use Up and Down or the page button to reach later phones. Switching to a smaller standalone game exposes only that game's capacity, and clears the preceding game's private views. A collection running inside a single room should check each title's limits again at launch.

For large tables, publish private changes to the affected seats and keep animation on the client where possible. A burst of joins from one address can receive `rate_limit`. Simulated clients sharing an address should retry that response after a short delay.

## Ordered delivery

Call `room:poll()` once per simulation update and route every returned event. One poll takes up to 64 events, including at most 16 drawings or journal syncs combined. Remaining work stays in the room's bounded queue. During a drawing burst the host takes turns across artists, preserving each artist's exact order. Actions and presence changes form barriers. Button transitions and gestures stay in arrival order. No event can cross into a different game scope.

Reserve a new surface ID per owner and round. Check it again when handling an event, since the match can advance before a queued edit reaches the script. Apply through [Paint Stream](../paint-stream@0.1/README.md), reply with the cumulative accepted sequence and keep the sealed journal available for private recovery. Pocket already resends an outstanding batch after 400 ms. A transport acknowledgement only confirms queue admission. Put the result of applying a requested action in that player's `pocket.ack`.

`room:view` and `room:public` return `ok, message, code`. The optional third result is `busy` (retain dirty state and retry on a later tick), `unsupported_motion` (offer a compatible touch view), `invalid` (fix the view) or `closed`. Earlier hosts supply just the first two results. These are host API changes and use the existing Pocket wire protocol.

Sample `room:diagnostics()` occasionally. On an earlier host, check `if room.diagnostics then ... end` first. The result covers one game scope and contains no player data. If the worker is writing it can return the previous snapshot.

| Fields | Meaning |
| --- | --- |
| `queued`, `high_water` | Current and peak pending events. Ordinary traffic stops at 112 queued events, with 40 extra slots for lifecycle events. |
| `oldest_ms`, `max_wait_ms` | Age of the oldest pending event and highest observed time to poll. Pausing Play adds real elapsed time. |
| `deferred` | Cumulative events left at the end of successful polls. An event waiting two polls contributes twice. |
| `busy`, `lifecycle_full` | Ordinary admission refusals at capacity and attempts beyond the lifecycle reserve. Reconcile the roster through `room:players()` as well as presence events. |
| `stale`, `retries` | Revision or surface mismatches, and duplicate request IDs or immediately repeated edit sequences on the same private surface. These counters describe observed attempts, not network packet loss. |
| `command_full`, `reply_full` | Full host command channel and failed delivery into a connection's bounded drawing reply channel. Cumulative drawing replies are recoverable by retry or sync. |

## Private drawing

Publish `pocket.ink` in `room:view(playerId, view)`. Give each owner and round a fresh ID of 1–48 ASCII letters, digits, periods, underscores, hyphens or colons. Both dimensions accept 1–1024 pixels. Use an opaque `#RRGGBB` paper colour and 1–32 such inks. History accepts 0–64 committed edits and the timer accepts 0–86400 seconds. The drawing studio uses the available display and derives its background from the supplied portrait or landscape `bg`. Optional `title` sets the heading. Optional `text` and `accent` set the control colours. `inkNames` supplies accessible palette labels. Ordinary layout nodes can provide a waiting screen and instructions for older clients.

Clients echo the surface ID from the wire view. VXL scopes that ID to the current game session and translates it back to the authored surface ID for Luau events and replies. This preserves recovery within a running game and prevents a late drawing batch from reaching a new game session.

```luau
local phoneView = {
    title = "Private sketchbook",
    text = "Open this room in the current VXL Pocket to draw.",
    pocket = {
        version = 1,
        ink = {id = "round-1-seat-2", width = 480, height = 336,
            paper = "#FFF7E6", palette = {"#27223D", "#EB5670"}, history = 32, seconds = 60},
        portrait = {w = 420, h = 740, bg = "#E7DCF5", nodes = {}},
        landscape = {w = 740, h = 420, bg = "#E7DCF5", nodes = {}},
    },
}
room:view(playerId, phoneView)
```

## Ordered edits

Pocket 0.4.1 also reads an optional `ink.reference = {width, height, cells, opacity}`, a faint display-only picture shown under the paper. It is not part of the surface journal, is never replayed by `ink_sync` and is not validated against the surface palette beyond Pocket's own decoder. Earlier clients ignore it.

The authenticated socket can send `{type="ink", surface, seq, ops}`. Each operation is an array of integers. Coordinates range from zero through the last pixel index, and brush widths range from 1 to 64. Ink index zero selects the paper colour. Positive indices address the palette starting at one.

| Operation | Arguments |
| --- | --- |
| Begin and stamp | `[0, x, y, width, color]` |
| Extend the current brush capsule | `[1, x, y]` |
| Commit a stroke | `[2]` |
| Fill the connected flat-colour region | `[3, x, y, color]` |
| Make a shape | `[4, kind, x0, y0, x1, y1, width, color, filled]` where kind 0–3 is line, rectangle, ellipse or triangle, and filled is 0 or 1 |
| Undo | `[5]` |
| Redo | `[6]` |
| Clear | `[7]` |
| Submit | `[8]` as the batch's last operation |

The host worker rejects wrong owners, inactive IDs and malformed commands before queueing `{kind="ink", player_id, surface, seq, ops}`. It allows at most 40 operations per message, including up to four fills, shapes, undos, redos or clears. The socket caps each message at 2 KiB and applies an independent 40-message-per-second drawing limit with a 20-message burst. Preserve sample order and batch regular drawing operations at about 33 ms intervals independently of display refresh.

Use [Paint Canvas](../paint-canvas@0.1/README.md) with the given size, background and history count. Apply a batch only when its positive sequence is exactly one greater than the last accepted sequence. Commit a complete stroke as one history edit. Keep its last centre, width and colour across batches. Check the gameplay phase and verify legal stroke ordering before mutation. On a duplicate or rejected batch, leave the canvas alone. In all cases call `room:ink_ack(playerId, surface, acceptedSeq)` with the last applied sequence. A client keeps one batch in flight and retries the same sequence after a connection interruption. Scene revisions can change independently of the drawing sequence.

Set `sealed=true` when play ends on the sheet, and leave its addressed binding available while the client needs to acknowledge or recover it. Reject any new edit to a sealed sheet in game rules. The worker still passes an authenticated seat's duplicates and recovery requests. Publish a scene without the binding when leaving the drawing round.

## Recovery

Keep a bounded private journal of accepted operation batches per owner and surface for the duration of the round. For `{kind="ink_sync", player_id, surface, seq}`, the requested sequence is the last applied on the requester. Reply using `room:ink_sync(playerId, surface, lastIncludedSeq, ops, done)`. The response can combine successive accepted batches in order within the regular operation limits. Its sequence records the last included batch. Set `done=true` when the response reaches the tail. If the requester is already current, reply with its sequence, an empty operation array and `done=true`. The client can rebuild a blank canvas and its edit history by requesting from sequence zero. A resumed connection uses the same authenticated seat.

Acknowledgements and recovery replies use a small addressed queue separate from scene publication. The host methods report whether the networking command was queued. A stale binding or disconnected seat drops the reply, and the client can retry. Regular updates do not upload full-canvas screenshots. Keep the journal private and clear it when changing the surface.

Companion runs on the local network. Pocket scenes and artwork journals are individually addressed to authenticated clients. The game controls all public data and must keep private work out of the television renderer and public Companion view until the intended reveal.

## Landscape gameplay pad

Set `pocket.pad = {version=1, action="game.pad", stick={x=…,y=…,w=…,h=…}, buttons={…}}` on an addressed landscape scene. Each button supplies the same rectangle fields with a `label` and `bit` of `1`, `2` or `4`. The native client uses landscape scene coordinates. The browser uses its own thumb layout. Ordinary actions in `elements` and scene nodes remain available to older clients.

The game receives a regular addressed `action` event with a value such as `"64,-30,3"`. The first two values are signed integer axes from −100 to 100. The third is a mask of down buttons. Compare successive masks to detect press and release. Zero axes and a zero mask release every input. Expire the last sample after a short window and clear input when a player disconnects or the game changes phase.

Pad clients use bounded `pad` snapshots with the current view revision, declared action, `x`, `y` and `buttons`. Send immediately on button edges, at most once per 36 ms while dragging, and about four times a second while held at rest. The worker checks the addressed declaration and sends neither a receipt nor a reply for each snapshot. The pad uses its own 32-message-per-second allowance with a 12-message burst. Snapshots over that allowance are dropped silently, so clients pace themselves (see below).

**Stick styles (Pocket 0.3.0).** `stick.style` chooses how the stick rectangle behaves; older clients ignore it and draw the fixed stick.

- `"stick"` (default): a fixed thumbstick centred in the rectangle.
- `"float"`: the stick appears where the thumb lands anywhere in the rectangle, and its base follows a thumb that drifts too far, so the player never has to look down.
- `"dpad"`: a floating four-way pad for grid games. It snaps to one direction with a dead zone and hysteresis, sends the axis as ±100 on one axis, and gives a haptic tick when the direction changes.
- `"area"`: an absolute touch surface. The finger's position in the rectangle is sent as −100 to 100 on both axes and is kept after lift, so the game can map it onto its own surface (Pocket Party's Touchpad mode).

`stick.label` optionally names the stick. Every pad button gives a haptic tick on press. When the host republishes a view with the same pad action, Pocket resends the held state at once so input carries over.

**Pacing (Pocket 0.3.0).** Pocket keeps a client-side token bucket below each worker allowance (pad 30 per second with an 11-message burst, motion 26 per second with a 7-message burst) and reserves credit for edges: continuous samples wait when the bucket is low, button and gesture edges always go first, and a failed send is retried. Rapid taps are therefore never discarded by the rate limit.

## Mobile orientation

**Lock.** In an addressed Pocket scene, set `orientationLock` to pin the room layout while the view is shown:

- `"portrait"` or `"landscape"` keeps the layout in that orientation regardless of Android's auto-rotate setting. Landscape uses the side the phone is held on when the lock begins.
- `"held"` keeps the layout that is showing when the lock begins. The local `motion-center` action first turns the layout to the phone's current grip, if that is clear and different, and then centres the motion once the rotation settles.

Without `orientationLock` the player's Pocket rotation preference applies. Motion snapshots always use the active display rotation. Pocket 0.2.8 reads the lock; older clients ignore it.

**Guidance.** Set `orientation` to `"portrait"` or `"landscape"` and set `orientationAction` to a stable action for the active game. Add that action to `pocket.controls` with `maxLength = 9`. A view with native form elements can set `pocket.presentation = "panels"` and use the same fields.

Pocket sends an orientation report on entry, when it changes and after reconnection. The room receives it as a normal addressed action with value `"portrait"` or `"landscape"`. While a lock is active, Pocket 0.2.8 reports the phone's physical orientation: gravity, debounced for about a second, with no change while the phone lies flat. Otherwise it reports the layout orientation, as Pocket 0.2.2 and later do. Use the report for host guidance only.

## Addressed player portraits

Pocket 0.2.3 accepts optional `pocket.profile = {character, color, mood, intensity}` on an addressed view. A `portrait` scene node uses the same fields and `x`, `y`, `w` and `h`. Moods are `neutral`, `happy`, `excited`, `sad`, `surprised` and `annoyed`. Use the real events of play to drive the character face.

To receive the saved Pocket character, set `pocket.profileAction` and include the same ID in `pocket.controls` with `maxLength = 12`. The client submits a character ID on entry or when it changes. Validate the ID in the game and use the authenticated seat from the action. Existing clients can keep using their ordinary join appearance.

## Motion input

**Motion calibration.** The wire format stays unchanged. Centre records a fixed player frame from the fused pose. Directional travel uses player right, forward and up. Pitch reversals use player right. A dial twist uses the device normal and forearm roll uses the direction towards the player. Continuous tilt projects support force onto the resting basis. Pointing rotates the resting forward ray with the phone. Gravity-only devices lack relative yaw. The local 3D instrument shows the new pose and motion vectors without publishing them.

**Sensor timing.** All five modes can carry the existing optional `clock` and `age`. Timing uses the sensor sample, movement peak, wrist onset or button event as appropriate. Timestamped edges use the separate gesture allowance. A room still accepts legacy undated samples.

A private point or gesture declaration can opt into short-lived edge continuity with `edgeScope = "play.3"` (action ID syntax). Use a distinct token for each playable round or phase. A timestamped nonzero edge can cross at most two cosmetic revisions for 120 ms from replacement of its original view. The entire motion declaration and orientation lock must stay identical. Refresh, disconnect, binding and scope changes end continuity. Other revisions are strict. The event retains its original revision and estimated `at`. Enforce game-specific guards and age bounds. Pocket 0.5.3 resets partial gestures on scope changes.

Pocket 0.2.0 uses foreground Android sensors when an addressed scene declares `pocket.motionInput = {version=1, action="sport.motion", mode="tilt", rate=20, sensitivity=1}`. The existing Boolean `pocket.motion` still enables local decorative parallax. Motion input and parallax can be turned off through Pocket's touch-controls preference.

Motion modes are `tilt` for continuous display-relative steering, `swing` for a measured physical release, and `shake` for rattle events plus an optional explicit release. Give the labelled recenter control `localAction="motion-center"`. For sport swings in Pocket 0.2.4, use `localAction="motion-arm"`. Pocket measures the movement during the hold and sends gesture 1 only when a qualifying swing ends with release. A stationary tap sends no swing. For dice, keep `localAction="motion-release"` to submit the explicit shake-mode release. Supply ordinary touch equivalents and give each seat separate Touch and Motion modes where input could conflict.

The phone combines timestamped fused orientation, gravity or filtered accelerometer readings with optional linear acceleration and gyroscope samples. The neutral position is set on activation, recentering, or a display rotation. Positive X means the display's right edge is down, and positive Y means its bottom edge is down. `rate` selects 5–25 Hz for continuous snapshots. `sensitivity` scales the neutral-relative tilt axes by 0.5–2. A shake is a cue for feedback. The host chooses authoritative dice outcomes and validates accepted motion releases against the game's state and minimum power.

The worker accepts `{type="motion", action, revision, x, y, power, spin, gesture}` for the authenticated seat's matching addressed declaration and current view revision. Axes `x`, `y`, `spin` are integers from −100 to 100 and `power` is 0–100. It queues an ordinary `action` event with a value such as `"54,0,62,-18,1"`. Gesture 0 is a continuous sample, 1 is release and 2 is shake. The worker validates mode and range and applies a separate per-client 28-message-per-second limit with an eight-message burst. Motion carries neither raw sensor readings nor an absolute position, and no receipt is issued. Expire continuous input after about 350 ms without a sample and clear it on disconnect or game phase change.

### Gesture mode

Pocket 0.4.0 adds `mode = "gesture"`: physical movement recognition for rhythm and action games. Declare `pocket.motionInput = {version=1, action="beat.motion", mode="gesture", rate=10, sensitivity=1}` (sensitivity 0.5–2). The phone requests samples near 200 Hz and resolves gravity-compensated travel along horizontal right, forward and world up. Pocket 0.5.3 also accepts a compact vertical wrist reversal for Up or Down. Sustained tilts and relaxed returns are filtered. Twists use the screen normal or a roll about the viewing direction. The recogniser is `org.vxl.pocket.GestureRecognizer`, a plain Java class with its own unit tests, so other Pocket features can reuse it.

Gesture codes in `gesture`: 0 heartbeat, 1 left, 2 right, 3 up, 4 down, 5 clockwise twist, 6 anticlockwise twist (as the player sees the screen), 7 thrust (away), 8 return (toward), 9 shake started, 10 shake stopped. Heartbeats arrive at `rate` with `power` = shake energy 0–100, `spin` = a stroke counter (mod 100), and `x`/`y` = live right/up velocity. A recognised gesture carries `power` = strength. Pocket gives a light haptic tick on each gesture, and `localAction = "motion-center"` resets the recogniser.

**Timing.** Gesture-mode messages add `clock` (the phone's monotonic milliseconds, u32) and `age` (milliseconds between the sensor event and sending, 0–2000). Each connection estimates the phone-to-host clock offset as the smallest observed difference between host receive time and phone send time over a 20-second window, so queueing and Wi-Fi jitter do not shift it. The event value is unchanged, and the queued action gains `at`, the sensor time in seconds on the [rhythm-timing](../rhythm-timing@0.1/README.md) `now()` clock; pass it to `position_at` to judge against the song. Without `clock` the event has no `at`. Gestures 1–10 that carry a clock use their own allowance (12-message burst, 16 per second) so heartbeats never crowd out a rapid sequence; Pocket paces them separately.


### Point mode

`mode="point"` (VXL runtime with Pocket 0.2.7) provides relative pointing at the shared screen. Pocket 0.2.9 adds a `wheel` scene node for scrolling alongside it (see below).

- *Calibration.* Pocket fuses the game rotation vector, falling back to the rotation vector and never to gravity alone. `localAction="motion-center"` records a reference while the player aims at the screen centre. Pocket 0.5.3 calibrates a horizontal aiming ray between the display top and the back of the phone. Older versions choose just one of these axes.
- *Samples.* `x` and `y` are the change in heading and elevation since calibration, one-euro filtered and scaled so about ±18° of heading spans the screen at `sensitivity` 1. Their range is −100 to 100, with the screen centre at 0 and positive values meaning right and down.
- *Selection.* A scene node with `localAction="pointer-hold"` sends gesture 1 on press and gesture 2 on release. Every sample also carries the held level as `power` 100 or 0, so a lost edge can be recovered. Pocket 0.3.0 also counts presses: `spin` carries a press counter from 0 to 99 that increases on every press of the hold surface, so a host can recover taps whose edges were paced out (count the difference modulo 100 and treat an implausibly large jump as a client restart). The first press of an uncalibrated pointer calibrates it, and calibration is kept across views until the display rotates.
- *Validation.* The worker accepts gestures 0–2 for a point binding. Pointing is relative and drifts slowly in heading, so offer recentring. Treat positions as hints, snap to authoritative targets, and keep a touch alternative.
- *Compatibility.* Runtimes without this mode reject the view, so a game should republish without the binding.
- *Clicking and dragging.* A tap on a `pointer-hold` node is a press and release in quick succession. A drag is gesture 0 samples while held. Treat both as host-side interpretation of the same edges. Pocket Party's lobby calls a press and release in place a click and moves list content while a held pointer travels.
- *Scrolling.* A scene node `{type="wheel", x, y, w, h, action, detent}` (Pocket 0.2.9) sends signed notch counts (`"+3"`, `"-2"`) as the value of an ordinary action declared in `pocket.controls`. It sends without waiting for acknowledgement, at most about seven times a second with up to 12 notches each, so it stays inside the room's eight-per-second action allowance. Pocket provides the haptic ticks and a bounded inertial glide after a flick.

#### Explicit Centre confirmation (Pocket 0.5.1)

Optionally set `pocket.motionInput.centerAction` to an action name declared in `pocket.controls` with `maxLength = 1`. Keep the existing `localAction = "motion-center"` button. After a successful manual Centre, including any delayed layout turn, Pocket submits that ordinary action with value `"1"` for the current seat. Automatic calibration, failed attempts and ordinary centred samples send no confirmation. This reports a local reference reset. The phone cannot verify where the player pointed.

Keep the motion action stable when switching views. Remove `centerAction` when confirmation is no longer needed. Older clients ignore it, so offer a touch alternative or ask players to update. The existing action transport needs no runtime change.

#### Point and lift together (Pocket 0.5.0)

```luau
pocket.orientationLock = "landscape"
pocket.motionInput = {
    version = 1, action = "game.point", mode = "point", rate = 25,
    sensitivity = 1, flickSensitivity = 1,
}
```

Keep a `motion-center` button, a large `pointer-hold` surface and a touch-only alternative. With `flickSensitivity` present, an uncalibrated pointer centres on its first usable sample. Centre chooses the pointing axis again so a player can change grip after the landscape lock. Aim speed and lift sensitivity are independent. Positive lift sensitivity clamps to 0.5–2, with larger values accepting smaller movements. Zero keeps timed taps and disables lift recognition. Omit the field for ordinary pointer behaviour. Older Pocket versions ignore the field and retain manual pointing and taps.

The angular profile in `GestureRecognizer` follows the elevation of the calibrated aiming ray. An upward tip and beginning of a return produce one press and an immediate release. Pocket 0.5.3 requires about 2.2° at normal sensitivity, checks speed against excursion, rejects primarily lateral pans and waits up to 185 ms for reversal. A 115 ms guard and 25 ms of quiet limit bounce. Touch has its own 165 ms guard. Fast vertical aim corrections that reverse can still look like presses. Offer a sensitivity control and a way to turn lifts off.

Pocket keeps a fixed ring of 64 timestamped angles and filtered cursor positions. A lift's **gesture 1** carries the cursor near the beginning of the rise, the incremented press counter and the onset timestamp. Gesture 2 and subsequent samples resume live coordinates. Taps use the current aim. All samples on this binding carry the gesture clock, so the host receives `event.at` on the `rhythm-timing.now()` clock. Use the coordinates on the press itself. A later move cannot reconstruct a lost edge. The clock estimate includes residual network and sensor latency. Treat times as hints, bound any rewind, reject stale inputs and keep scoring on the host.

### Other motion controls

Use `motion-meter` and `swing-meter` scene nodes with `x`, `y`, `w`, `h`, `fill`, `stroke` and `fg` for local tilt or swing feedback. Set `stateLabel=true` to show sensor, preparation and release status above the meter. Both layouts can supply a child `pad` with geometry for the same authorized top-level pad action. A pad can omit its stick and carry only held buttons.

For host confirmation in Pocket's optional motion diagnostic, declare `pocket.motionDiagnosticsAction` as an addressed control that accepts `on` and `off`. While enabled, supply a distinct `pocket.motionInput` with `diagnostic=true` and `mode="tilt"`. Consume its gesture-0 samples in a dedicated handler and return `pocket.motionStatus = {received, x, y, power, spin}` in the same player's view. Use a monotonically increasing count for `received` and normalized values for the other fields. Throttle confirmation views to around four per second so the probe leaves gameplay traffic room. Restore the game's binding when the panel closes or the player disconnects. Raw readings stay on the phone.

Use `swipeAction="sport.swipe"` on a bounds-bearing Pocket Canvas node for an upward touch fallback. A clear swipe submits the encoded `x,power` pair as an ordinary action. Declare that action in `pocket.controls` with a bounded text length. Author a separate tap control for accessibility and clients without the swipe affordance.

## App-only rooms

Open with `companion.open({title = "...", pocket_only = true})` for a game that requires the native app. `room:qr()` and `room:info().join_url` then encode `vxlpocket://IPv4:port/ROOMCODE`. On Android this link opens Pocket with the local address and code filled in. This preview has no installer. Only present install options on hosts that supply one.

When an app-only game opens, it releases any browser seats carried over from the platform lobby and retains Pocket seats. The host declines browser joins while the native WebSocket remains available. The default room still supports Companion in a browser for existing games. Native protocol test clients can identify their WebSocket with `X-VXL-Pocket: 1`. Existing Pocket builds also connect with their native handshake. Both routes still use the same room code and reconnect credentials.

## Nearby tables

An open Companion platform session attempts to listen on UDP port 47321 for Pocket's on-demand nearby table search. It replies only to peers allowed by the selected private IPv4 interface. Each bounded query carries a fresh nonce and each unicast reply returns that nonce and the room's TCP port. Pocket uses the peer address and asks for the room code on the television. The optional exchange carries no room code, profile or seat token. Host firewalls and client isolation can limit discovery. QR and manual address entry use the same room independently.
