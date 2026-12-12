#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# run.sh - play the build that setup.sh made.
#
#   ./run.sh                 window; settings, disk save and states in the build folder
#   ./run.sh --fullscreen    borderless full screen (saved in config.ini)
#   ./run.sh ARGS...         anything else goes to the program (try --help)
#
# TIMETWIST_BUILD=DIR picks another build folder (default: build/).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
BUILD="${TIMETWIST_BUILD:-$HERE/build}"
[ -d "$BUILD" ] || { echo "run.sh: no build in $BUILD - run ./setup.sh first" >&2; exit 1; }
BUILD="$(cd "$BUILD" && pwd)"
EXE="$(find "$BUILD" -maxdepth 2 -type f -name TimeTwistFDSRecomp 2>/dev/null | head -1)"
[ -n "$EXE" ] || { echo "run.sh: no build in $BUILD - run ./setup.sh first" >&2; exit 1; }
DIR="$(dirname "$EXE")"
CONFIG="$DIR/config.ini"

FULL=""
ARGS=()
for a in "$@"; do
  case "$a" in
    --fullscreen) FULL=1;;
    --windowed) FULL=0;;
    *) ARGS+=("$a");;
  esac
done

# config.ini lives beside the executable. Start straight into the game (the
# disk is given below) and set full screen when asked; keep everything else.
python3 -I - "$CONFIG" "$FULL" <<'PY'
import os, sys
path, full = sys.argv[1], sys.argv[2]
lines = open(path).read().splitlines() if os.path.exists(path) else []
def put(section, key, value):
    out, sec, done, seen = [], None, False, False
    for line in lines:
        t = line.strip()
        if t.startswith("["):
            if sec == section and not done:
                out.append(f"{key}={value}"); done = True
            sec = t.strip("[]"); seen = seen or sec == section
            out.append(line); continue
        if sec == section and t.split("=", 1)[0].strip().lower() == key.lower():
            if not done:
                out.append(f"{key}={value}"); done = True
            continue
        out.append(line)
    if not done:
        if not seen:
            out.append(f"[{section}]")
        out.append(f"{key}={value}")
    lines[:] = out
put("Launcher", "SkipLauncher", "1")
if full:
    put("Display", "Fullscreen", "1" if full == "1" else "0")
open(path, "w").write("\n".join(lines) + "\n")
PY

# The engine records rolling diagnostic replays (up to 256 MiB) beside the
# executable by default; set NESRECOMP_REPLAY_RECORD=1 to keep them for a bug report.
export NESRECOMP_REPLAY_RECORD="${NESRECOMP_REPLAY_RECORD:-0}"
cd "$DIR"
exec "$EXE" "$HERE/TimeTwist.fds" --fds-bios "$HERE/bios/disksys.rom" "${ARGS[@]}"
