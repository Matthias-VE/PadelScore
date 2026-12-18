#!/bin/bash
# Build the release .prg for the watch: bin/PadelScore.prg
set -euo pipefail
source "$(dirname "$0")/env.sh"
"$SDK_BIN/monkeyc" -f "$ROOT/monkey.jungle" -d "$DEVICE" -y "$KEY" -o "$ROOT/bin/PadelScore.prg" -r -w "$@"
echo "Built $ROOT/bin/PadelScore.prg"
