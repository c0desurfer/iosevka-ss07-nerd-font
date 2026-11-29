"""Render a specimen PNG: sample text plus a mock Powerline prompt per font.

Usage: python -I specimen.py OUT.png LABEL=FONT.ttf [LABEL=FONT.ttf ...]
"""
import sys

from PIL import Image, ImageDraw, ImageFont

SAMPLE = "a g i l r y 0 * {}[] => != -> float il1[]={1-2/3.4,5+6=7/8%90};"
BG, FG = (29, 31, 33), (197, 200, 198)
SEGS = [((255, 255, 255), (0, 0, 0), "  "), ((61, 106, 160), (255, 255, 255), "  ~/Showcase ")]
SIZE, PAD, ROW = 30, 24, 120

fonts = [a.split("=", 1) for a in sys.argv[2:]]
img = Image.new("RGB", (1500, PAD * 2 + ROW * len(fonts)), BG)
d = ImageDraw.Draw(img)
label_font = ImageFont.truetype(fonts[0][1], 18)

for i, (label, path) in enumerate(fonts):
    y = PAD + i * ROW
    f = ImageFont.truetype(path, SIZE)
    d.text((PAD, y), label, font=label_font, fill=(130, 130, 130))
    d.text((PAD, y + 26), SAMPLE, font=f, fill=FG)
    # Powerline prompt: segment bg boxes + E0B0 separators, measured by advance width.
    x, top = PAD, y + 70
    asc, desc = f.getmetrics()
    for j, (bg, fg, text) in enumerate(SEGS):
        w = f.getlength(text)
        d.rectangle([x, top, x + w, top + asc + desc - 1], fill=bg)
        d.text((x, top), text, font=f, fill=fg)
        x += w
        nxt = SEGS[j + 1][0] if j + 1 < len(SEGS) else BG
        sep_w = f.getlength("")
        d.rectangle([x, top, x + sep_w, top + asc + desc - 1], fill=nxt)
        d.text((x, top), "", font=f, fill=bg)
        x += sep_w

img.save(sys.argv[1])
