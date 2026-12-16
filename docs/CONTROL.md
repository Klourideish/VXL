# Local control and replay

For long headless runs, add `--render --timing-window 900`. Between 120 and 36,000 samples are accepted. Detailed `performance` timings cover the last window. `total_measured_frames` covers the run. `timing_scope.intervals` includes each complete non-overlapping group and an optional shorter final group. CPU frame and update distributions are per group. Memory and regional counters are snapshots at its end, including cumulative reads. Use a weighted average of means for a run mean. Percentiles cannot be averaged. Raw rows compact periodically, so transient retention may approach twice the window. The interval list grows with the number of groups. The option does not change simulation, Play's rolling telemetry, or default short replays. Keep full samples for per-pass comparisons across an entire trace.

Use these tools when a game needs scripted input, state inspection, diagnostics or screenshots. [Game creation guide](LUAU.md) · [Mesh diagnostics](MESH_INSPECTION.md)

## Inspect a running game

**Local control has no authentication.** Any local client that can connect can send commands, including loading projects and writing captures. Use a private session for trusted projects and close it afterwards. See [security](../SECURITY.md).

Launch `vxl workbench <id-or-path> --ipc` or `vxl play <id-or-path> --ipc` to enable local control on `127.0.0.1:47320`. Use `--ipc=PORT` to select a different port. Launching without the flag leaves the socket closed.

For a screenshot, run these commands from another PowerShell session. Use an unused PNG filename. The running game resolves relative screenshot paths from its working directory.

```powershell
Set-Content -Path .\vxl-screenshot-request.json -Encoding Ascii -Value '{"cmd":"screenshot","path":"playtest.png"}'
.\vxl.exe control --file .\vxl-screenshot-request.json
```

The CLI also accepts an inline JSON argument. Use `vxl control --port PORT` if you changed the socket port. A client connecting directly sends one UTF-8 JSON request followed by a newline on each TCP connection. The runtime replies with one newline-terminated record containing `ok` and either `result` or `error`.

| `cmd` | Additional fields | Result or effect |
| --- | --- | --- |
| `status` | | Interface, tick, pause state, build identity, active project generation and resolved pins |
| `library` | | Rescan the game library and report manifests |
| `launch` | `game` | Open a game ID, project directory or package |
| `mode` | `mode` | Switch to `play` or `workbench` |
| `pause`, `resume`, `restart` | | Control the current session |
| `step` | optional `count` | Pause and advance 1–1200 simulation ticks |
| `reload` | optional `preserve` | Load revised code with live state by default |
| `state` | optional `path` | Read the exposed state or a dotted field, using 1-based array indices |
| `set` | `path`, `value` | Change a live field while preserving its type |
| `input` | `player`, `action`, `down` | Inject a held action or its release |
| `perf` | | Read rolling simulation, submission, present, GPU timing, preparation and resource diagnostics |
| `controllers` | | List player identities and input devices |
| `pocket` | `start?` | Read the platform room's browser and Pocket join links, install link, QR rows and player seats. The launcher displays `pocket_qr` and the manual `address` and `code`. Set `start` to `true` to open it. |
| `logs` | | Read recent runtime messages and game `print` output |
| `fullscreen` | | Toggle desktop fullscreen |
| `screenshot` | `path` | Write the next rendered frame to a new PNG file |
| `quit` | | Close the app |

