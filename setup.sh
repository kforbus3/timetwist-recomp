#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# setup.sh - build the English Time Twist FDS recompilation from your own disks.
#
#   ./setup.sh --zenpen Zenpen.fds --kouhen Kouhen.fds --bios disksys.rom
#   ./setup.sh --disk TimeTwist.fds --bios disksys.rom      (both parts in one image)
#
# Give the original Japanese disks (README.md, "What you need"). The script
# downloads the Time Twist English Translation v1.1 patcher at a pinned commit,
# applies the translation, checks the result and builds the game.
#
# Options: --build-dir DIR (default build)  --jobs N (default: CPU count)
#          --headless (no window/audio; for scripted test runs)
#          -- ARGS (extra arguments for cmake's configure step)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"

# The translation: github.com/matt-dawidowicz/time-twist-fds-english-translation
# (MIT). v1.1.0 plus the later fix that pins the No-Intro Kouhen output hashes.
PATCH_REPO="https://github.com/matt-dawidowicz/time-twist-fds-english-translation.git"
PATCH_COMMIT="2e517d6ca786aefece8526b46c524abcbc296b48"

usage() { sed -n '3,14p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }
die() { echo "setup.sh: $*" >&2; exit 1; }

DISK=""; ZENPEN=""; KOUHEN=""; BIOS=""; BUILD="$HERE/build"; JOBS=""; HEADLESS=OFF
EXTRA=()
while [ $# -gt 0 ]; do
  case "$1" in
    --disk) DISK="$2"; shift 2;;
    --zenpen) ZENPEN="$2"; shift 2;;
    --kouhen) KOUHEN="$2"; shift 2;;
    --bios) BIOS="$2"; shift 2;;
    --build-dir) BUILD="$2"; shift 2;;
    --jobs) JOBS="$2"; shift 2;;
    --headless) HEADLESS=ON; shift;;
    -h|--help) usage 0;;
    --) shift; EXTRA=("$@"); break;;
    *) echo "setup.sh: unknown option $1" >&2; usage 2;;
  esac
done
[ -n "$BIOS" ] || { echo "setup.sh: --bios is required" >&2; usage 2; }
if [ -n "$DISK" ]; then
  [ -z "$ZENPEN$KOUHEN" ] || die "give either --disk or --zenpen + --kouhen, not both"
else
  [ -n "$ZENPEN" ] && [ -n "$KOUHEN" ] || { echo "setup.sh: give --zenpen and --kouhen, or --disk" >&2; usage 2; }
fi
[ -n "$JOBS" ] || JOBS="$(nproc 2>/dev/null || echo 4)"
case "$BUILD" in /*) ;; *) BUILD="$PWD/$BUILD";; esac

# ---- tools ----
need() { command -v "$1" >/dev/null 2>&1 || die "missing tool: $1 ($2)"; }
need git "git"
need cmake "cmake 3.20 or newer"
need python3 "Python 3.11 or newer"
python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))' || die "Python 3.11 or newer is required"
cmake_ver="$(cmake --version | sed -n '1s/[^0-9]*\([0-9][0-9.]*\).*/\1/p')"
python3 -c "import sys; v=tuple(int(x) for x in '$cmake_ver'.split('.')[:2]); sys.exit(v < (3, 20))" \
  || die "cmake 3.20 or newer is required (found $cmake_ver)"
command -v cc >/dev/null 2>&1 || command -v gcc >/dev/null 2>&1 || command -v clang >/dev/null 2>&1 \
  || die "missing a C compiler (gcc or clang)"
command -v c++ >/dev/null 2>&1 || command -v g++ >/dev/null 2>&1 || command -v clang++ >/dev/null 2>&1 \
  || die "missing a C++ compiler (g++ or clang++)"
