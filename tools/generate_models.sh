#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Check Blender
if ! command -v blender &>/dev/null; then
    echo "Blender not found. Install with:"
    echo "  sudo apt install blender    # Debian/Ubuntu"
    echo "  sudo dnf install blender    # Fedora"
    echo "  flatpak install flathub org.blender.Blender"
    exit 1
fi

echo "Blender found: $(blender --version | head -1)"
echo "Generating car models..."

mkdir -p "$PROJECT_DIR/assets/models"

blender --background --python "$SCRIPT_DIR/blender/generate_cars.py" 2>&1 | grep -E "^(Generating|Exported|Done)"

echo ""
echo "Models generated in assets/models/"
ls -la "$PROJECT_DIR/assets/models/"*.glb 2>/dev/null || echo "No .glb files found (check errors above)"
