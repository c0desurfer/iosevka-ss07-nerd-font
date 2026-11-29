"""Validate every patched font under a directory.

Usage: python -I validate.py build/out

Per font: full table decompile (catches broken output, see the fontforge
20251009 warning in the patcher), then the Powerline separators E0B0-E0B6 must
span at least descent..ascent (gapless vertically) and the flat side must reach
the cell edge it shares with the neighbouring segment.
In Mono (NFM) fonts every Nerd glyph checked must advance exactly one cell.
Exit 1 on any failure.
"""
import pathlib
import sys

from fontTools.pens.boundsPen import BoundsPen
from fontTools.ttLib import TTFont

SEPS = [0xE0B0, 0xE0B2, 0xE0B4, 0xE0B6]
ICONS = [0xF179, 0xF07B, 0xF017, 0xE0A0]

bad = 0
count = 0
for path in sorted(pathlib.Path(sys.argv[1]).rglob("*.ttf")):
    count += 1
    errs = []
    try:
        f = TTFont(path)
        f.ensureDecompiled()
        for tag in f.keys():
            f[tag]
        cmap, gs, hmtx = f.getBestCmap(), f.getGlyphSet(), f["hmtx"]
        asc, desc = f["hhea"].ascent, f["hhea"].descent
        cell = hmtx[cmap[ord("M")]][0]
        mono = "NerdFontMono" in path.name
        for cp in SEPS:
            g = cmap.get(cp)
            if g is None:
                errs.append(f"U+{cp:04X} missing"); continue
            bp = BoundsPen(gs); gs[g].draw(bp)
            x0, y0, x1, y1 = bp.bounds
            adv = hmtx[g][0]
            if y0 > desc or y1 < asc:
                errs.append(f"U+{cp:04X} y={y0:.0f}..{y1:.0f} does not span {desc}..{asc}")
            # The flat side touches the neighbouring segment and must reach (overlap)
            # the cell edge; the tip side is a point and needs not.
            flat_left = cp in (0xE0B0, 0xE0B4)
            if (flat_left and x0 > 0) or (not flat_left and x1 < adv):
                errs.append(f"U+{cp:04X} x={x0:.0f}..{x1:.0f} flat side does not reach cell edge (adv {adv})")
            if mono and adv != cell:
                errs.append(f"U+{cp:04X} advance {adv} != cell {cell}")
        if mono:
            for cp in ICONS:
                g = cmap.get(cp)
                if g is None:
                    errs.append(f"U+{cp:04X} missing")
                elif hmtx[g][0] != cell:
                    errs.append(f"U+{cp:04X} advance {hmtx[g][0]} != cell {cell}")
    except Exception as e:  # noqa: BLE001
        errs.append(f"load error: {e!r}")
    if errs:
        bad += 1
        print(f"FAIL {path}: " + "; ".join(errs))

print(f"{count} fonts checked, {bad} failed")
sys.exit(1 if bad else 0)
