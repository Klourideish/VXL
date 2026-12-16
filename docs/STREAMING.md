# Streaming worlds

With M0.33, `W.window` accepts an optional `forecast` on each observer. Supply an absolute one-based cell in the same grid as `region`. Only the centre of that observer's `prefetch` square changes. All other radii still follow the real cell and pins remain authoritative. Omit the field for the original centred policy. Start with one cell of forward anticipation, clamp x and y independently before flattening and invalidate a prediction on reversal or teleport. Reissue demand when it changes. Compare `world.bytes_read`, `world.late` and `world.wait_us` over identical routes. A narrower forecast can save reads and still miss a sharp turn. Keep the resident set adequate for interaction.

Pin `world-stream@0.1` in the game’s runtime 0.4 manifest. This native provider starts one page reader when the game calls `open()`. Games without an open stream have no world worker, region scans or cache. Inspect the [module](../capabilities/world-stream@0.1/module.toml) and generate exact project declarations with `vxl types PATH`.

## Scheduled worlds

The [world architecture guide](WORLD.md) extends this page with compressed dependency groups, scheduled activation, a region-indexed simulation calendar, bulk edits, GPU hints. The byte-page example below remains valid. Only an open stream runs a reader.

## Author and deliver

The standard-library [pack author](../tools/world_pack.py) writes a small `assets/world.json` descriptor and an adjacent `world.vxw` to the project. For example, from the preview root after `.\vxl.exe new example --with world-stream`, with a blank assets directory run the following Python.

```python
from tools.world_pack import pack
pack("games/example", "harbour", 512*512, [bytes([i]) for i in range(8)],
     assign=lambda region: (region * 7 + (region-1)//512) % 8, revision=1)
```

The first byte here selects a prepared layout. Use more data for individual authored details. Identical payloads share storage and cache entries. A region ID is an integer from 1 through count, independent of the selected page. Keep IDs stable across edits and use a stable entity key such as `dock/218/boat/3` that never changes when the entity moves. Change the world ID to create a separate save. Bump the revision on incompatible changes to refuse old saves. The engine does no implicit migration.

The VXW1 sidecar starts with four bytes of magic and three little-endian u32 fields for region count, unique page count and explicit-mapping flag. Each page has an absolute u64 offset, u32 length and 32-byte SHA-256. An explicit mapping adds one zero-based u32 page index per region. Without an assignment function and with distinct input pages, lookup uses `(id-1) % pages` and takes no per-region directory storage. The largest ID is 2,147,483,647. The directory is bounded by 256 MiB and the decoded budget. A single immutable page is 1 byte to 16 MiB. Only the validated directory and any existing sparse save are read synchronously at open. Payload range reads, allocation and integrity verification run on the worker. Game-specific interpretation of bytes stays on the simulation thread.

Use `vxl pack games/example out/example.vxl`. Ship **both** `example.vxl` and `example.vxw` in the same directory. The descriptor in the package binds the directory length and hash, sidecar size, world ID and revision. Keep the two basenames aligned. Pack, extract and import verify the transferred pages with one page of scratch. Opening a game verifies page hashes on demand. The hashes detect damaged or mismatched files and do not authenticate authorship.

## Transition rules

Collect demand from every player and camera before planning. Merge arrays by appending. Duplicates and overlaps are deduplicated, and missing sets are empty. One plan replaces the entire pending demand. Only replan when demand changes.

```luau
local W = require("world-stream")
local s = W.open()

-- During preparation or an update. Two players hold a jointed object across 22/23.
s:plan({
    visible = {21,22,23,24,22},
    resident = {25},                 -- staged resources independent of drawing
    gameplay = {22,23,24}, physics = {22,23},
    pins = {22,23}, prefetch = {26,27},
})
local change = s:commit()            -- use a fixed simulation boundary
for _,id in change.left do retire(id) end
for _,id in change.entered do attach(id,s:page(id),s:changes(id)) end
reconcileActors(s:regions("gameplay"))
reconcileBodies(s:regions("physics"))
```

Here the game implements the four callbacks. `resident` after commit is the union of explicit residents, visible, gameplay, physics and pins. Only prefetch may be absent at commit. `regions(set)` returns a sorted copy of the committed IDs. The physics and gameplay lists are independent. A region may move between these sets while staying resident, so use the lists to reconcile systems even when `entered` and `left` are empty. Attach/detach prepared scene templates for drawing and create/remove actual bodies through the physics provider. A region listed as visible is a rendering candidate. The renderer still performs its own culling.

`plan` enqueues missing required pages ahead of speculative pages. A replacement plan or `cancel()` removes obsolete requests. One already-started range read may finish and be discarded. Old committed data stays readable until the replacement succeeds. `page(id)` requires a committed ID and returns a private Luau buffer charged to script memory. Retaining old copies is the game’s responsibility. `commit()` waits for all required results, verifies success and swaps the sets atomically. A critical page error retains the previous generation. Handle the error with `pcall`, cancel or replace the failed plan. `ready()` means required results have arrived, including any errors. Use this only for presentation. Never choose a gameplay tick using readiness, timings, queue depths or I/O counters. Slow storage can stall a commit. Plan ahead and commit at known ticks.

