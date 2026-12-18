# Shared settings for the build scripts.
SDK_DIR="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" | sed 's:/*$::')"
SDK_BIN="$SDK_DIR/bin"
DEVICE="${DEVICE:-fr165m}"
KEY="${KEY:-$HOME/.garmin/developer_key.der}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/bin"
