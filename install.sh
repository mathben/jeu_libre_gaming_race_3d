#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

GODOT_VERSION="4.4-stable"
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
GODOT_BIN="$SCRIPT_DIR/bin/godot"

# --- Python venv + scons ---
if [ ! -d "venv" ]; then
    echo "Creating Python venv..."
    python3 -m venv venv
fi

source venv/bin/activate

if ! command -v scons &>/dev/null; then
    echo "Installing scons..."
    pip install scons
else
    echo "scons already installed."
fi

# --- Godot ---
mkdir -p bin

if [ ! -f "$GODOT_BIN" ]; then
    echo "Downloading Godot ${GODOT_VERSION}..."
    TMP_ZIP=$(mktemp /tmp/godot-XXXXXX.zip)
    curl -L -o "$TMP_ZIP" "$GODOT_URL"
    unzip -o "$TMP_ZIP" -d bin/
    mv "bin/Godot_v${GODOT_VERSION}_linux.x86_64" "$GODOT_BIN"
    chmod +x "$GODOT_BIN"
    rm "$TMP_ZIP"
else
    echo "Godot already installed at $GODOT_BIN"
fi

echo ""
echo "Done. To use:"
echo "  source venv/bin/activate"
echo "  ./build.sh"
echo "  ./bin/godot --editor --path ."