GEN=()
command -v ninja >/dev/null 2>&1 && GEN=(-G Ninja)
if [ "$HEADLESS" = OFF ]; then
  if ! pkg-config --exists sdl2 2>/dev/null && ! ls /usr/lib*/cmake/SDL2 /usr/lib/*/cmake/SDL2 >/dev/null 2>&1; then
    die "SDL2 development files not found (Debian/Ubuntu: libsdl2-dev; Fedora: SDL2-devel; Arch: sdl2)"
  fi
fi

WORK="$BUILD/english-patch"
mkdir -p "$WORK/in" "$WORK/out" "$HERE/bios"

# ---- 1. check the Japanese disks and the BIOS ----
python3 -I - "$WORK/in" "$HERE/bios/disksys.rom" "$BIOS" "$DISK" "$ZENPEN" "$KOUHEN" <<'PY'
import hashlib, os, sys, zlib
out, bios_out, bios, disk, zenpen, kouhen = sys.argv[1:7]
PART = 131000                       # one disk = two sides of 65,500 bytes
ZENPEN = {"b9424dd29ee195a9fa9ac4f844f058c380e30f7aca741218789fa8611f741916": "Zenpen"}
KOUHEN = {"f62a7424fe489cbe479c3ebaabe4ce62d85127601ffd3d08abd4e5a0dc39442a": "Kouhen",
          "c9963de403502f99a136235bd97fc6a882658db9a633fcb176e4be67fd21415e": "Kouhen (No-Intro)"}
# v1.1 outputs: a disk that is already translated is not an accepted input.
ENGLISH = {"0784fe632db3db424e963cca840982942f689a4385efe9bde3e7940f325599f7",
           "8327f1130563c3c6e87cbe67da227429baac59e596b49d67be1018fd3a2e398f",
           "795d8a3cb8e778e4aa84cac9f57be418c490edf92e2333a8059e134317ebdd3b",
           "4bbccb13033b39570b3fe3eb64fbeba4a9bd4c5c73248852f22665e4a3a9e17a",
           "302d432105068ac6338dbe84c75301489b955e63a90b89ecc3050f1dd12e9cc3"}

def fail(msg):
    print(f"setup.sh: {msg}", file=sys.stderr)
    sys.exit(1)

def read(path):
    try:
        data = open(path, "rb").read()
    except OSError as e:
        fail(f"cannot read {path}: {e.strerror}")
    if data[:4] == b"FDS\x1a":                 # fwNES header
        data = data[16:]
    if hashlib.sha256(data).hexdigest() in ENGLISH:
        fail(f"{path} is already translated. Give the original Japanese disks; "
             "setup.sh applies the English patch itself.")
    return data

def check(path, data, table, what):
    digest = hashlib.sha256(data).hexdigest()
    if len(data) != PART or digest not in table:
        fail(f"{path}: not the Japanese {what} disk this build needs "
             f"({len(data):,} bytes, SHA-256 {digest}). README.md lists the accepted dumps.")
    return table[digest]

if disk:
    data = read(disk)
    if len(data) != 2 * PART:
        fail(f"{disk}: a combined image has four sides ({2 * PART:,} bytes without a header), "
             f"this has {len(data):,}")
    z, k = data[:PART], data[PART:]
    zpath = kpath = disk
else:
    z, k, zpath, kpath = read(zenpen), read(kouhen), zenpen, kouhen
    if z[16:20] == b"TT2 " and k[16:20] == b"TT1 ":     # given the other way round
        z, k, zpath, kpath = k, z, kpath, zpath
zname = check(zpath, z, ZENPEN, "Zenpen (Part 1)")
kname = check(kpath, k, KOUHEN, "Kouhen (Part 2)")

b = open(bios, "rb").read() if os.path.isfile(bios) else fail(f"cannot read the BIOS {bios}")
if len(b) != 8192 or zlib.crc32(b) != 0x5E607DCF:
    fail(f"{bios} is not the FDS BIOS this build needs (8192 bytes, CRC32 5E607DCF; "
         f"got {len(b):,} bytes, CRC32 {zlib.crc32(b):08X})")

def put(path, data):
    tmp = path + ".tmp"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)

put(os.path.join(out, "Zenpen.fds"), z)
put(os.path.join(out, "Kouhen.fds"), k)
put(bios_out, b)
print(f"disks: Japanese {zname} + {kname}")
print("bios:  disksys.rom, CRC32 5E607DCF")
PY

# ---- 2. the English patch (pinned commit; only release_patcher/ is fetched) ----
PATCHER="$WORK/patcher"
if [ "$(git -C "$PATCHER" rev-parse HEAD 2>/dev/null || true)" != "$PATCH_COMMIT" ]; then
  echo "Downloading the English patch ($PATCH_COMMIT)..."
  rm -rf "$PATCHER"
  git init -q "$PATCHER"
  git -C "$PATCHER" remote add origin "$PATCH_REPO"
  git -C "$PATCHER" sparse-checkout set release_patcher
  git -C "$PATCHER" fetch -q --depth 1 --filter=blob:none origin "$PATCH_COMMIT"
  git -C "$PATCHER" checkout -q FETCH_HEAD
fi
[ "$(git -C "$PATCHER" rev-parse HEAD)" = "$PATCH_COMMIT" ] || die "the patch checkout is not at $PATCH_COMMIT"
rm -f "$WORK"/out/*.fds
python3 -I "$PATCHER/release_patcher/TimeTwistPatcher.py" "$WORK/in/Zenpen.fds" "$WORK/in/Kouhen.fds" \
  -o "$WORK/out" --four-side-only --force

# ---- 3. check the English image and put it where the build reads it ----
python3 -I - "$WORK/out" "$HERE/TimeTwist.fds" <<'PY'
import glob, hashlib, os, sys
out, dest = sys.argv[1:3]
ACCEPTED = {"4bbccb13033b39570b3fe3eb64fbeba4a9bd4c5c73248852f22665e4a3a9e17a": "release Kouhen",
            "302d432105068ac6338dbe84c75301489b955e63a90b89ecc3050f1dd12e9cc3": "No-Intro Kouhen"}
made = glob.glob(os.path.join(out, "*.fds"))
if len(made) != 1:
    sys.exit(f"setup.sh: expected one patched image in {out}, found {len(made)}")
data = open(made[0], "rb").read()
digest = hashlib.sha256(data).hexdigest()
if digest not in ACCEPTED:
    sys.exit(f"setup.sh: the patched image has an unexpected SHA-256 {digest}")
tmp = dest + ".tmp"
open(tmp, "wb").write(data)
os.replace(tmp, dest)
print(f"English v1.1 image ({ACCEPTED[digest]}), SHA-256 {digest}")
PY
rm -f "$WORK"/in/*.fds "$WORK"/out/*.fds

# ---- 4. engine and build ----
cd "$HERE"
if [ -d .git ] || [ -f .git ]; then
  git submodule update --init --recursive
fi
[ -f fdsrecomp/cmake/project.cmake ] || die "fdsrecomp/ is empty: clone with --recurse-submodules"
[ -f recomp-ui/CMakeLists.txt ] || die "recomp-ui/ is empty: clone with --recurse-submodules"

cmake -S "$HERE" -B "$BUILD" "${GEN[@]}" -DCMAKE_BUILD_TYPE=Release \
  -DNESRECOMP_BUILD_PROFILE=release -DNESRECOMP_HEADLESS="$HEADLESS" "${EXTRA[@]}"
cmake --build "$BUILD" --target TimeTwistFDSRecomp --parallel "$JOBS"

EXE="$(find "$BUILD" -maxdepth 2 -type f -name TimeTwistFDSRecomp | head -1)"
[ -n "$EXE" ] || die "build finished but TimeTwistFDSRecomp was not found under $BUILD"
echo
echo "Built: $EXE"
echo "Play:  ./run.sh"
