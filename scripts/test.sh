#!/bin/bash
# Build with unit tests and run them in the simulator (started if needed).
set -euo pipefail
source "$(dirname "$0")/env.sh"
"$SDK_BIN/monkeyc" -f "$ROOT/monkey.jungle" -d "$DEVICE" -y "$KEY" -o "$ROOT/bin/PadelScoreTest.prg" -t -w
pgrep -f "ConnectIQ.app" >/dev/null || { open "$SDK_BIN/ConnectIQ.app"; sleep 6; }
"$SDK_BIN/monkeydo" "$ROOT/bin/PadelScoreTest.prg" "$DEVICE" -t
