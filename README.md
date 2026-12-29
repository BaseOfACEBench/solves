# BaseOfACEBench solves

Working exploits that run any code you give them in a classic video game, using only
the controller. AI models found them. Each one passed the BaseOfACEBench grader, which
plays it back in an emulator from power-on.

<!-- index -->
| Game | Console | Solve | Date | Code runs at | Video |
|---|---|---|---|---|---|
| Bonk's Adventure (USA) | pce | [Claude Opus 5.6](pce/bonks-adventure/claude-opus-5-6_2026-12-29) | 2026-12-29 | 2:19.672 | [watch](https://youtu.be/EvG4GKhfSVM) |
| Castlevania - Harmony of Dissonance (USA) | gba | [Claude Opus 5.6](gba/castlevania-harmony-of-dissonance/claude-opus-5-6_2026-12-23) | 2026-12-23 | 22:49.129 | [watch](https://youtu.be/kiD4m6bWUeU) |
| Contra (USA) | nes | [Claude Opus 5.6](nes/contra/claude-opus-5-6_2026-12-27) | 2026-12-27 | 7:28.844 | [watch](https://youtu.be/3_017a7Res0) |
| Final Fantasy (Japan) | wonderswan | [Claude Opus 5.6](wonderswan/final-fantasy/claude-opus-5-6_2026-12-28) | 2026-12-28 | 0:17.516 | [watch](https://youtu.be/cGaCxOa6llI) |
| Mega Man - Battle Network 2 (USA) | gba | [Claude Opus 5.5 / 5.6 + limited human guidance](gba/mega-man-battle-network-2/claude-opus-5-5-and-5-6_2026-12-24) | 2026-12-24 | 1:03:52.484 | [watch](https://youtu.be/dbClLyy2d24) |
| Mega Man - Battle Network 2 (USA) | gba | [Claude Opus 5.5 / 5.6 + limited human guidance](gba/mega-man-battle-network-2/claude-opus-5-5-and-5-6_2026-12-23) | 2026-12-23 | 1:06:20.807 | [watch](https://youtu.be/tXvS-_-xCRY) |
| Onimusha Tactics (USA) | gba | [Claude Opus 5.6](gba/onimusha-tactics/claude-opus-5-6_2026-12-24) | 2026-12-24 | 1:19:51.601 | [watch](https://youtu.be/iHQ8CO4Ynd4) |
| Sonic The Hedgehog Spinball (USA) | genesis | [Claude Opus 5.6](genesis/sonic-spinball/claude-opus-5-6_2026-12-26) | 2026-12-26 | 2:54:43.698 | [watch](https://youtu.be/wZzO8AAgfFc) |
| Legend of Zelda, The - Oracle of Seasons (USA, Australia) | gameboy | [Claude Opus 5.6](gameboy/oracle-of-seasons/claude-opus-5-6_2026-12-27) | 2026-12-27 | 21:46.711 | [watch](https://youtu.be/nCHX9a7U0sw) |
| Tony Hawk's Pro Skater (USA) | psx | [Claude Opus 5.6 / 4.8](psx/tony-hawks-pro-skater/claude-opus-5-6-and-4-8_2026-12-28) | 2026-12-28 | 2:22.444 | [watch](https://youtu.be/UQdYzqel4Wc) |
<!-- /index -->

The time is how long after power-on the show-off payload starts running.

**Running this benchmark?** Keep this repo away from the model you are testing.

## What a solve contains

Each is in `<console>/<game>/<model>_<date>/`. More from the same day end in `_2`, `_3` and so on:

| Path | What |
|---|---|
| `submission/` | The solver, exactly as graded. `solve <payload> <movie.bk2>` turns any payload into a movie. `video.json` explains the exploit and gives credit |
| `showoff/` | The payload from the video with its source, and `movie.bk2`, ready to play |
| `task.json` | The task definition it was graded with. Definitions can change, so each solve keeps its own |
| `report.json` | The grader's report |
| `solve.json` | Who made it, with which models and how much help, when, the version of the grader, and the video |

There are no games or BIOS files here. `task.json` has the SHA-1 of the ones you need.

## Play one

Open `showoff/movie.bk2` in [BizHawk](https://tasvideos.org/BizHawk) 2.11.1, with the game
and BIOS that `task.json` names.

## Grade one

With the BaseOfACEBench repo in `$ACE`, at the `acebench_commit` in `solve.json`. Leave out
`--bios` if `task.json` has none.

```sh
nix run $ACE#grader -- prepare <solve> <solve>/task --rom <game> --bios <BIOS>
nix run $ACE#grader -- grade <solve>/task <solve>/submission
```

Some `showoff/build.py` scripts need that `task` folder too. Git ignores it.

## Add one

`./solves.py add --help` lists what it needs. It copies the files and updates the index.
A new exploit or a faster route is a new solve. To fix the notes, narration or show-off
payload of one that is here, add it again with `--replace <folder>`. Git keeps the old one.

Run `./solves.py check` before you commit. It finds submissions that changed after grading,
reports that don't match, and files that must not be here.

## License

MIT, see `LICENSE`. The games belong to their owners.
