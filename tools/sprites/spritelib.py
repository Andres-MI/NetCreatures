"""Tiny pixel-art helper: text grids -> RGBA images.

Each sprite is a list of strings; every character maps to a palette color.
'.' is transparent. Use mirror() for symmetric sprites (draw the left half).
"""
from PIL import Image

# Base palette, picked to match the CreativaStudio tiles (dark outline, warm skin).
PALETTE = {
    'k': (24, 20, 28, 255),     # outline
    'S': (248, 190, 148, 255),  # skin
    's': (222, 146, 118, 255),  # skin shade
    'H': (51, 31, 41, 255),     # dark hair
    'G': (196, 196, 206, 255),  # grey hair
    'g': (140, 142, 160, 255),  # grey hair shade
    'R': (222, 64, 60, 255),    # red
    'r': (150, 34, 44, 255),    # red shade
    'W': (252, 252, 252, 255),  # white
    'w': (200, 206, 222, 255),  # white shade
    'B': (103, 125, 192, 255),  # blue
    'L': (103, 161, 216, 255),  # light blue
    'b': (76, 81, 107, 255),    # blue shade
    'D': (60, 64, 92, 255),     # dark blue
    'Y': (253, 196, 23, 255),   # yellow
    'P': (76, 81, 107, 255),    # pants
    'M': (206, 210, 222, 255),  # metal
    'm': (150, 156, 176, 255),  # metal shade
    'E': (31, 48, 51, 255),     # port hole
    'N': (120, 230, 60, 255),   # LED green
    'h': (0, 0, 0, 70),         # ground shadow
    'T': (165, 85, 39, 255),    # brown
}


def mirror(half):
    return [row + row[::-1] for row in half]


def render(grid, palette=PALETTE, width=None, height=None, bottom_pad=0):
    w = width or max(len(r) for r in grid)
    h = height or len(grid)
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    top = h - len(grid) - bottom_pad
    for y, row in enumerate(grid):
        for x, c in enumerate(row):
            if c != '.' and x < w:
                img.putpixel((x, top + y), palette[c])
    return img
