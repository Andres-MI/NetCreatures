"""Style sketch v5: creature-RPG style front battle sprites, robotic/tech flavour.
Wyfox (Physical, Wi-Fi fox) and Portoise (Data link, switch-shell tortoise). Original designs."""
import sys
from PIL import Image
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from spritelib import mirror, render

P = {
    'O': (250, 150, 60, 255), 'Y': (255, 204, 116, 255), 'p': (204, 98, 40, 255), 'Z': (108, 44, 26, 255),
    'W': (255, 246, 224, 255), 'w': (228, 202, 168, 255),
    'M': (214, 220, 232, 255), 'm': (150, 158, 182, 255), 'F': (38, 42, 60, 255),
    'E': (28, 28, 46, 255), 'L': (70, 200, 255, 255), 'c': (120, 230, 255, 255), 'C': (220, 250, 255, 255),
    'H': (186, 198, 218, 255), 'I': (132, 146, 174, 255), 'i': (92, 104, 132, 255),
    'k': (20, 22, 30, 255), 'N': (110, 255, 120, 255),
    'T': (110, 214, 182, 255), 't': (58, 156, 136, 255), 'U': (22, 72, 70, 255), 'A': (255, 190, 60, 255),
    'h': (0, 0, 0, 60),
}


def half(rows, w=32):
    return mirror([r.ljust(w, '.')[:w] for r in rows])


WYFOX = half([
    "", ".........c", "........cCc", ".........F", "........FMF", "........FMmF",
    ".......FMMmF", ".......FMMmmF", "......FMMMmmF", "......FMMMmmmF",
    "......FMMMmmmF......ZZZZZZZZZZZZ", ".....FMMMMmmmFZZZZZYYYYYYYYYOOOO",
    ".....FMMMMmmFZYYYYYYYOOOOOOOOOOO", ".....FMMMmmFZYYYOOOOOOOOOOOOOOOO",
    "......FFFFFZYYOOOOOOOOOOOOOOOOOO", "..........ZYYOOOOOOOOOOOOOOOOOOO",
    ".........ZYOOOOOOOOOOOOOOOOOOOOO", ".........ZYOOOOEEEEOOOOOOOOOOOOO",
    "........ZYOOOOEEEEEEOOOOOOOOOOOO", "........ZYOOOEELLWWEEOOOOOOOOOOO",
    "........ZOOOOEELLWWEEOOOOOOOOOOO", "........ZOOOOEELLLLEEOOOOOOOOOOO",
    "........ZOOOOEELLLLEEOOOOOOOOOOO", "........ZOOOOOEELLEEOOOOOOWWWWWW",
    "........ZpOOOOOEEEEOOOOOWWWWWWWW", "........ZpOOOOOOOOOOOOOWWWWWWFFF",
    ".........ZpOOOOOOOOOOOWWWWWWWWFF", ".........ZppOOOOOOOOWWWWWWWWWWWF",
    "..........ZppOOOOOOwWWWWWWWWWWWW", "...........ZppppOOOOwwwwwwwwwwww",
    "............ZZZppppppZZZZZZZZZZZ", "..........ZOOOOOOOZWWWWWWWWWWWWW",
    ".........ZYOOOOOOOZWWWWWWWWWWWWW", "........ZYOOOOOOOOZWWWWWWWWWWWWW",
    "........ZYOOOOOOOOZWWWWWWWWFFFFF", "........ZOOOOOOOOOZWWWWWWWWFEEEE",
    "........ZOOOOOOOOOZWWWWWWWWFEEcc", "........ZOOOOOOOOOZwWWWWWWWFFFFF",
    "........ZpOOOOOOOOZwwWWWWWWWWWWW", "........ZpOOOOOOOZwwwwWWWWWWWWWW",
    "........ZppOOOOOZFFFFFwwwwwwwwww", "........ZppOOOOZMMMMMFwwwwwwwwww",
    ".........ZppOOZMMMMmmFZwwwwwwwww", ".........ZppppZMMMmmmFZZZZZZZZZZ",
    ".........ZZZZZFMMmmmmF..........", "..............FmmmmmmF..........",
    "..............FFFFFFFF..........", ".........hhhhhhhhhhhhhhhhhhhhhhh",
    "...........hhhhhhhhhhhhhhhhhhhhh",
])
PORTOISE = half([
    "..................FFFFFFFFFFFFFF", "..............FFFFHHHHHHHHHHHHHH",
    "...........FFFHHHHHHIIIIIIIIIIII", ".........FFHHHHIIIIIIIIIIIIIIIII",
    "........FHHHIIIIIIIIIIIIIIIIIIII", ".......FHHIIIIIIIIIIIIIIIIIIIIII",
    "......FHIIIIFFFFFFFFFFFFFFFFFFFF", ".....FHIIII" + "FEEEE" * 4 + "F",
    ".....FHIIII" + "FEkkE" * 4 + "F", "....FHIIIII" + "FEEEE" * 4 + "F",
    "....FHIIIIIFFFFFFFFFFFFFFFFFFFFF", "....FIIIIIIINIIINIIINIIINIIINIII",
    "...FiIIIIIIIIIIIIIIIIIIIIIIIIIII", "...FiiIIIIIIIIIIIIIIIIIIIIIIIIII",
    "...FiiiiIIIIIIIIIIIIIIIIIIIIIIII", "..FFFFFFFFFFFFFFFFFFFFFFFFFFFFFF",
    "..FmmmmmmmmmmmmmmmmmmFFUUUUUUUUU", "...FFFFFFFFFFFFFFFFFFUTTTTTTTTTT",
    "....UTTTTU.........UTTTTTTTTTTTT", "...UTTTTTTU.......UTTTEEEEETTTTT",
    "...UTTTTttU.......UTTEEAAWEETTTT", "...UtTTtttU.......UTTEEAAAEETTTT",
    "...UttttttU.......UTTEEAAAEETTTT", "...UFMFMFMU.......UtTTEEEEETTTTT",
    "....UUUUUU........UttTTTTTTTTTUU", "...................UttttTTTTTTTT",
    "....................UUtttttttttt", "......................UUUUUUUUUU",
    "..hhhhhhhhhhhhhhhhhhhhhhhhhhhhhh", "......hhhhhhhhhhhhhhhhhhhhhhhhhh",
])

out = sys.argv[1]
bg = Image.new('RGBA', (160, 80), (226, 236, 224, 255))
bg.alpha_composite(render(WYFOX, P, 64, 64, 2), (8, 10))
bg.alpha_composite(render(PORTOISE, P, 64, 64, 4), (88, 10))
bg.resize((bg.width * 4, bg.height * 4), Image.NEAREST).save(out)
