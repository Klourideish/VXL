# VXL M0.33 · Public Technical Preview

Build a game in Luau, inspect it as it runs and ship the same project as a playable package. VXL combines fixed-step simulation, vector drawing and mathematical 3D construction in one Windows runtime. You can describe a character with curves and surfaces, pose it once for multiple cameras and bake its geometry for the player.

**[Play Bento Brawl](QUICKSTART.md)** · [Explore the game](games/bento-brawl/README.md) · [Make your first game](tutorial/README.md) · [Browse the API](CAPABILITIES.md)

[![Bento Brawl gameplay. Four delivery bots face off on a flying sushi platter.](docs/images/Platter.png)](games/bento-brawl/README.md)

## Get the Windows preview

Open **Releases → VXL M0.33 · Public Technical Preview 1 → Assets** on GitHub. Choose **VXL-M033-Developer-Windows-x64.zip** to play and build, or **Bento-Brawl-1.0.1-Windows-x64.zip** just to play. Check the ZIP against **SHA256SUMS.txt** before running it.

The repository and GitHub’s source archives contain the editable projects, authoring tools, guides and notices. The executable, DLLs, launchers and ready-to-play packages come in the release downloads. [Using a clone](QUICKSTART.md#using-a-clone)

## From the platter to the code

Extract the entire ZIP and double-click **Play Bento Brawl.cmd**. Pick a bot with the arrows and press Enter. Hit Z to return flying food. First to five ring-outs wins. For two players, press F at the picker before starting.

Open the extracted **developer** folder in your editor or AI coding environment. Run **Edit Bento Brawl.cmd** for Workbench. Compare the [helmet construction](games/bento-brawl/robots.luau), [shared geometry](games/bento-brawl/shop.luau), [match simulation](games/bento-brawl/match.luau) and [synthesised score](games/bento-brawl/synth.py). Miso, Nori, Yuzu and Ume share the stage with no imported character models.

## Choose a starting point

| Try | What to inspect |
| --- | --- |
| **Play Buoy.cmd** · Z between the posts | [A complete one-button game](games/buoy/main.luau) with no optional providers |
| **Play Lantern Line.cmd** · arrows to steer, C to deliver | [Districts and persistent changes](games/lantern/district.luau) with a separate world file |
| [Tide Run](tutorial/README.md) | Create a fresh project, bake a vector sailboat, win a replay and launch a package |
| [ATLAS 0.2](assets/LIBRARY.md#atlas-02) | Editable anatomy, skin, lighting, hair and pose recipes |
| **Open Living Room.cmd** · Z and X to change view | [Residential Living Room](assets/LIBRARY.md#residential-living-room) with twelve reusable pieces and nine finishes |

Find both collections in the [asset catalogue](assets/LIBRARY.md). For your own props, see [efficient asset authoring](docs/EFFICIENT_ASSET_AUTHORING.md) and the [Precision guide](docs/PRECISION.md).

Windows x64 and a working Vulkan driver are required for playback. No build toolchain, account, AI service or network connection is required for local development. Workbench runs and reloads code you edit in your own editor. There is no visual level editor in this kit.

This preview is for trusted projects. **Opening or validating someone else's project can run code.** Read [security](SECURITY.md) and [known limitations](KNOWN_LIMITATIONS.md) before importing content.

[Authoring guides](docs/README.md) · [AI instructions](AGENTS.md) · [Release notes](RELEASE_NOTES.md) · [Developer licensing guide](LICENSING.md) · [Third-party notices](THIRD_PARTY_NOTICES.md) · [File manifest](COMPONENTS.json)

**Free for personal and commercial games, with no royalties.** You keep your rights in your creations. You can ship the unchanged proprietary runtime with a finished game. Original authoring and example code uses MIT. Original creative assets and guides use CC BY 4.0. See [licence terms](LICENSE.md) and [component scope](licenses/SCOPE.md).
