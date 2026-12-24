"""Shape-based pixel-art renderer for creature battle sprites.

A sprite is a list of parts (drawn back to front). Each part is a material plus
a shape (ellipse/polygon/rect) in 64x64 coordinates. Shapes are rasterised at
4x and downsampled, then each part gets highlight (top-left), shade
(bottom-right) and a coloured outline, in the style of 32-bit-era handheld
creature RPGs. Small details (eyes, LEDs) are drawn as pixels afterwards.
"""
import numpy as np
from PIL import Image, ImageDraw

S = 4  # supersampling


def mat(base, light, shade, line):
    return {'base': base, 'light': light, 'shade': shade, 'line': line}


def _mask(kind, coords, size):
    im = Image.new('L', (size * S, size * S), 0)
    d = ImageDraw.Draw(im)
    c = [v * S for v in coords]
    if kind == 'ellipse':
        d.ellipse(c, fill=255)
    elif kind == 'rect':
        d.rectangle(c, fill=255)
    elif kind == 'poly':
        d.polygon(list(zip(c[0::2], c[1::2])), fill=255)
    im = im.resize((size, size), Image.BOX)
    return np.array(im) >= 128


def _shift(m, dx, dy):
    out = np.zeros_like(m)
    h, w = m.shape
    ys = slice(max(dy, 0), h + min(dy, 0))
    yd = slice(max(-dy, 0), h + min(-dy, 0))
    xs = slice(max(dx, 0), w + min(dx, 0))
    xd = slice(max(-dx, 0), w + min(-dx, 0))
    out[yd, xd] = m[ys, xs]
    return out


def render(parts, size=64, details=()):
    rgb = np.zeros((size, size, 4), dtype=np.uint8)
    owner = -np.ones((size, size), dtype=int)
    masks = []
    for i, (m, kind, coords) in enumerate(parts):
        mk = _mask(kind, coords, size)
        masks.append(mk)
        owner[mk] = i
    for i, (m, kind, coords) in enumerate(parts):
        vis = owner == i
        mk = masks[i]
        shade = mk & ~_shift(mk, 2, 2)   # near bottom-right edge
        light = mk & ~_shift(mk, -2, -2) & ~shade
        rgb[vis] = (*m['base'], 255)
        rgb[vis & shade] = (*m['shade'], 255)
        rgb[vis & light] = (*m['light'], 255)
        # internal outline where this part sits on top of an earlier part
        below = (owner >= 0) & (owner < i)
        edge = vis & (_shift(below, 1, 0) | _shift(below, -1, 0) | _shift(below, 0, 1) | _shift(below, 0, -1))
        edge &= ~(_shift(vis, 1, 0) & _shift(vis, -1, 0) & _shift(vis, 0, 1) & _shift(vis, 0, -1))
        rgb[edge] = (*m['line'], 255)
    # outer outline: background pixels touching the sprite take the neighbour's line colour
    solid = owner >= 0
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nb = _shift(solid, dx, dy) & ~solid
        ys, xs = np.nonzero(nb)
        for y, x in zip(ys, xs):
            o = owner[y + dy, x + dx]
            rgb[y, x] = (*parts[o][0]['line'], 255)
    img = Image.fromarray(rgb, 'RGBA')
    for (x, y, color) in details:
        img.putpixel((x, y), (*color, 255))
    return img


def dots(points, color):
    return [(x, y, color) for x, y in points]


def box(x0, y0, x1, y1, color):
    return [(x, y, color) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]
