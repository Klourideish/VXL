# Trust boundary

**Use only projects, packages, sidecars, tools and presets from people you trust.** A VXL project contains executable Luau. Treat it like software. Even opening a library can parse file metadata. Validation starts the game entry. Preparation, baking, production packing, replay, Play and Workbench can execute author code. Workbench can execute new edits automatically.

## Before opening a download

- Check its origin and compare its hash with a trusted publisher's copy. A checksum supplied alongside a tampered download cannot establish identity. On Windows, use `Get-FileHash -Algorithm SHA256 .\FILE.zip`.
- Keep unknown packages out of `games/` and away from the live workspace. Review code and mounts as plain text in a restricted editor. Never run a downloaded helper, launcher or agent instruction just because a project requests it. Ask before sending someone else's code to an external AI service.
- Do not run VXL as administrator. Use a separate low-privilege account or disposable, isolated machine with networking disabled if evaluation of unfamiliar content is necessary. Keep private files and credentials outside it. Back up progress.
- Use a clean writable directory with the matching program and three DLLs. Keep per-user save, music and graphics storage private. Do not import someone else's caches or DLLs.

## What the preview limits

The host loads text chunks in a [Luau sandbox](https://luau.org/sandbox/), removes general file, OS, debug and dynamic load functions, and restricts imports to project modules and resolved providers. It applies a script memory budget and interrupt deadlines. It checks package names, expanded lengths, duplicate and case-colliding entries and entry types. Extraction stages a new directory. These checks cannot authenticate authors, guarantee bounded native calls or isolate faults in parsers, GPU drivers, third-party code or the host process. A malformed or expensive project may hang or terminate the process. Validation, hashes and successful replay do not certify safety.

Save slots are keyed by manifest ID, not publisher. Two games can share a slot or world identity. Use a fresh private `VXL_SAVE_DIR` and `VXL_CACHE_DIR` for tests. The usual locations are under `%LOCALAPPDATA%\VXL`. Logs, replays, screenshots, save exports and reports may contain local paths, player names or private content. Review before sharing. Package contents are extractable.

## Optional access

- **Local control** is off unless `--ipc` is supplied. The loopback socket is unauthenticated. Other local processes may launch projects, inspect or alter state, inject input, request captures or close VXL. Only use it temporarily on a trusted machine. Never forward the port.
- **Companion and Pocket** room creation requires `VXL_ALLOW_COMPANION=1` in this preview. Browser rooms and discovery expose network services. **Session Link** uses explicit `VXL_SESSION` endpoints and `VXL_PHRASES` enables a local message inbox. Keep them unset. Only use private test networks with consenting participants. Do not expose ports publicly or share join links or codes. No Android app is bundled.
- **Music** has no default scan directory. A trusted game with the music provider can inspect tracks and store derived data when `VXL_MUSIC_DIR` is configured. Select only dedicated music you can use. Packaged sound effects and Bento Brawl's own music need no folder access.
- The supplied launchers disable the optional network and music environment settings locally. Direct CLI sessions inherit your environment. Use a fresh shell, inspect any existing `VXL_*` settings and close testing sessions afterwards.

## Report privately

Use GitHub's **Security → Report a vulnerability** if available on the official repository. Otherwise request a private contact through a minimal issue without sensitive details. Do not post exploit files, private paths, join codes, saves, dumps or unredacted logs in public.
