#!/bin/bash
# Build a debug .prg and run it in the simulator.
set -euo pipefail
source "$(dirname "$0")/env.sh"
"$SDK_BIN/monkeyc" -f "$ROOT/monkey.jungle" -d "$DEVICE" -y "$KEY" -o "$ROOT/bin/PadelScoreDebug.prg" -w
pgrep -f "ConnectIQ.app" >/dev/null || { open "$SDK_BIN/ConnectIQ.app"; sleep 6; }
"$SDK_BIN/monkeydo" "$ROOT/bin/PadelScoreDebug.prg" "$DEVICE"
