"""Own roof tiles (the CreativaStudio packs have no house roofs).

Output: assets/art/tiles/roofs.png, one 5x2-tile (240x96) roof per colour,
stacked vertically. Shingle rows, ridge highlight, side shading and a dark eave.
"""
import sys
from PIL import Image, ImageDraw

T = 48
W, H = 5 * T, 2 * T
COLOURS = {  # base, light, dark, line
    'red': ((190, 84, 66), (222, 122, 96), (146, 58, 48), (84, 32, 30)),
    'blue': ((58, 108, 150), (92, 146, 186), (40, 78, 116), (24, 42, 66)),
    'yellow': ((212, 166, 60), (240, 204, 104), (168, 124, 40), (96, 66, 24)),
    'green': ((92, 140, 80), (130, 178, 108), (64, 104, 58), (34, 56, 34)),
}


def roof(base, light, dark, line):
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W - 1, H - 1], fill=base)
    # shingle rows: each row 10px, staggered tabs 16px
    for r, y in enumerate(range(8, H - 10, 10)):
        d.line([(2, y), (W - 3, y)], fill=dark)
        d.line([(2, y + 1), (W - 3, y + 1)], fill=light)
        off = 0 if r % 2 == 0 else 8
        for x in range(off, W, 16):
            d.line([(x, y - 9), (x, y - 1)], fill=dark)
    # ridge (top)
    d.rectangle([0, 0, W - 1, 6], fill=light)
    d.line([(0, 6), (W - 1, 6)], fill=dark)
    d.line([(0, 0), (W - 1, 0)], fill=line)
    # side shading (left light, right dark)
    d.rectangle([0, 0, 3, H - 1], fill=light)
    d.rectangle([W - 5, 0, W - 1, H - 1], fill=dark)
    d.line([(0, 0), (0, H - 1)], fill=line)
    d.line([(W - 1, 0), (W - 1, H - 1)], fill=line)
    # eave: fascia board + outline at the bottom
    d.rectangle([0, H - 9, W - 1, H - 4], fill=dark)
    d.line([(0, H - 9), (W - 1, H - 9)], fill=line)
    d.rectangle([0, H - 3, W - 1, H - 1], fill=line)
    return im


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'assets/art/tiles/roofs.png'
    sheet = Image.new('RGBA', (W, H * len(COLOURS)), (0, 0, 0, 0))
    for i, c in enumerate(COLOURS.values()):
        sheet.alpha_composite(roof(*c), (0, i * H))
    sheet.save(out)
