#!/usr/bin/env bash
# Pass the Aurora and SDL source trees as arguments. No graphics device or game needed.
set -eu
cd "$(dirname "$0")/.."
python3 tests/test_startup_disc.py -v
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
g++ -std=c++20 -O2 -ffunction-sections -fdata-sections -Wl,--gc-sections \
  -DAURORA -DAURORA_ENABLE_GX -DREVOLUTION=1 -DTARGET_PC=1 -DWEBGPU_DAWN \
  -I"$1/include" -I"$2/include" -Inative/src tests/startup_frames.cpp -o "$out/frames"
"$out/frames" 1 0
"$out/frames" 4 0
"$out/frames" 0 3
timeout 45 "$out/frames" 0 0
