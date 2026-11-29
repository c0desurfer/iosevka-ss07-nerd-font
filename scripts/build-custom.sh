#!/usr/bin/env bash
# Build the SS07 families upstream does not release (see private-build-plans.toml)
# from Iosevka source, inside a node container. Output: build/src/<Plan>/*.ttf
# (unhinted TTF: macOS ignores TrueType hinting anyway).
# Usage: scripts/build-custom.sh [iosevka-version]
set -euo pipefail

IOSEVKA_VERSION="${1:-34.9.2}"
NODE_IMAGE="docker.io/library/node:22-bookworm"
PLANS=(IosevkaSS07Slab IosevkaTermSS07Slab IosevkaSS07Aile IosevkaSS07Etoile)

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/build/src"
WORK="$ROOT/build/iosevka-src"
mkdir -p "$SRC"

if [[ ! -d "$WORK/.git" ]]; then
  git clone -q --depth 1 --branch "v$IOSEVKA_VERSION" https://github.com/be5invis/Iosevka.git "$WORK"
fi
cp "$ROOT/private-build-plans.toml" "$WORK/private-build-plans.toml"

targets=()
for p in "${PLANS[@]}"; do targets+=("ttf-unhinted::$p"); done

podman run --rm -v "$WORK:/iosevka" -w /iosevka "$NODE_IMAGE" \
  bash -c "npm ci --no-audit --no-fund --loglevel=error && npm run build -- ${targets[*]}"

for p in "${PLANS[@]}"; do
  rm -rf "${SRC:?}/$p"; mkdir -p "$SRC/$p"
  cp "$WORK/dist/$p/TTF-Unhinted/"*.ttf "$SRC/$p/"
  echo "$p: $(find "$SRC/$p" -name '*.ttf' | wc -l | tr -d ' ') fonts"
done
