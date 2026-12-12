# Biome Music

Put one audio file per environment in this folder. Filenames must match the biome cue (the `EnvironmentID` raw value).

| Environment   | Filename stem   | Example          |
|---------------|-----------------|------------------|
| Ember Run     | `emberRun`      | `emberRun.m4a`   |
| Summit Step   | `summitStep`    | `summitStep.m4a` |
| Ghost Glass   | `ghostGlass`    | `ghostGlass.m4a` |
| Low Crawl     | `lowCrawl`      | `lowCrawl.m4a`   |
| Storm Pass    | `stormPass`     | `stormPass.m4a`  |
| Crystal Cave  | `crystalCave`   | `crystalCave.m4a`|
| Lattice Forge | `vectorFoundry` | `vectorFoundry.m4a` |
| Gyre Gate     | `orbitGate`     | `orbitGate.m4a` |

The original stereo cues for Lattice Forge (46.834 s) and Gyre Gate (49.040 s) follow the previous stage lengths. The silent Normal junction still starts at the end of the cue.

## Tutorial master track

| Cue        | Filename         | Notes                                      |
|------------|------------------|--------------------------------------------|
| Tutorial   | **`tutorial.m4a`** | Single continuous track (~2:51). Required. |

The director uses the same scaled run clock as the practice gates. The master continues
through both choices. Normal mode still has a silent junction between tracks.

| Time | Lesson |
|------|--------|
| 0:00–0:26 | Catch tokens, dodge walls and build Flow |
| 0:26–0:56 | Duck in Low Crawl, then rise in Summit Step |
| 0:56–1:12 | Read a portal and preview Token Surge, Aegis and Magnet |
| 1:12–1:41 | Choose a lane, then try the selected biome and power-up |
| 1:41–2:00 | Catch and merge alternating halves in Crystal Cave |
| 2:00–2:09 | Preview Close Call, Overdrive and Bonus Bank |
| 2:09–2:36 | Choose a second portal and play its challenge |
| 2:36–2:51 | Pick a run mode and learn where to practice |
| 2:51–2:56 | Practice summary over the baked-in silence, then menu reveal |

Supported extensions (first match wins): `.m4a`, `.mp3`, `.wav`, `.caf`, `.aiff`.

## Notes

- Aim for roughly **45 seconds** per biome track (a few seconds shorter/longer is fine). The run stays in that biome for the track length, then crossfades to the next.
- Prefer **AAC `.m4a`** for size/quality on Apple platforms.
- Do not nest files in subfolders; keep them directly in `Music/`.
- This `Music` folder is an Xcode **folder reference**, so new files here are copied into the app bundle on the next build without editing the project file.
