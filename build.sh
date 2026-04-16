#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

if [ -f "venv/bin/activate" ]; then
    source venv/bin/activate
fi

if ! command -v scons &>/dev/null; then
    echo "Error: scons not found. Run ./install.sh first."
    exit 1
fi

cd gdextension
scons platform=linux target=template_debug -j"$(nproc)"
echo "Build complete: gdextension/bin/"
