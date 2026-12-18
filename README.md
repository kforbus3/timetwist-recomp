# Time Twist — FDS static recompilation (English)

A native Linux build of *Time Twist: Rekishi no Katasumi de...* (タイムツイスト 歴史の片隅で…, Nintendo,
Famicom Disk System, 1991) with the fan **Time Twist English Translation v1.1**.

The game's 6502 code is statically recompiled to C with
[fdsrecomp](https://github.com/mstan/fdsrecomp), the Famicom Disk System engine built on
[nesrecomp](https://github.com/mstan/nesrecomp)'s cycle-accurate backend. The real disk BIOS runs,
recompiled from your own `disksys.rom`. Every program file on all four disk sides is compiled
ahead of time at the address the game loads it to. Code the build has not seen falls back to an
interpreter, so the game still runs correctly.

Your disks and BIOS are build inputs only. This repository contains no game data, BIOS, or generated code.

## Features

- **One program for both halves.** Part 1 (Zenpen) and Part 2 (Kouhen) are two disks, four sides in all.
  The game turns to whichever side it asks the BIOS for, including the switch to Part 2.
  You never press a disk button. Disk loads run unpaced.
- **Saves go to a file beside the program**, as the disk writes them. The disk image is never modified.
- **English applied for you.** `setup.sh` takes the original Japanese disks, downloads the translation's own
  patcher at a pinned commit, applies it and checks the result.
- Save states, rebindable keyboard and controller, full screen, integer scaling and an in-game menu
  (the engine's [recomp-ui](https://github.com/RetroPortingToolKit/recomp-ui)).

## What you need

There are no download links for any of these. Dump them from disks and hardware you own.

### 1. The original Japanese disks

Your own dumps of both Disk Cards of the Japanese release, *Time Twist: Rekishi no Katasumi de...*: Zenpen (Part 1)
and Kouhen (Part 2), each a double-sided disk. Use them as dumped, untranslated.

Raw images of 131,000 bytes (two sides of 65,500). A 16-byte fwNES header (`FDS\x1a`) is accepted and removed.

| Disk | Disk ID | Accepted dump |
|---|---|---|
| Zenpen (Part 1) | `TT1` | SHA-256 `b9424dd29ee195a9fa9ac4f844f058c380e30f7aca741218789fa8611f741916` |
| Kouhen (Part 2) | `TT2` | SHA-256 `f62a7424fe489cbe479c3ebaabe4ce62d85127601ffd3d08abd4e5a0dc39442a`, **or** the No-Intro dump: CRC32 `A7D51BFA`, SHA-1 `e0747e6ba6111fad733c832e6ca7c0172f4c056e`, SHA-256 `c9963de403502f99a136235bd97fc6a882658db9a633fcb176e4be67fd21415e` |

A single four-side image (Zenpen followed by Kouhen, 262,000 bytes) works too; pass it with `--disk`.
These are the same inputs the translation's patcher accepts. A disk that is already translated is refused: start from the Japanese originals.

### 2. The English patch — downloaded for you

[Time Twist English Translation v1.1](https://github.com/matt-dawidowicz/time-twist-fds-english-translation)
(release v1.1.0, MIT). `setup.sh` fetches only its `release_patcher/` folder, at commit
`2e517d6ca786aefece8526b46c524abcbc296b48`: v1.1.0 plus the later commit that pins the hashes for a No-Intro Kouhen.
It then runs `TimeTwistPatcher.py --four-side-only` on your disks and accepts only these results:

| Combined English v1.1 image | SHA-256 |
|---|---|
| from the standard Kouhen | `4bbccb13033b39570b3fe3eb64fbeba4a9bd4c5c73248852f22665e4a3a9e17a` |
| from the No-Intro Kouhen | `302d432105068ac6338dbe84c75301489b955e63a90b89ecc3050f1dd12e9cc3` |

### 3. The FDS BIOS

The Famicom Disk System BIOS, dumped from your own Disk System RAM adapter: `disksys.rom` (any file name): 8,192 bytes, CRC32 `5E607DCF`, SHA-1 `57fe1bdee955bb48d357e463ccbf129496930b62`.

## Requirements

Linux on x86-64, about 200 MB of disk space and a few minutes to build. Tested on Debian 13:

```sh
sudo apt install git cmake ninja-build build-essential python3 pkg-config \
    libsdl2-dev libgl-dev libopengl-dev libfreetype-dev libharfbuzz-dev zlib1g-dev
```

You need CMake 3.20 or newer, Python 3.11 or newer, and SDL2 and OpenGL development files.
FreeType and HarfBuzz are optional; the launcher uses them for emoji. Ninja is optional, and
`make` is used without it. `setup.sh` checks the tools it needs.

## Build

```sh
git clone --recurse-submodules https://github.com/kforbus3/timetwist-recomp.git
cd timetwist-recomp
./setup.sh --zenpen "Zenpen.fds" --kouhen "Kouhen.fds" --bios disksys.rom
# or, with both parts in one image:
./setup.sh --disk "Time Twist (Japan).fds" --bios disksys.rom
```

`setup.sh` does the following:

1. Checks your disks and BIOS against the tables above.
2. Downloads the translation's patcher and applies it.
3. Writes `TimeTwist.fds` and `bios/disksys.rom` into the checkout. Both are git-ignored.
4. Builds the engine and recompiles the game into `build/`.

Other options are `--build-dir DIR`, `--jobs N`, `--headless` (no window, for scripted runs), and
`-- CMAKE-ARGS`.

## Play

```sh
./run.sh                 # window
./run.sh --fullscreen    # borderless full screen; --windowed switches back (saved in config.ini)
```

`run.sh` starts the game directly, skipping the engine's launcher. Settings are kept in `build/config.ini`.

### Controls

| NES | Keyboard | Controller |
|---|---|---|
| D-pad | Arrow keys | D-pad / left stick |
| A | Z | A (bottom face button) |
| B | X | X (left face button) |
| Start | Enter | Start |
| Select | Backslash | Back |

| Program | Keyboard | Controller |
|---|---|---|
| Menu (display, audio, disk drive, controls) | Escape | RB |
| Save states | F7 | Back + L3 |
| Rewind | F8 | Back + R3 |
| Fast-forward (hold) | Tab | RT |
| Disk (show the drive; press again to turn the disk) | D | LB |
| Full screen | F11 | — |
| Screenshot | F12 | — |

All bindings can be changed under the menu's **Controls** page. In the game, choose commands with the D-pad and **A**.
**Start** opens the game's own **Save** menu.

### Part 1, Part 2 and saving

- The title menu offers **Start**, plus **Load** once you have saved. **Part 2** appears after you
  finish Part 1, when the game writes its end-of-Part-1 save. Part 2 doesn't start by booting the
  Kouhen disk; the translation's [walkthrough](https://github.com/matt-dawidowicz/time-twist-fds-english-translation/blob/main/docs/WALKTHROUGH.txt)
  and [notes](https://github.com/matt-dawidowicz/time-twist-fds-english-translation/blob/main/docs/PART1_PART2_HANDOFF.md)
  explain the handoff.
- The save is written to the Part 1 disk, even while you play Part 2. The program turns to that
  side and back by itself.
- Disk saves are kept in `build/saves/TimeTwist.fdssave`, written when the drive stops after a save, when
  the disk is ejected and at exit. Save states (F7) only work with the build that made them.
- Turn automatic side changes or fast loading off under the menu's **Disk Drive** rows. With
  automatic changes off, press the Disk button when the game asks for a side, and again while the
  notice shows to turn to the next side.

## How much is native

The recompiler compiles each disk file at its load address, but it can only follow the code that
static analysis reaches. The game's script engine reaches much of its own code through jump tables.
`tools/ram_sites.txt` lists 3,894 instruction starts recorded in play, as disk file, address and
length only. At configure time, `tools/prepare_ram_views.py` reads their bytes from your image
into a capture file in the build directory, so they compile too. `tools/cyc_seeds.txt` does the
same for the BIOS routine that writes saves to the disk.

The following routes were measured with this build:

| Route | Frames | CPU cycles run natively |
|---|---|---|
| Boot, new game, prologue, first scene of Part 1 | 18,000 | 100.0% (22,799 cycles interpreted) |
| Boot with a completed-Part-1 save, choose Part 2, first scene of Part 2 | 6,000 | 100.0% |

On both routes, the native build matches the pure interpreter (`--interp-only`) frame for frame.
Machine state, memory and picture all agree, and the disk saves are byte-identical. Code that
only later scenes reach may still run on the interpreter, which gives the same result.

## Repository layout

| Path | What it is |
|---|---|
| `setup.sh`, `run.sh` | Build and play |
| `CMakeLists.txt`, `game.toml` | The game project (`fdsrecomp_add_game`), disk/BIOS options, automatic side changes and fast load |
| `bios/disksys.toml` | Identity of the accepted BIOS (no BIOS bytes) |
| `tools/ram_sites.txt`, `tools/prepare_ram_views.py` | Extra RAM code sites (addresses only) and the generator that reads their bytes from your image |
| `tools/cyc_seeds.txt` | BIOS addresses for the disk-write path |
| `fdsrecomp/`, `recomp-ui/` | Engine submodules, pinned |

## License

This project's own files are under the [MIT License](LICENSE). The submodules and the downloaded patch
keep their own licenses: fdsrecomp and nesrecomp use the
[PolyForm Noncommercial License 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0),
with their own additional permissions. That means **no commercial use** of a build. recomp-ui
and the English translation are MIT. See [NOTICE.md](NOTICE.md).

*Time Twist* and the Famicom Disk System are trademarks of Nintendo. This project is not affiliated
with or endorsed by Nintendo or by the translation's authors.
