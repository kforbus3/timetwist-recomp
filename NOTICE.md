# Third-party notices

This repository contains only its own build files, scripts and documentation. The
components below are fetched by `git clone --recurse-submodules` or by `setup.sh`
and keep their own licenses.

| Component | Where | License |
|---|---|---|
| [fdsrecomp](https://github.com/mstan/fdsrecomp) (Matthew Stanley) | `fdsrecomp/` submodule | PolyForm Noncommercial 1.0.0, plus the additional permissions in its `PERMISSIONS.md` |
| [nesrecomp](https://github.com/mstan/nesrecomp) (Matthew Stanley) and its pinned shared cores | `fdsrecomp/external/nesrecomp` | PolyForm Noncommercial 1.0.0, plus `PERMISSIONS.md`; third-party parts keep their own notices |
| [recomp-ui](https://github.com/RetroPortingToolKit/recomp-ui) | `recomp-ui/` submodule | MIT |
| [Time Twist English Translation v1.1](https://github.com/matt-dawidowicz/time-twist-fds-english-translation) (Matt Dawidowicz) | downloaded by `setup.sh` into the build directory | MIT |

Because the engine is licensed for noncommercial use, a program built from this
repository must not be sold or used commercially; see the engine's `LICENSE` and
`PERMISSIONS.md` for what its additional permissions allow.

*Time Twist: Rekishi no Katasumi de...* and the Famicom Disk System are trademarks
of Nintendo. The game, its disks and the FDS BIOS are not included; you supply
your own.
