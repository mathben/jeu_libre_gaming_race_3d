#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# Build C++ extension first
./build.sh

# Export
EXPORT_DIR="$SCRIPT_DIR/exports/linux"
mkdir -p "$EXPORT_DIR"

echo "Exporting Linux build..."
./bin/godot --headless --path . --export-release "Linux" "$EXPORT_DIR/libre-racing-3d.x86_64" 2>&1 || {
    echo ""
    echo "Export failed. You may need to:"
    echo "1. Open the editor once: ./bin/godot --editor --path ."
    echo "2. Install export templates in Editor > Manage Export Templates"
    echo "3. Create export preset in Project > Export > Add Linux"
    echo ""
    echo "For testing, run directly: ./bin/godot --path ."
    exit 1
}

echo "Export complete: $EXPORT_DIR/libre-racing-3d.x86_64"
