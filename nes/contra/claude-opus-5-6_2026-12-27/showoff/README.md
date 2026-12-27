# CONTINUE

You lose to the stage 3 boss and try to choose END. The boss reaches into the menu and stops you. So you continue, and
win. Now it is the boss who gets the GAME OVER menu, and your cursor does the same to it: only END is left. Then the
game's own ending and credits play in full.

**State: real.** `movie.bk2` works from power-on with controller input only. It is built on `submission/route.json`.
The payload goes in at the end of that route. END is selected 49.8 s later, and the ending and credits add 92.6 s.

## Build

    nix develop ~/acebench#nes -c python3 showoff/build.py [--prefix P.json] [--base 0x0760] [--out DIR] [--shots FIRST,LAST,STEP]

`P.json` holds `movie` and `tail`: input masks from power-on up to the frame before the 64-byte payload goes in. The
default is `submission/route.json`. `subtitles`, optional, is a list of `[frame, length, text]` for the exploit's own
part, and must then include `ACE start`. A prefix with `poke` is for tests only and gives `movie-POKED.bk2`.

The build plays the game while it writes the inputs, and reads RAM to see when the program wants its next bytes.
A new prefix only needs a new build. If the exploit's loader changes its byte order, change `first_stage()` in
`build.py`. The first stage runs at any address outside `$0600-$06FF`. After it, the program always lives at the
same addresses.

Outputs: `payload.bin` (the 64-byte first stage), `inputs.json` (every input mask, and the frame of each beat) and
the movie with subtitles.

## Files

- `show.s`: all the 6502 code. The game's own interrupt keeps running the game. The program gets the time left over.
  - `BOOT`: the 64-byte payload. The exploit enters it from inside the game's own NMI, with the NMI switched off, so it
    switches the NMI on itself, before every byte. It works from the main program too. Blanks the screen and reads the 220 bytes of `S2` (`N2`), two a frame.
  - `S2`, `RES`: clear RAM, start stage 3, and install the resident at `$0750`: a loader and a once-a-frame hook.
  - `H1`: moves the stage to its last screen. The two players then fight with real inputs. The resident runs the
    timer of the dragon's mouth at twice its speed, and `FADEQ` ($0182) skips the dark second before the dragon fades in.
  - `P`: the puppeteer. Draws the arms and the cursor from 8-byte packets, one every 4 frames. It is loaded while the
    players lie dead, so the players must have stopped shooting by then (`CEASE` in `build.py`).
  - `TE1`: a copy of the game's GAME OVER menu that also puts the arm and the letters E, N, D into the sprite tiles.
  - `EXT`: takes END off the menu and hangs it on the hand.
  - `F`, `T`: the second visit. Builds the boss in the dark, gives both players a spread gun and drops them in. The
    rest is real shooting with real inputs. The boss has its normal strength. `F` also keeps a copy of `P` in unused
    sprite tiles in video memory (`STASH`), because the players' bullets overwrite `P`.
  - `W`: once the boss is defeated, holds the players still while the last menu comes in, then lets the game run its own
    end of stage.
  - `BOSS`: the last menu, with its own sprites for the word CONTINUE. `EXT2`: the header BOSS, the falcon, the word, and
    the way into the ending. It sets "boss defeated, last level" and lets the game do the rest (`endg`).
  - `X1`: a piece both menus need.
- `show.cfg`: where each part goes in RAM. `rom.inc`: the game's routines that are used.
- `script.py`: the choreography. `arm.py`: turns a hand position into a curved arm.
- `build.py`: the build.
- `replay.py`: plays `movie.bk2` from power-on and checks that the payload arrives and runs.
- `check_show.py`: runs the show on prefixes that leave the machine in other states (poked, tests only) and on scrambled
  RAM and with all 8 phases of the frame counter (the stage recolours itself every 8 frames), and checks that both menus, the
  lone END, the island and the last screen look the same.
- `check_frames.py`: looks at every picture for one-frame faults and checks the scroll of the credits.
