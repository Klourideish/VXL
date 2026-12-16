# Third-party notices and source availability

Keep this file, [the licence scope](licenses/SCOPE.md) and **all of `notices/`** with redistributed copies of the player. The VXL terms do not limit upstream rights. VXL does not claim ownership of upstream components. No upstream endorsement is implied.

The repository includes the notice and source bundle for reference. The native runtime and its DLLs are supplied in the two Windows downloads. The source archives below contain only upstream dependencies.

## Dependency sources

The [component register](notices/components.json) identifies version, upstream archive URL, SHA-256, declared licence and notice references for the Windows dependency graph, including build tools. This is a conservative list. A build or macro dependency may contribute generated code or vendored native material. Inclusion does not establish linkage. [Collected notices](notices/Cargo-notices.txt) group identical texts by ID. For alternative licences including Apache-2.0 we rely on [Apache-2.0](notices/Apache-2.0.txt) where available, retaining additional required texts including BSD and Unicode terms. Otherwise use MIT where available with all conjunctive terms, or the indicated single licence.

**MPL 2.0 source is included locally.** Symphonia 0.5.5 and its nine listed sibling crates, and triple_buffer 8.1.1, are covered by the [Mozilla Public License 2.0](notices/MPL-2.0.txt). Their complete, unchanged published source packages are in [covered-sources](notices/covered-sources/). Each `.crate` is a gzip-compressed tar archive. Open with a compatible archive tool or extract one in a fresh folder with `tar -xf FILE.crate`. Names, direct upstream downloads and hashes are also in the register. You may use, modify and redistribute that source under the MPL. No proprietary VXL restriction applies to it.

## Native and embedded materials

- SDL 3.4.20 is under the [Zlib licence](notices/SDL3.txt). The LLVM-MinGW UCRT 20261117 C++ and unwind libraries carry [LLVM terms and exceptions](notices/llvm-mingw.txt) and applicable [MinGW-w64 notices](notices/MinGW-w64.txt). VXL removed nonessential binary symbols from the three supplied DLLs. They are distribution copies, not pristine upstream binaries.
- [Rust standard library and dependency notices](notices/Rust-standard-library.txt) accompany the Rust 1.100.0 Windows x64 build. Additional licence texts are under `notices/Rust-*`.
- Luau 709, Lua, mlua, Clipper2 bindings and their Boost-licensed Clipper2 implementation, QR Code generator, mesh processing, physics, graphics, audio and other crates are identified by the register and collected notices. See also [meshoptimizer](notices/meshoptimizer.txt).
- Barlow SemiBold and Noto Sans JP Medium are embedded under the SIL Open Font License. See [Barlow](notices/Barlow-OFL.txt) and [Noto Sans JP](notices/NotoSansJP-OFL.txt). The fonts retain their licences. No Microsoft font file is supplied.
- For kits containing ATLAS, the [MPFB asset licence](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.md) covers the upstream base mesh, rig, weights and deformation targets under [CC0](notices/CC0-1.0.txt). Credit to the MakeHuman team and MPFB contributors. The developer kit records the revision and hashes beside Human 0.2. No MPFB application or add-on code is included.

Python, NumPy, editor extensions, operating system fonts and GPU drivers are external tools or system resources. They are not bundled by this kit.
