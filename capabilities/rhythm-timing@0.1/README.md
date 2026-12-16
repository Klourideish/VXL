# Rhythm timing

Pin `rhythm-timing@0.1` with `runtime = "0.3"`. The capability owns one active audio transport per game. The existing `vxl.audio_play`, `vxl.audio_beat`, simulation inputs and sound effects keep their existing contracts.

```luau
local timing = require("rhythm-timing")
local handle

local function update()
    if not handle and timing.available() and vxl.pressed(1, "start") then
        handle = timing.play("assets/song.ogg", -1.5, 0.8)
    end
    if not handle then return end
    for _, press in ipairs(timing.presses(handle)) do
        if press.position then
            -- Compare press.position directly with the authored note time.
        end
    end
end

local function draw()
    if not handle then return end
    local position, status = timing.position(handle)
    if status == "playing" and position then
        -- Project visible notes using this position on each rendered frame.
    end
end

return {update = update, draw = draw}
```

- `play(path, start?, gain?, paused?)` replaces the previous track and begins an asynchronous decode. Paths are project assets. The transport accepts mono/stereo PCM WAV, Ogg Vorbis, MP3 and FLAC, up to 16 MiB compressed and 192 MiB decoded. A negative start supplies sample-counted silent pre-roll, up to 30 seconds.
- `position(handle)` returns position in source seconds, status, decoded duration when known, and an optional error. Status is `loading`, `playing`, `paused`, `stopped`, or `error`. A stale handle returns `nil` values. Pause, resume, seek and stop return whether the handle is current. A seek takes effect as the queued audio reaches the output. The latest decoded track is cached for replay and preview.
- `presses(handle?)` reads this update's chronological logical button-down edges. Each edge includes `player`, `action` and a monotonic `time` in seconds. A valid handle adds the source `position` when the edge happened inside a playing span. The same update can include several edges for an action. Keyboard and physical controller events retain SDL timestamps. Local control input is timestamped when VXL receives it. Read this API within `update(dt)`.
- `position_at(handle, time)` maps any time on the `now()` clock to the source position, while the track is playing. Use it for input that carries its own timestamp, such as Companion motion events whose `at` field is already on this clock (see [Companion gesture mode](../companion@0.3/README.md#gesture-mode)). It returns `nil` outside a playing span.
- **Local music.** `play("music:<id>")` uses [music-library](../music-library@0.1/README.md) tracks up to 96 MiB, including Ogg Opus. Check `analysis.playable` before building a chart. A decoded cache hit avoids file I/O. A miss opens and reads the file on the music worker. Poll `position` for errors such as a changed file, then rescan the library when appropriate. Replacing a loading track or stopping its handle discards any outstanding result.
- `now()` returns the same monotonic clock as press timestamps. Headless replay uses deterministic tick time for timestamped input. `available()` reports whether the session can attempt audio output. Headless and muted runs have no playback position, and audio device or decode failures report `error` during live playback.

The runtime schedules source samples in the audio output callback and projects their positions against the same monotonic clock as SDL input. It estimates queued output using backend callback timestamps. Windows shared-mode output uses buffer occupancy and a continuous sample timeline to estimate that queue. Endpoint processing, wireless devices, speaker distance, display presentation, and input hardware can add latency. Treat those offsets as calibratable and keep the game simulation step out of judgement calculations. Keep a short expiry margin for timestamped events that arrive on a later update.

For live verification, compare the [control report](../../docs/CONTROL.md) before and after a run. A rise in `audio_samples.rhythm.skipped_spans` means a callback could not publish its timing span. Lookup may clamp to the preceding span until the next publication. `dropped_presses` counts edges beyond the timestamp buffer. Replay can verify judgement logic separately from device timing.
