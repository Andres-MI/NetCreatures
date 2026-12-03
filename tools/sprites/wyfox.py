"""Wyfox: Physical-type fox with Wi-Fi antenna ears and a cable tail (3/4 view)."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from shapes import mat, render, dots, box

ORANGE = mat((246, 140, 52), (255, 190, 104), (196, 88, 34), (98, 38, 22))
CREAM = mat((255, 242, 218), (255, 255, 246), (222, 190, 154), (130, 86, 60))
METAL = mat((180, 190, 210), (226, 232, 244), (118, 128, 154), (40, 44, 64))
CABLE = mat((70, 120, 210), (120, 170, 240), (44, 76, 150), (20, 30, 70))
DARK = (28, 28, 44)
CYAN = (90, 220, 255)
WHITE = (255, 255, 255)

PARTS = [
    (CABLE, 'poly', [40, 50, 52, 44, 58, 34, 58, 22, 54, 14, 50, 16, 53, 24, 52, 34, 46, 42, 38, 46]),  # tail cable
    (METAL, 'rect', [49, 8, 57, 16]),                                     # RJ45 plug tip
    (ORANGE, 'ellipse', [34, 40, 52, 60]),                                # back leg
    (ORANGE, 'ellipse', [16, 26, 48, 58]),                                # body
    (CREAM, 'ellipse', [16, 32, 32, 56]),                                 # chest
    (ORANGE, 'ellipse', [18, 42, 26, 59]),                                   # front leg near
    (ORANGE, 'ellipse', [27, 44, 35, 59]),                                   # front leg far
    (METAL, 'ellipse', [16, 54, 27, 61]),                                    # paw near
    (METAL, 'ellipse', [26, 54, 37, 61]),                                    # paw far
    (METAL, 'poly', [24, 12, 31, 1, 34, 15]),                             # far ear (antenna)
    (ORANGE, 'ellipse', [6, 8, 36, 36]),                                  # head
    (CREAM, 'ellipse', [5, 20, 24, 36]),                                  # cheek
    (CREAM, 'ellipse', [1, 21, 16, 32]),                                  # snout
    (METAL, 'poly', [9, 13, 12, 0, 21, 10]),                              # near ear (antenna)
]
DETAILS = (
    box(12, 16, 17, 23, DARK) + box(13, 17, 16, 22, CYAN) + dots([(13, 17), (14, 17)], WHITE)
    + box(25, 17, 27, 22, DARK) + box(26, 18, 26, 21, CYAN)              # far eye
    + box(1, 23, 3, 25, DARK)                                             # nose
    + dots([(6, 31), (7, 31), (8, 32), (9, 32), (10, 32), (11, 31)], (130, 86, 60))  # mouth
    + dots([(12, 0), (31, 1)], CYAN) + dots([(11, 1), (30, 2)], (180, 245, 255))     # antenna glow
    + box(21, 40, 26, 44, DARK) + box(22, 41, 25, 43, (40, 46, 60)) + dots([(23, 42)], (110, 255, 120))  # chest port
    + box(51, 10, 55, 11, (230, 200, 90))                                 # plug contacts
)

if __name__ == '__main__':
    img = render(PARTS, 64, DETAILS)
    img.save(sys.argv[1])
