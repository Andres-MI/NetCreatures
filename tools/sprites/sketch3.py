"""Style sketch v3: more serious, tech tone. Technician NPC + robotic Switcho."""
import sys
from PIL import Image
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from spritelib import mirror, render

P = {
    'S': (238, 196, 160, 255), 's': (206, 148, 116, 255), 'o': (120, 70, 56, 255),
    'A': (78, 64, 70, 255), 'a': (48, 38, 44, 255), 'Q': (22, 18, 24, 255),
    'k': (22, 24, 32, 255), 'W': (236, 240, 246, 255),
    'V': (96, 104, 126, 255), 'v': (64, 70, 90, 255), 'u': (44, 48, 64, 255), 'U': (18, 20, 28, 255),
    'c': (40, 220, 240, 255), 'C': (170, 250, 255, 255), 'O': (255, 150, 40, 255),
    'd': (48, 58, 84, 255), 'D': (20, 24, 38, 255),
    'H': (190, 200, 218, 255), 'I': (140, 152, 176, 255), 'i': (96, 106, 130, 255), 'F': (18, 20, 30, 255),
    'M': (196, 202, 216, 255), 'm': (136, 142, 162, 255), 'E': (26, 30, 40, 255), 'N': (90, 255, 120, 255),
    'h': (0, 0, 0, 70),
}


def half(rows):
    w = len(rows[0])
    for i, r in enumerate(rows):
        assert len(r) == w, (i, r, len(r), w)
    return mirror(rows)


TECH = half([
    "................", "...........QQQQQ", ".........QQaAAAA", "........QaAAaAAA",
    ".......QaAAaAAaA", ".......QaAaaAAaa", ".......QaaQaaaQa", ".......QaQSSaQSS",
    ".......QaoSSSSSS", ".......QaoSkkSSS", ".......QooSSSSSS", "........osSSSSSs",
    "........osSSSoSS", "........osSSSSoo", ".........osSSSSS", "..........oooooo",
    "...........osSSS", ".......UUVVVUsss", ".....UUVVvvvVUUU", "....UVVvvvvvvvvc",
    "....UVvvvvvvvOvc", "...UVvUvvvvvvOvc", "...UVvUvvvvvvOvc", "...UVvUvvvvvWWWc",
    "...UVvUvvvvvWkWc", "...UvvUvvvvvWWWc", "...UvvUvvvvvvvvc", "...UvuUvvvvvvvvc",
    "...UuuUuuuuuuuuc", "...osSoUUUUUUUUU", "...oooo.Dddddddd", "........Dddddddd",
    "........DddddddD", "........DdddddD.", "........DdddddD.", "........DdddddD.",
    "........DdddddD.", "........DdddddD.", ".......kkkkkkkk.", ".......kWWWWWWk.",
    "........kkkkkk..",
])
SWITCHO = half([
    "..........F.....................", ".........FcF....................", ".........FHF....................",
    "........FHIF....................", "........FHIiF...................", ".......FHIIiF...................",
    ".......FHIIiiF..................", "......FHIIIiiF.....FFFFFFFFFFFFF", "......FHIIIiiFFFFFFHHHHHHHHHHHHH",
    "......FHIIIiFHHHHHHIIIIIIIIIIIII", ".......FIIiFHIIIIIIIIIIIIIIIIIII", ".......FIIFHIIIIIIIIIIIIIIIIIIII",
    "........FFHIIIIIIIIIIIIIIIIIIIII", "........FHIIIIFFFFIIIIIIIIIIIIII", "........FIIIIFCCccFIIIIIIIIIIIII",
    "........FIIIIFCWccFIIIIIIIIIIIII", "........FiIIIFccccFIIIIIIIIIIIII", "........FiiIIIFFFFIIIIIIIIIIIIII",
    ".........FiiIIIIIIIIIIIIIFFFFFFF", ".........FiiiIIIIIIIIIIIFHHHHHHH", "..........FiiiIIIIIIIIIFHIIFIIFI",
    "...........FiiiiiiiiiiiFIIIFIIFI", "............FFiiiiiiiiiFiiiiiiii", "..............FFFFFiiiiFFFFFFFFF",
    ".......FFFFFFFFFFFFFFFFFFFFFFFFF", ".....FFHHHHHHHFMMMMMMMMMMMMMMMMM", "....FHHIIIIIIIFMmmmmmmmmmmmmmmmm",
    "...FHIIIIIIIIIFMEEEEMEEEEMEEEEME", "...FHIIIIIIIIIFMEkkEMEkkEMEkkEME", "...FHIIIIIIIIIFMEEEEMEEEEMEEEEME",
    "...FIIIIIIIIIIFMMNMMMMNMMMMNMMMM", "...FiIIIIIIIIIFmmmmmmmmmmmmmmmmm", "...FiiIIIIIIIIFFFFFFFFFFFFFFFFFF",
    "...FiiiIIIIIIIIFIIIIIIIIIIIIcccc", "....FiiiIIIIIIIFIIIIIIIIIIIcCCCC", "....FiiiiIIIIIFIIIIIIIIIIIIIcccc",
    ".....FiiiiIIIIFiiiiiiiiiiiiiiiii", ".....FiiiiiIIIFFFFFFFFFFFFFFFFFF", ".....FiiiIIIIF..................",
    ".....FiiIIIIIF..................", ".....FiIIIIIIF..................", ".....FiIIIIIIF..................",
    "....FHHIIIIIIIF.................", "...FHHHHIIIIIIIF................", "...FiiiiiiIIIIIF................",
    "...FFFFFFFFFFFFF................", "..hhhhhhhhhhhhhhhhhhhhhhhhhhhhhh", "....hhhhhhhhhhhhhhhhhhhhhhhhhhhh",
])

tiles, out = sys.argv[1], sys.argv[2]
grass = Image.open(tiles).convert('RGBA').crop((0, 0, 48, 48))
ow = Image.new('RGBA', (48 * 2, 48 * 2))
for x in range(2):
    for y in range(2):
        ow.paste(grass, (x * 48, y * 48))
ow.alpha_composite(render(TECH, P, 32, 48, 1), (32, 32))
ow = ow.resize((ow.width * 4, ow.height * 4), Image.NEAREST)
battle = Image.new('RGBA', (96, 96), (214, 226, 236, 255))
battle.alpha_composite(render(SWITCHO, P, 64, 64, 4), (16, 24))
battle = battle.resize((battle.width * 4, battle.height * 4), Image.NEAREST)
sheet = Image.new('RGBA', (ow.width + battle.width + 24, max(ow.height, battle.height)), (20, 22, 30, 255))
sheet.alpha_composite(ow, (0, 0))
sheet.alpha_composite(battle, (ow.width + 24, 0))
sheet.save(out)
