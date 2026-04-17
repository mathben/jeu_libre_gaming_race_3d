#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

GODOT_VERSION="4.4-stable"
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
GODOT_BIN="$SCRIPT_DIR/bin/godot"

echo "=== Libre Racing 3D — Installation ==="
echo ""

# --- System dependencies ---
echo "--- System packages ---"
PACKAGES=""
command -v ffmpeg &>/dev/null || PACKAGES="$PACKAGES ffmpeg"
command -v g++ &>/dev/null || PACKAGES="$PACKAGES g++"
command -v curl &>/dev/null || PACKAGES="$PACKAGES curl"
command -v unzip &>/dev/null || PACKAGES="$PACKAGES unzip"
command -v blender &>/dev/null || PACKAGES="$PACKAGES blender"
dpkg -l | grep -q "git-lfs" 2>/dev/null || PACKAGES="$PACKAGES git-lfs"

if [ -n "$PACKAGES" ]; then
    echo "Installing:$PACKAGES"
    sudo apt-get update -qq
    sudo apt-get install -y $PACKAGES
else
    echo "All system packages already installed."
fi

# --- Git LFS ---
git lfs install 2>/dev/null || true

# --- Python venv + pip packages ---
echo ""
echo "--- Python venv ---"
if [ ! -d "venv" ]; then
    echo "Creating Python venv..."
    python3 -m venv venv
fi

source venv/bin/activate

echo "Installing Python dependencies..."
pip install -q -r requirements.txt

# --- Godot ---
echo ""
echo "--- Godot Engine ---"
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

# --- Godot import (generate .godot cache) ---
echo ""
echo "--- Importing Godot project ---"
touch venv/.gdignore  # prevent Godot from scanning venv
timeout 20 "$GODOT_BIN" --headless --path . --import 2>/dev/null || true

# --- Build C++ extension ---
echo ""
echo "--- Building GDExtension ---"
./build.sh

echo ""
echo "=== Installation complete! ==="
echo ""
echo "To play:  ./bin/godot --path ."
echo "To edit:  ./bin/godot --editor --path ."
echo "To build: ./build.sh"
echo "To generate 3D models: ./tools/generate_models.sh"
