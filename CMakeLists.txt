cmake_minimum_required(VERSION 3.20)
project(TimeTwistFDSRecomp C CXX)

# fdsrecomp (which pins nesrecomp) and recomp-ui are git submodules. setup.sh
# initialises them, checks your disk image and BIOS and runs this build. You
# can also configure by hand once TimeTwist.fds and bios/disksys.rom exist:
#
#   cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DNESRECOMP_BUILD_PROFILE=release
#   cmake --build build
#
# Generated code is written only to the build directory. It is derived from
# your disk image and BIOS, so keep it private.
set(FDSRECOMP_ROOT "${CMAKE_SOURCE_DIR}/fdsrecomp" CACHE PATH "fdsrecomp engine checkout")
set(NESRECOMP_ROOT "${FDSRECOMP_ROOT}/external/nesrecomp" CACHE PATH "Pinned NES engine")
set(NESRECOMP_ROM "${CMAKE_SOURCE_DIR}/TimeTwist.fds" CACHE FILEPATH "English v1.1 four-side disk image (not distributed)")
set(NESRECOMP_FDS_BIOS "${CMAKE_SOURCE_DIR}/bios/disksys.rom" CACHE FILEPATH "FDS BIOS (not distributed)")
option(NESRECOMP_HEADLESS "Build without the SDL window and audio" OFF)
set(NESRECOMP_CYCLE_CAPTURES "" CACHE FILEPATH "Extra local RAM capture file (optional; holds game code, never committed)")

include("${FDSRECOMP_ROOT}/cmake/project.cmake")
find_package(Python3 3.11 REQUIRED COMPONENTS Interpreter)

# Engine code reached only through jump tables: tools/ram_sites.txt names the
# instruction starts (disk file, address, length - no game bytes); this turns
# them into a capture file from your image, in the build directory, so they
# compile as guarded RAM views too. A capture file of your own is appended.
set(_tt_views "${CMAKE_CURRENT_BINARY_DIR}/timetwist-ram-views.txt")
set(_tt_view_options "")
if(NESRECOMP_CYCLE_CAPTURES)
    list(APPEND _tt_view_options --extra "${NESRECOMP_CYCLE_CAPTURES}")
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${NESRECOMP_CYCLE_CAPTURES}")
endif()
execute_process(COMMAND "${Python3_EXECUTABLE}" -I "${CMAKE_CURRENT_SOURCE_DIR}/tools/prepare_ram_views.py"
    --rom "${NESRECOMP_ROM}" --sites "${CMAKE_CURRENT_SOURCE_DIR}/tools/ram_sites.txt"
    --out "${_tt_views}" ${_tt_view_options}
    RESULT_VARIABLE _tt_views_result)
if(NOT _tt_views_result EQUAL 0)
    message(FATAL_ERROR "Could not prepare the RAM code views from ${NESRECOMP_ROM}")
endif()
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/tools/prepare_ram_views.py"
    "${CMAKE_CURRENT_SOURCE_DIR}/tools/ram_sites.txt"
    "${NESRECOMP_ROM}")

set(_tt_options CAPTURE_FILE "${_tt_views}")
if(NESRECOMP_HEADLESS)
    list(APPEND _tt_options HEADLESS)
endif()

fdsrecomp_add_game(TimeTwistFDSRecomp
    ROM "${NESRECOMP_ROM}"
    BIOS "${NESRECOMP_FDS_BIOS}"
    GAME_CONFIG "${CMAKE_SOURCE_DIR}/game.toml"
    SEED_FILE "${CMAKE_SOURCE_DIR}/tools/cyc_seeds.txt"
    GAME_ID "time-twist-fds"
    PLAYERS 1
    ${_tt_options})
