"""Placeholder art (own work, no external assets).

Generates into assets/art/placeholder/:
  creatures/<id>_front.png (64x64), <id>_icon.png (24x24)
  characters/<name>.png    (96x192: 3 walk frames x 4 rows down/left/right/up, 32x48 each)
  grass_tall.png (48x48), door.png (48x48)
Run: python3 tools/sprites/placeholders.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[2] / "assets/art/placeholder"
TYPE_COLORS = {"physical": (240, 150, 50), "datalink": (40, 170, 160), "network": (60, 110, 220)}
CREATURES = {"cablisk": "physical", "wyfox": "physical", "portoise": "datalink", "routowl": "network"}
OUTLINE = (24, 20, 28, 255)


def font(size: int) -> ImageFont.ImageFont:
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",):
        try:
            return ImageFont.truetype(p, size)
        except OSError:
            pass
    return ImageFont.load_default()


def creature(cid: str, tname: str) -> None:
    col = TYPE_COLORS[tname] + (255,)
    for size, suffix in ((64, "front"), (24, "icon")):
        s = size * 4  # supersample
        im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        m = s // 10
        d.rounded_rectangle((m, m * 1.6, s - m, s - m), radius=s // 3, fill=col,
                            outline=OUTLINE, width=max(4, s // 22))
        d.ellipse((s * .3, s * .3, s * .42, s * .42), fill=(255, 255, 255, 255))
        d.ellipse((s * .58, s * .3, s * .70, s * .42), fill=(255, 255, 255, 255))
        f = font(int(s * .36))
        d.text((s / 2, s * .66), cid[0].upper(), font=f, fill=(255, 255, 255, 255),
               anchor="mm", stroke_width=max(2, s // 40), stroke_fill=OUTLINE)
        im = im.resize((size, size), Image.LANCZOS)
        im.save(OUT / "creatures" / f"{cid}_{suffix}.png")


def character(name: str, body: tuple, hair: tuple) -> None:
    sheet = Image.new("RGBA", (96, 192), (0, 0, 0, 0))
    skin = (248, 190, 148, 255)
    for row in range(4):  # down, left, right, up
        for frame in range(3):
            x0, y0 = frame * 32, row * 48
            d = ImageDraw.Draw(sheet)
            step = (0, -2, 0)[frame] if frame != 2 else 0
            bob = 1 if frame == 1 else 0
            lx = (-2, 0, 2)[frame]
            d.ellipse((x0 + 7, y0 + 42, x0 + 25, y0 + 47), fill=(0, 0, 0, 70))
            # legs
            d.rectangle((x0 + 10 + lx // 2, y0 + 34, x0 + 15 + lx // 2, y0 + 43), fill=(60, 64, 92, 255), outline=OUTLINE)
            d.rectangle((x0 + 17 - lx // 2, y0 + 34, x0 + 22 - lx // 2, y0 + 43), fill=(60, 64, 92, 255), outline=OUTLINE)
            # body
            d.rounded_rectangle((x0 + 7, y0 + 18 - bob, x0 + 25, y0 + 36 - bob), radius=4, fill=body, outline=OUTLINE)
            # head
            d.ellipse((x0 + 8, y0 + 3 - bob, x0 + 24, y0 + 21 - bob), fill=skin, outline=OUTLINE)
            if row == 3:  # up: hair covers the head
                d.pieslice((x0 + 8, y0 + 3 - bob, x0 + 24, y0 + 21 - bob), 0, 360, fill=hair, outline=OUTLINE)
            else:
                d.pieslice((x0 + 8, y0 + 3 - bob, x0 + 24, y0 + 21 - bob), 180, 360, fill=hair, outline=OUTLINE)
            # direction marker: eyes
            ey = y0 + 13 - bob
            if row == 0:
                d.point([(x0 + 12, ey), (x0 + 13, ey), (x0 + 19, ey), (x0 + 20, ey)], fill=OUTLINE)
            elif row == 1:
                d.rectangle((x0 + 10, ey - 1, x0 + 11, ey + 1), fill=OUTLINE)
            elif row == 2:
                d.rectangle((x0 + 21, ey - 1, x0 + 22, ey + 1), fill=OUTLINE)
    sheet.save(OUT / "characters" / f"{name}.png")


def grass_tall() -> None:
    import random
    rnd = random.Random(7)
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for _ in range(26):
        x, y = rnd.randint(2, 45), rnd.randint(14, 46)
        h = rnd.randint(10, 18)
        g = rnd.choice([(52, 140, 60, 255), (72, 170, 70, 255), (36, 110, 52, 255)])
        d.polygon([(x - 3, y), (x, y - h), (x + 3, y)], fill=g)
    im.save(OUT / "grass_tall.png")


def door() -> None:
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((8, 4, 40, 47), fill=(110, 70, 40, 255), outline=OUTLINE, width=2)
    d.rectangle((13, 9, 35, 25), outline=(70, 42, 24, 255), width=2)
    d.rectangle((13, 29, 35, 44), outline=(70, 42, 24, 255), width=2)
    d.ellipse((32, 26, 36, 30), fill=(253, 196, 23, 255))
    im.save(OUT / "door.png")


if __name__ == "__main__":
    for c, t in CREATURES.items():
        creature(c, t)
    character("player", (60, 120, 220, 255), (51, 31, 41, 255))
    character("professor", (240, 240, 245, 255), (196, 196, 206, 255))
    character("npc_a", (200, 70, 70, 255), (120, 70, 30, 255))
    character("npc_b", (80, 170, 90, 255), (30, 30, 40, 255))
    grass_tall()
    door()
    print("placeholders written to", OUT)
