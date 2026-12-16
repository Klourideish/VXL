# Music library

Pin `music-library@0.1` with `runtime = "0.4"`. It gives a game read-only access to the player's own music folder, with background musical analysis and a small per-track cache for derived data such as charts. Pair it with [rhythm-timing](../rhythm-timing@0.1/README.md) to play a track on the sample clock and [rhythm-chart](../rhythm-chart@0.1/README.md) to turn an analysis into choreography.

```luau
local library = require("music-library")
local timing = require("rhythm-timing")

local track = library.scan()[1] -- scan once when the player opens the song picker
local analysis, handle, problem

local function update()
    if not track or analysis or problem then return end
    local status, progress, result, err = library.analyse(track.id)
    if status == "error" then problem = err return end
    if status ~= "ready" then return end
    analysis = result -- keep this table through any choreography coroutine yields
    if analysis.playable == false then
        problem = "Choose a shorter track for playback."
        return
    end
    if timing.available() then handle = timing.play(track.source, 0, .85, true) end
end

-- Poll timing.position(handle) until paused before arming a live song start.
```

- **Roots.** The preview has no default music folder. Set `VXL_MUSIC_DIR` explicitly for a trusted project. Only select a dedicated folder with music you can use. Search is recursive. `roots()` lists folders and `available()` reports whether any exist.
- **Tracks.** `scan(refresh?)` returns rows `{id, title, artist, album, file, format, size, source, analysed, bpm, duration}`. Supported files are Ogg Opus, Ogg Vorbis, MP3, FLAC and WAV up to 96 MiB. `title` and `artist` come from the file name ("Artist - Title", with video-site decoration such as "(Official Video)" and "｜ channel" removed), because downloaded files often carry uploader names in their tags. `id` is a short hash of the relative path, size and modification time, so an edited file gets a new id. `source` is `music:<id>`, which `rhythm-timing.play` accepts directly.
- **Analysis.** `analyse(id)` starts a background job on first call and returns `status` (`working`, `ready`, `error`), `progress` 0–1, the analysis table when ready, and an error message. A typical song analyses in about a second. The analysis holds `bpm`, `period`, `confidence`, `duration`, `beats` (seconds), per-beat `strength`, `half` and `quarter` off-beat strength, `bar` position 1–4, `energy`, `low` and `high` band energy, `onsets` with `onset_strength`, `sections` `{t, label, energy}` labelled Intro, Verse, Build, Chorus, Drop, Break or Outro and snapped to four-bar phrases, and `grid`, the same beats and sections as `VXLBEAT` text for [beatmap](../beatmap@0.1/README.md).
- **Cache.** Results live under `%LOCALAPPDATA%\VXL\music-cache\<id>\` (`VXL_MUSIC_CACHE` overrides it). `store(id, key, text)` and `recall(id, key)` keep derived text, such as a generated chart, next to the analysis. Keys are short file-safe names and text is capped at 2 MiB. `forget(id)` removes pending demand or an in-memory result and lets a failed request retry. It preserves files on disk. Analysis cache version 4 includes exact source frame counts. Older analyses are recomputed on demand.
- **Never written.** The capability only reads music files. Nothing is copied into game packages, saves or logs; distributed games carry no user music.

## Preparing a selection

- `scan()` reuses the in-memory list and cached summaries. The first scan and `scan(true)` walk directories and read summaries synchronously. Keep them in the picker. After a file changes, rescan and choose its new ID.
- Poll the selected ID. The analyser shares a worker with rhythm playback. Playback takes priority at job boundaries. Up to eight analyses can wait, with repeated IDs sharing one job. New demand supersedes the oldest waiting analysis when full. Polling that ID again requests it again. Finished jobs are retained in order of recent use, up to 32 entries and an estimated 8 MiB.
- Check `analysis.playable` **before** generating choreography. It tests the rhythm transport's 192 MiB limit using `analysis.frames` at `analysis.sample_rate` Hz. A 48 kHz source fits up to 524.288 seconds. A longer track may still be useful to a chart editor. Analysis accepts up to 43,200,000 decoded frames and 30 minutes, whichever is shorter. Device availability and file changes can still affect actual playback.
- Keep the returned analysis while generating the chart. Calling `analyse` again when ready constructs a fresh Luau table.

**Method.** The decoder mixes packets directly to mono, halving rates of 44 kHz and above. A 1024-sample Hann window with a 5 ms hop gives 30 log-spaced bands, from which the analysis takes positive spectral flux plus separate low (kick) and high flux. Tempo comes from autocorrelation of the flux with a broad prior around 122 BPM folded into 84–176 BPM. Beats are tracked by dynamic programming, regularised toward strong transients and checked for a half-beat shift. Downbeats follow kick emphasis and low-band change. Sections come from a novelty curve over per-bar energy and spectral shape, snapped to phrases. Window latency is compensated, and on a synthetic click track beats land within ±1 ms.

**Limits.** Music with free tempo, strong swing or long tempo changes is tracked with one global tempo. Analysis is heuristic: present it as a guide and let players calibrate timing.
