# View capture 0.1

Queue up to four crops of the current game canvas per frame. The asynchronous result includes everything composed in the crop, so reserve a clean aperture, exclude overlays and apply observer rules before submitting the camera.

```luau
local capture=require("view-capture")
-- In draw, using logical canvas coordinates and a unique integer ticket
local accepted=capture.request(17,80,90,640,360)
-- In a later update, poll until the ticket is nil
local ticket,pixels=capture.poll()
if ticket then
    local image=require("artwork").image(192,108,capture.rgba(pixels))
end
```

A readback needs an actual render. Simulation-only runs have no image. The game must tolerate lost or delayed tickets. The provider bounds outstanding copies, rejects invalid crops and never reads other windows. A result is a 62,208-byte printable RGB666 string representing 192 × 108 colour samples. Keep frame data outside JSON snapshots and the public game state. Decode into a buffer for artwork only when needed. Never resimulate an observation during playback.
