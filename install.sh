#!/usr/bin/env bash
set -e

# Install git-lfs and initialize it for this repository

if command -v git-lfs &>/dev/null; then
    echo "git-lfs already installed: $(git-lfs --version)"
else
    echo "Installing git-lfs..."
    sudo apt-get update -y
    sudo apt-get install -y git-lfs
    echo "git-lfs installed: $(git-lfs --version)"
fi

git lfs install
echo "Git LFS initialized for this repository."
