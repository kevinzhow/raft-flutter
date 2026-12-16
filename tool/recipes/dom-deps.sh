#!/usr/bin/env bash
# Cache an isolated install; never mutate the pinned source checkout.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
target="${RAFT_DOM_DEPS:-$here/../../build/recipes/dom}"
# Include source contents so rebuilding the same package version invalidates it.
key="$(find "$RAFT_UI_SOURCE" -type f -not -path '*/node_modules/*' -print0 | sort -z | xargs -0 sha256sum | sha256sum) react=19.3.0 react-dom=19.3.0"
if [[ -f "$target/.recipe-deps-key" && "$(cat "$target/.recipe-deps-key")" == "$key" && -f "$target/node_modules/react/package.json" && -f "$target/node_modules/react-dom/package.json" && -f "$target/node_modules/@botiverse/raft-ui/package.json" ]]; then
  echo "DOM dependencies cached (React 19.3.0)"
  exit 0
fi
mkdir -p "$target"
npm install --prefix "$target" --ignore-scripts --install-links --no-audit --no-fund react@19.3.0 react-dom@19.3.0 "$RAFT_UI_SOURCE"
printf '%s\n' "$key" > "$target/.recipe-deps-key"
