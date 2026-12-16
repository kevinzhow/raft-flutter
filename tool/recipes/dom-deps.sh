#!/usr/bin/env bash
# Install a copy of the selected npm artifact and its runtime dependencies.
# Never install in, or link node_modules into, the upstream source checkout.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
target="${RAFT_DOM_DEPS:-$here/../../build/recipes/dom}"
mkdir -p "$target"
npm install --prefix "$target" --ignore-scripts --install-links --no-audit --no-fund react@19.3.1 react-dom@19.3.1 "$RAFT_UI_SOURCE"
