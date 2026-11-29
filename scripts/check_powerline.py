"""Compare Powerline separator geometry of patched fonts against a reference.

Usage: python -I check_powerline.py REFERENCE.ttf CANDIDATE.ttf [...]

For each font prints cell metrics (advance, hhea/typo/win ascent+descent) and the
bounding box of the separators p10k uses (E0B0-E0B3, plus E0B4/E0B6 rounded).
A gapless separator spans the full line (yMin <= -descent, yMax >= ascent) and
fills the cell width (xMin <= 0, xMax >= advance).
"""
import sys

from fontTools.ttLib import TTFont
from fontTools.pens.boundsPen import BoundsPen

GLYPHS = [0xE0B0, 0xE0B1, 0xE0B2, 0xE0B3, 0xE0B4, 0xE0B6, 0xF179, 0xF07B, 0xF017]


def report(path):
    f = TTFont(path)
    gs = f.getGlyphSet()
    cmap = f.getBestCmap()
    hhea, os2, name = f["hhea"], f["OS/2"], f["name"]
    family = name.getDebugName(16) or name.getDebugName(1)
    print(f"\n== {family} / {name.getDebugName(17) or name.getDebugName(2)}  ({path.rsplit('/', 1)[-1]})")
    print(f"   unitsPerEm={f['head'].unitsPerEm} hhea asc/desc/gap={hhea.ascent}/{hhea.descent}/{hhea.lineGap}"
          f" win asc/desc={os2.usWinAscent}/{os2.usWinDescent} typo={os2.sTypoAscender}/{os2.sTypoDescender}/{os2.sTypoLineGap}"
          f" useTypo={bool(os2.fsSelection & (1 << 7))}")
    adv_m = f["hmtx"][cmap[ord("M")]][0]
    print(f"   advance(M)={adv_m}")
    for cp in GLYPHS:
        g = cmap.get(cp)
        if g is None:
            print(f"   U+{cp:04X}: MISSING")
            continue
        bp = BoundsPen(gs)
        gs[g].draw(bp)
        adv = f["hmtx"][g][0]
        b = bp.bounds or (0, 0, 0, 0)
        print(f"   U+{cp:04X} adv={adv:4d} bbox x={b[0]:5.0f}..{b[2]:5.0f} y={b[1]:5.0f}..{b[3]:5.0f}")


for p in sys.argv[1:]:
    report(p)
