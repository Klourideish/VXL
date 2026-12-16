# ATLAS 0.2 • Data provenance

The upstream source is [MakeHuman Community, MPFB 2](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6) at commit `232321450cb8f1090efb30dd70465c6749dc94d6`, inspected 16 December 2026. [MPFB extension listing](https://extensions.blender.org/add-ons/mpfb/) · [MakeHuman](https://github.com/makehumancommunity/makehuman) · [MPFB target concepts](https://static.makehumancommunity.org/mpfb/docs/assets/concept_targets.html).

## Licence decision

[MPFB licence, sections B and C](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.md) distinguishes program logic under GPLv3 from graphical assets under CC0 1.0 Universal. The latter explicitly covers the base mesh, morph targets, rigs, expressions and mesh data. The [legal instrument](CC0.md) is copied from the pinned repository's LICENSE.ASSETS.md. [CC0 summary](https://creativecommons.org/publicdomain/zero/1.0/).

Only the following data under [src/mpfb/data](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data) were consumed.

| Data | Evidence and use |
| --- | --- |
| 3dobjs/base.obj | HM08's header separately records its explicit September 2020 CC0 release. The original credit names Data Collection AB, Joel Palmius and Jonas Hauquier. The body quads and joint markers supply correspondence. |
| rigs/standard/rig.default.json | Bundled rig under section C. Deformable cube names and the parent hierarchy identify pivots. |
| rigs/standard/weights.default.json | Its internal licence field additionally states CC0. Numeric skin weights supply the reduced palette. |
| 230 compressed targets | Section C covers bundled targets and expressions. Adult macro fields, regional changes and facial movement are identified by path and hash in the manifest. |

The [full manifest](provenance.json) lists each upstream relative path and SHA-256, Blender version, output data digests and key names. These files derive from that one checked revision. No third-party asset packs, external photos, FORMA scan references, GPL/AGPL program code, configuration logic or add-on scripts are part of the human kit. The Blender compiler is independently written and reads the graphical data directly. Only original authoring logic and compiled graphical data are mounted by the minimal host. Blender 4.5.18 LTS and NumPy 1.26.4 are offline research dependencies and are excluded from the runtime distribution.

Credit to the MakeHuman Team and MPFB contributors is retained for provenance. CC0 imposes no attribution condition. This record applies to the source graphics. It does not relicense the VXL runtime, the host projects or unrelated third-party materials. The VXL Windows distribution includes its original notices. 

## Modifications

The compiler averages the adult source families, selects and reduces rig channels, fits a continuous garment, refines head topology, conditions blink and smile motion, adjusts toe clearance, introduces support transforms, creates stable landmarks and encodes shared signed displacement fields. Iris and globe geometry, the animation sampler, interface and new coefficient relationships are original to this kit. The masculine and feminine gluteal responses are authored transformations of the same two CC0 direction fields. No claim is made that MPFB supplies two separate sex-specific buttock datasets or that these endpoints are demographic averages.


## 0.2 changes

This revision verifies all 160 source hashes in 0.1 and adds 73 graphical targets from the **same pinned commit**. They include paired portrait and regional controls and three adult mouth-opening targets. The compiler rejects conflicting target licence headers. The provenance manifest identifies all 233 inputs. The rig and topology are fitted derivatives. The 165 research keys include the open-mouth field whose tangent estimates jaw membership. Three further compiled fields are derived from regional shape differences and reduced rig membership. Their names are relief, mantle and brachial.

The deformation maps, facial fitting, hinge approximation, expression sampler, artistic ranges and example descriptions are authoring decisions in this project. None defines a measured population norm. The M0.33 player, Blender, Python environment and third-party add-on implementation are excluded from the CC0 claim.