### Handover and persistence

Include both endpoints and the entire connected component in the plan before crossing a seam. Keep their physics IDs active until every joint, held object and player has a safe destination. Pins protect residency independently of camera demand. Once both endpoints are committed, the following code records a transfer with one stable key. Move or rebase the live group together before dropping the old pins on a later plan.

```luau
s:transfer(22,23,"dock/218/boat/3","moored","departed")
s:checkpoint() -- one immutable pending transaction
-- At a save confirmation boundary
s:flush()
```

Transfer atomically replaces the destination record and writes the source marker. Omitting the marker deletes the old override. Use an explicit marker when the immutable source would otherwise respawn the entity. `edit(id,key,text)` sets any regional override, including in unloaded regions. A nil value clears the override. `read(id,key)` returns the override or nil. `changes(id)` copies the current regional dictionary. Keys are 1–255 UTF-8 bytes and values at most 64 KiB.

Persistent Play uses `game-<game>.worlds/world-<world>.vxj` under the save directory with an exclusive writer lock. Replay, validation and preparation in session mode have in-memory edits only. Explicit replay --checkpoint-dir isolates both slot saves and journal commits in the selected directory. `checkpoint()` serializes changed keys in stable order and dispatches one background write, joining any prior writer first. `flush()` also waits for this write and reports failures. Call it for durable confirmation. Dropping the VM waits for in-flight writes. It does not checkpoint unsubmitted edits.

The journal stores checksummed append frames. Both ends of a transfer share one transaction. The next open ignores a short final append, rejects corrupt complete frames and refuses identity or revision mismatches. The next write truncates an incomplete tail. Initial creation and compaction use a synchronized temporary file and same-directory replacement. Compaction runs when appending would exceed the configured disk allowance. All live changes must fit the sparse in-memory index. Reopening scans the bounded log and checkpointing may serialize all live edits during compaction. No network replication or transactional coupling to ordinary game saves is provided.

### Precision

Store each horizontal axis as a signed 32-bit cell and a finite local offset in Luau numbers. `W.normalize(cell,offset,cellSize)` handles negative offsets and returns a cell and offset in [0, cellSize). `W.relative(cell,offset,originCell,cellSize)` subtracts integer cell coordinates before scale and addition in f64. Pass nearby results to the renderer and physics engine. Shift a connected group and its history coherently at an update boundary. Use separate view origins where distant cameras require them. These helpers do not automatically rebase bodies.

## Resource controls

Choose a profile and override only what the project needs. For example, an initial 7×7 activation in update with a 9×9 prefetch ring can use the following settings.

```toml
[capacity]
version = 1
profile = "world"

[capacity.world]
pending_reads = 128
commits_per_tick = 64
```

| Field | Charged demand |
|---|---|
| decoded_mib | Directory, plan metadata, union of old and incoming required payloads, one maximum-size retiring read |
| prefetch_mib | Unique speculative page bytes outside the target core |
| pending_reads | Distinct new required page keys plus speculative keys, irrespective of worker timing |
| commits_per_tick | Newly resident region IDs across all commits that simulation tick. Initial preparation is exempt |
| tracked | Live stable identities including sleepers and event-only records |
| advance_limit | Due rows per advance, including alarms and promotions |
| prime_kib | Per-frame geometry upload allowance for priming after required geometry. Zero disables priming |
| journal_mib | Charged sparse rows including dirty keys, and a separate bound on log size. Host admission allows snapshot overlap |

No pool is eagerly allocated at its maximum. See `vxl resources` for resolved profiles. `s:stats()` exposes committed addressable, resident, visible, pinned, gameplay, physics and prefetch counts. `pages` and `bytes` count successful retained payloads across pending and committed demand. `directory_bytes` and `journal_bytes` are separate. `queued` counts still-wanted unfinished reads. `reads`, `bytes_read`, `cancelled`, `evictions`, `commits` (entered IDs), `generation` (successful barriers) and `wait_ms` are cumulative. `errors` counts currently retained failed page results. These figures exclude renderer resources, script copies and the operating system file cache.
`blocked_commits` counts successful barriers that entered a condition-variable wait. `max_wait_ms` is the largest single barrier time. Timings include the lock and required-result checks even on cache hits. At plan, commit, cancel and stats boundaries the VM updates the resource counters, including `world.wait_us`, `world.max_wait_us`, `world.blocked_commits`, reads, cancellations and set sizes. These diagnostic gauges mirror the value in both used and allocated fields. They are sampled, so a late speculative completion can appear at the next boundary.

Workbench replacement VMs on the simulation thread share the save lock and finish any pending writer before reading the last checkpoint. A VM based on a superseded snapshot cannot write over newer progress. A separate process cannot acquire the same world for writing concurrently.