To exercise a precise input sequence live, pause, send an `input` press, `step` the desired tick count, then send the matching release. Query `state` or capture a screenshot to inspect the result. [Input mappings](LUAU.md#input) · [Workbench state example](LUAU.md#inspect-and-tune-in-workbench)

### Reload behaviour

Workbench polls individual project file signatures and the external asset and capability sources resolved by the current project. It detects additions and removals inside the editable directory. A candidate runs with the current state and is installed after a successful validation draw. A change to the manifest's simulation frequency starts a fresh session at the new rate after validation. The active generation and state survive a failed reload. The `project_generation` in `status` only advances after installation. Use `reload` to retry an invalid edit with the current state, or `restart` to discard it.

## Replay and capture

Use `vxl replay <id-or-path> trace.json` for a repeatable simulation run. Set the trace's `simulation_hz` to the game's rate. Older traces default to 120 Hz. VXL rejects a mismatched rate before starting the replay. Events are applied before the numbered zero-based simulation tick. Checks inspect state after the specified number of completed ticks. Dotted paths address game state. The process exits with a nonzero code if a check fails.

Add `--screenshot PATH.png` to render the final frame to a PNG. Use `--width` and `--height` to set the capture size. [Playable Luau example and its replay trace](LUAU.md#verify-gameplay-without-a-window)

Use `vxl replay GAME TRACE --capture-frames NEW_DIR --capture-fps 60 --width 1920 --height 1080 --from 240 --count 720` for an offscreen image sequence. Capture FPS must divide the game's simulation rate. A 120 Hz trace with that six-second slice produces 360 frames. Replay captures are silent.

## Performance diagnostics

Use `vxl control` with `{"cmd":"perf"}` to investigate a live performance issue. For a repeatable measurement, add `--render` to a replay to measure a frame per tick, or use `--render --window --realtime` to measure a fullscreen slice at the game's simulation rate. Run `vxl replay --help` for slice and report options.

Run `vxl build-info` to identify the executable. Replay output and live reports record the runtime version, supported game API, engine build-input fingerprint, and source revision available at build time. The resolved project reports its version, API generation, content digest and pinned capability graph. Runtime version, project API and capability contract versions advance independently.

The existing `fps` and `frames` fields count host frame submissions. In `presentation`, `present_calls` counts calls on a successfully acquired surface and `offscreen_submissions` includes submissions that lacked a surface or timed out. Present calls do not measure display scanout. Acquire, timeout, reconfigure and queue-busy counts use the measured frame window. Busy and simulation-priority counters count scheduling pumps. `simulation_window.executed_ticks` counts all fixed steps executed in the replay measurement range, including any after its last submission.

The sampler associates each GPU query with its frame submission serial, keeps every completed readback and excludes pre-window and post-window samples. Replay drains pending queries after the measured window. `gpu_timing` records issued, valid, invalid, pending, unsupported and skipped samples. `gpu_ms` describes completed GPU frame timings, including the queued render work recorded between the timestamps. It does not include unrelated CPU work or display time.

Pass `--gpu-passes` to Play, Workbench or a graphical replay to include `gpu_pass_ms` in the performance report. It times persistent local shadow map work, opaque depth plus per-view resets, opaque colour with lighting, and translucent colour with lighting. The remaining interval includes vectors, target resolve and the presentation blit when present. A multiview frame sums the intervals for all its cameras. Each interval uses the GPU clock, so the colour intervals include geometry and raster work as well as lighting. `supported` and `complete_frames` identify devices and frames with usable in-pass timestamps. The ordinary frame timing remains available on devices that only support encoder timestamps. Use separate uninstrumented runs for throughput because timestamp boundaries can change driver scheduling. Capture-only timings include synchronous PNG readback in their host frame interval.

The status includes `execution` for camera work, `live_elapsed_ms` for pacing and host latency, and separate active CPU distributions for frames with and without updates.

The `cpu_phases_ms` fields distinguish device polling and fence wait, acquire and retry, frame queue submission, the call to present, resize, and capture readback/encoding. `update_ms` and `draw_script_ms` measure work on the game thread separately from renderer geometry and submission. Live update time includes ordinary audio command processing. `perf.run` reports the fixed simulation frequency, completed ticks and cumulative elapsed nanoseconds inside Luau updates and native physics steps, plus the number of native steps. Physics steps called from Luau are included in the update total. Compare counter differences within the same project generation. Replay reports the same counters for its full run and the measured render window. `preparation` reports project loading, initial VM work and cooked-resource reads. Live reports also expose time to the first game frame submission and present call after opening or reloading a project.

`resources` distinguishes Luau allocator bytes, GPU attachment sizes, resident mesh, colour sheet and paint canvas payloads, and reusable spatial stream capacity. Project payload bytes are the sizes of the resolved file buffers. These are scoped engine counters. Driver memory, process overhead and mixer-owned playback buffers require separate measurements. `spatial_pass_draws` provides the colour draw, opaque depth prepass and overlapping-view depth reset counts.

`active_cpu_ms` summarizes the per-frame sum of update, script draw and renderer work. These are elapsed host intervals, including queue submission and any blocking inside present. They exclude separate acquisition, fence waits and capture. Use the measured frame interval for pacing. CPU and GPU intervals overlap.

`spatial_selection` starts after script and retained scene filtering. Candidate instances minus frustum and occlusion rejects give submitted instances. Triangle totals count geometry once per instance across all cameras. They include triangles later clipped or depth-rejected. The report also counts resident sheet layers and array bindings, views that reused the previous selection, views with a receiver index and views using the compact indexed pipeline. `local_visibility_views` counts cameras configured for coherent sky visibility, including cameras accelerated by the index.

`retained_lighting_bytes` reports the allocated GPU bytes for the packed shadow-tree, receiver index and irradiance buffers. `shadow_upload_bytes` and `probe_upload_bytes` are their actual per-frame writes and are included in `instance_upload_bytes`. The matching `*_cache_hits` fields count unique ranges reused from an earlier frame, after deduplicating shared handles within the current frame. `lighting_cache_cpu_ms` measures the host check for existing GPU ranges and stages changed ranges for upload. It is included in `render_cpu_ms`.

Play, Workbench and presented realtime replay pump the game's fixed simulation while the GPU's frame queue is full. The host draws a fresh state when a slot is available, so a skipped presentation opportunity does not discard simulation steps. It retains up to 200 ms of elapsed time at every configured rate and processes at most eight steps between event polls. A stall longer than that bound or an overloaded simulation can still slow the clock. Synchronous screenshots may block and have their own timing.

The `simulation_ticks` and `simulation_ticks_per_second` fields count clock-driven updates accumulated between rendered frames, including updates that ran while waiting for a free GPU slot. In uncapped offscreen replay the rate measures fixed-step throughput. In live Play and presented realtime replay it measures the sustained simulation rate over the sampled frame intervals. Queue backpressure handled by the host appears in frame intervals instead of the renderer's blocking wait field.

`audio_samples` in live `perf` records ordinary mixer decodes, hint requests, cache hits, failures, evictions and cached PCM bytes for the current game. `prewarm_duplicates` counts resident or pending hints. `prewarm_dropped` counts pressure drops. A foreground miss can cancel a waiting hint (`prewarm_cancelled`) or overlap a dispatched one (`prewarm_overlap`). `scheduled_unprepared` counts scheduled plays needing synchronous decode. Synthesised tones are separate. Within this report, `rhythm` and `music` are process-wide. Check `rhythm.skipped_spans` for history lock contention, `rhythm.dropped_presses` for timestamp overflow and `rhythm.cache_hits` for transport reuse. `music` reports queued analyses and playbacks, retained results and estimated bytes, superseded demand and source reads. Replays use a session save and disable audio.

## Prepared checks and attribution

`validate GAME` loads the project, starts a session-only VM and checks the loading draw.
`validate GAME --prepared` completes preparation before drawing. `--first-tick` adds
one empty-input update and another draw. Each report includes the runtime fingerprint,
project digest, pins, clock, readiness and phase outcomes. A failed hook returns an
error exit code. No interactive room is available. Initial project load errors go
to stderr. A game depending on an interactive room still needs a live check.

Play allows the manifest's preparation step budget and 120 seconds of active preparation.
The editor resets the budget for new stages. Baker uses its own deadline. Workbench
keeps the running VM until the candidate prepares and draws. UI reload advances once
per pump, while explicit IPC reload waits for the result. Two large projects can
temporarily coexist. Restart the process if the machine cannot accommodate both.

Replay starts with empty slots, counts at least one player, and uses only the trace.
Each edge is timestamped at its simulation tick. SDL window close is still honoured.
Use interactive Play and IPC for mixed hardware and synthetic controls.

Set `$env:VXL_PROFILE='1'` before launching the runtime for optional CPU scopes,
then use `Remove-Item Env:VXL_PROFILE`. A replay separates preparation from rendering
and omits the trailing screenshot from runtime scopes. A headless replay without
`--render` covers all ticks. The live `perf` profile accumulates from installation.
`profile.inclusive` measures host-wall time including callees. Nested times overlap.
`views_by_ordinal` sums selection work by submission order and counts accepted instances,
triangles, logical batches, atlas source requests, distinct mapped rows per view and
fallbacks. Selection time includes comparison and job body time. Parallel bodies overlap.
`worker_threads` counts pool workers started. Retained GPU geometry and host high water
are different quantities.

Preparation profiles attribute each callback to `state.stage` at return, falling back to
`prepare`. Use short stable labels. `calls` counts preparation steps including the last
ready step. The profile samples Luau memory at step boundaries, records the slowest step
in `work` and retains at most 128 product paths and their latest outcomes. `payload_bytes_by_path`
counts expanded project files once per physical path, separate from decoded or GPU memory.
