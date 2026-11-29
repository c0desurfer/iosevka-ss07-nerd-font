#!/usr/bin/env bash
# Build every Iosevka SS07 family, patched with Nerd Fonts symbols.
#
# Sources
#   released by upstream (PkgTTF zips): IosevkaSS07, IosevkaTermSS07, IosevkaFixedSS07
#   built from source (private-build-plans.toml, scripts/build-custom.sh):
#     IosevkaSS07Slab, IosevkaTermSS07Slab, IosevkaSS07Aile, IosevkaSS07Etoile
#
# Patching mirrors the official Nerd Fonts pipeline for Iosevka/IosevkaTerm
# (src/unpatched-fonts/IosevkaTerm/{update.sh,config.cfg} and
# bin/scripts/gotta-patch-em-all-font-patcher!.sh), so Powerline separators get
# exactly the geometry of the official IosevkaTerm Nerd Font:
#   NF   font-patcher -c --makegroups 4             "Nerd Font"
#   NFM  font-patcher -c --makegroups 4 -s          "Nerd Font Mono"  (terminals)
#   NFP  font-patcher -c --makegroups 4 --variable  "Nerd Font Propo"
# Extended widths are dropped, as upstream Nerd Fonts does.
# Quasi-proportional families (Aile, Etoile) only get NF.
#
# Everything runs in containers (podman): nerdfonts/patcher and node.
# Usage: scripts/build.sh [iosevka-version]     env: PN (patch jobs, default 4), FORCE=1
set -euo pipefail

IOSEVKA_VERSION="${1:-34.9.2}"
PATCHER_IMAGE="docker.io/nerdfonts/patcher:4.27.3"   # Nerd Fonts patcher v3.5.1
PN="${PN:-4}"

RELEASED=(IosevkaSS07 IosevkaTermSS07 IosevkaFixedSS07)
CUSTOM=(IosevkaSS07Slab IosevkaTermSS07Slab IosevkaSS07Aile IosevkaSS07Etoile)
variants_for() {   # bash 3.2 (macOS) has no associative arrays
  case "$1" in
    IosevkaSS07Aile|IosevkaSS07Etoile) echo "NF" ;;
    *) echo "NF NFM NFP" ;;
  esac
}

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/build/src"
OUT="$ROOT/build/out"
DIST="$ROOT/dist"
mkdir -p "$SRC" "$OUT" "$DIST"

# 1. Released families: fetch + unpack (untrusted input: own dir, never executed).
for fam in "${RELEASED[@]}"; do
  zip="$SRC/PkgTTF-$fam-$IOSEVKA_VERSION.zip"
  [[ -f "$zip" ]] || curl -fsSL --proto '=https' -o "$zip" \
    "https://github.com/be5invis/Iosevka/releases/download/v$IOSEVKA_VERSION/PkgTTF-$fam-$IOSEVKA_VERSION.zip"
  if [[ ! -d "$SRC/$fam" || -n "${FORCE:-}" ]]; then
    rm -rf "${SRC:?}/$fam"; mkdir -p "$SRC/$fam"
    unzip -q -o "$zip" -d "$SRC/$fam"
    find "$SRC/$fam" -name '*Extended*' -delete
  fi
done
[[ -f "$SRC/LICENSE.md" ]] || curl -fsSL --proto '=https' -o "$SRC/LICENSE.md" \
  "https://raw.githubusercontent.com/be5invis/Iosevka/v$IOSEVKA_VERSION/LICENSE.md"

# 2. Custom families from source.
for fam in "${CUSTOM[@]}"; do
  if [[ ! -d "$SRC/$fam" || -n "${FORCE:-}" ]]; then
    "$ROOT/scripts/build-custom.sh" "$IOSEVKA_VERSION"
    break
  fi
done

# 3. Patch, one container per family+variant (fontforge runs $PN-way inside).
podman pull -q "$PATCHER_IMAGE" >/dev/null
for fam in "${RELEASED[@]}" "${CUSTOM[@]}"; do
  want="$(find "$SRC/$fam" -name '*.ttf' | wc -l | tr -d ' ')"
  for v in $(variants_for "$fam"); do
    flags=()
    case "$v" in NFM) flags=(-s) ;; NFP) flags=(--variable) ;; esac
    dest="$OUT/$fam-$v"
    have=0
    [[ -d "$dest" ]] && have="$(find "$dest" -name '*.ttf' | wc -l | tr -d ' ')"
    if [[ "$have" == "$want" && -z "${FORCE:-}" ]]; then
      echo "skip $fam-$v ($have fonts already patched)"; continue
    fi
    rm -rf "$dest"; mkdir -p "$dest"
    podman run --rm --network=none -e PN="$PN" \
      -v "$SRC/$fam:/in:ro" -v "$dest:/out" \
      "$PATCHER_IMAGE" -c -q --makegroups 4 --no-progressbars ${flags[@]+"${flags[@]}"} \
      >"$dest.log" 2>&1
    have="$(find "$dest" -name '*.ttf' | wc -l | tr -d ' ')"
    echo "done $fam-$v ($have/$want fonts)"
    [[ "$have" == "$want" ]] || { echo "patch incomplete, see $dest.log" >&2; exit 1; }
  done
done

# 4. Package: one zip per family+variant, checksums.
rm -f "$DIST"/*.zip "$DIST/SHA256SUMS"
for d in "$OUT"/*/; do
  name="$(basename "$d")"
  cp "$SRC/LICENSE.md" "$d/LICENSE.md"
  (cd "$d" && zip -q -X -r "$DIST/$name-$IOSEVKA_VERSION.zip" . -x 'font-patcher-log.txt')
done
(cd "$DIST" && shasum -a 256 ./*.zip > SHA256SUMS)
ls -lh "$DIST"
