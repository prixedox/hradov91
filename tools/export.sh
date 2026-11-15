#!/usr/bin/env bash
# Builds release binaries into export/ (git-ignored): Linux, and Windows when its template is installed.
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --import >/dev/null 2>&1
mkdir -p export/linux export/windows
godot --headless --export-release "Linux" export/linux/hradov91.x86_64
godot --headless --export-release "Windows" export/windows/hradov91.exe
ls -la export/linux export/windows
