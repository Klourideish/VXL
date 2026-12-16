# VXL M0.33 component licences

Kyle Morgan licenses the original portions listed below for `vxl-m033-preview.1`. The table applies wherever the component appears, including inside a package, prepared asset or executable. The legal texts govern each grant. Individual credits, upstream licences and public-domain dedications remain intact. No rights are claimed in third-party or public-domain material.

The root `COMPONENTS.json` lists the files in this copy with scope, size and SHA-256. The [upstream register](../notices/components.json) describes dependencies of the Windows release. The Git repository contains reusable authoring materials and notices. The two Windows downloads add the runtime. Rows apply only to components present in your copy.

| Component and paths, when present | Terms |
| --- | --- |
| Kyle Morgan’s native portions of `vxl.exe`, Play, Workbench, Baker, renderer and compiled native providers | [Proprietary runtime](../LICENSE.md) |
| `SDL3.dll`, `libc++.dll`, `libunwind.dll` and third-party code or fonts embedded in the executable | Upstream terms under [notices](../THIRD_PARTY_NOTICES.md), including Zlib, Apache-2.0 with LLVM exceptions, OFL and MPL |
| `capabilities/**` Luau, manifests and web client code, `docs/luau.d.luau`, API metadata, game manifests, editable example and kit code, executable snippets, tools, launchers, tests, traces, templates and configuration | [MIT](MIT.txt) for original implementation and interface material |
| Original authored designs, models, illustrations, expressive layouts, compositions and recordings, including artwork constructed by code, `*.wav` and `docs/images/**` | [CC BY 4.0](CC-BY-4.0.txt) for the creative work. The implementation remains MIT. Use both sets of notices if distributing both. |
| Original prose, README, authoring references, agent guides and accompanying images | CC BY 4.0. Code blocks implementing examples use MIT. Legal instruments, upstream notices and factual provenance records retain their respective status. |
| `assets/shared/human@0.2` basis, graphical schema data and `*.skin` data, plus dependent ATLAS kits | CC0 for upstream MPFB graphical material. Original creative additions under CC BY 4.0 where protectable. Factual provenance records retain their existing status. Original authoring logic under MIT. See the pinned [MPFB licence, section C](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.md). |
| `assets/shared/ashcombe@0.1` and `development/ashcombe` | Residential Living Room recipes and host code are MIT. The original pieces, finishes, scene design, room image and instructions are CC BY 4.0. |
| `games/lantern/assets/general` | Lantern Line dependencies follow the same MIT code and CC BY 4.0 original creative content split. |
| `playables/*.vxl`, world sidecars, prepared products, compiled sheets, audio and embedded providers | Containers carry underlying component rights. Original expressive map and game content uses CC BY 4.0, code and functional schemas use MIT. Third-party rights survive conversion. |
| `notices/**` and third-party source distributions | Their own existing licences. Supplied without added restrictions by VXL. |

## Giving credit

For material under CC BY 4.0, identify the work, credit **VXL Contributors**, keep the supplied individual credits, copyright and disclaimer notices, link the [licence](https://creativecommons.org/licenses/by/4.0/) and source where supplied, and describe modifications, including prior changes. Use a form appropriate to the medium. Keep the copyright and permission notice in copies or substantial portions of MIT software.

For example, when using a Bento Brawl robot, the Luau construction code is MIT. The character artwork is CC BY 4.0. The same distinction applies to the audio generator and the resulting music and sound effects. Retain both notices when sharing both.

Neither MIT nor CC BY grants endorsement or trademark rights. AI-assisted work may include material in which no exclusive rights arise.
