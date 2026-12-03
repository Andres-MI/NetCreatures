"""Portoise: Link-type tortoise whose shell is a network switch (3/4 view)."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shapes import mat, render, dots, box

SKIN = mat((96, 180, 140), (150, 220, 180), (56, 128, 98), (24, 60, 50))
SHELL = mat((70, 84, 120), (118, 134, 176), (44, 54, 82), (18, 22, 40))
RIM = mat((190, 198, 214), (232, 236, 246), (128, 136, 160), (40, 44, 64))
BELLY = mat((236, 226, 180), (252, 246, 214), (196, 182, 130), (100, 84, 50))
DARK = (24, 26, 40)
AMBER = (255, 190, 60)
GREEN = (110, 255, 120)
WHITE = (255, 255, 255)

PARTS = [
    (SKIN, 'ellipse', [44, 44, 56, 60]),            # back leg far
    (SKIN, 'poly', [54, 40, 63, 44, 56, 47]),        # tail
    (BELLY, 'ellipse', [10, 38, 58, 54]),            # plastron
    (RIM, 'ellipse', [12, 28, 60, 50]),              # shell rim
    (SHELL, 'ellipse', [14, 14, 58, 44]),            # shell dome (switch)
    (SKIN, 'ellipse', [34, 46, 46, 61]),             # back leg near
    (SKIN, 'ellipse', [16, 46, 28, 61]),             # front leg near
    (SKIN, 'ellipse', [8, 34, 20, 44]),              # neck
    (SKIN, 'ellipse', [0, 20, 22, 40]),              # head
]
ports = []
for i, x in enumerate(range(22, 52, 6)):             # row of RJ45 ports
    ports += box(x, 29, x + 3, 32, DARK) + box(x + 1, 30, x + 2, 31, (60, 66, 90))
    ports += dots([(x, 27)], GREEN if i % 2 == 0 else AMBER)
DETAILS = (
    ports
    + box(24, 19, 46, 21, (40, 48, 74)) + box(26, 20, 34, 20, (150, 200, 255))   # vent / label strip
    + box(6, 25, 11, 31, DARK) + box(7, 26, 10, 30, (90, 220, 255)) + dots([(7, 26), (8, 26)], WHITE)  # eye
    + box(15, 26, 17, 30, DARK) + box(16, 27, 16, 29, (90, 220, 255))           # far eye
    + dots([(1, 32), (2, 33), (3, 34), (4, 34), (5, 34), (6, 33)], (24, 60, 50)) # mouth
    + dots([(17, 59), (20, 60), (23, 60), (35, 59), (38, 60), (41, 60)], (220, 230, 240))  # claws (blunt)
)

if __name__ == '__main__':
    render(PARTS, 64, DETAILS).save(sys.argv[1])
