"""Style sketch v2: GBA-like overworld NPCs (coloured outlines, 3 tones, big head)
and front battle sprites for two creatures. Original designs."""
import sys
from PIL import Image
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from spritelib import mirror, render

P = {
    '.': None,
    'S': (252, 212, 172, 255), 's': (232, 164, 124, 255), 'o': (150, 82, 62, 255),
    'A': (255, 182, 92, 255), 'a': (234, 126, 52, 255), 'q': (176, 78, 36, 255), 'Q': (100, 42, 24, 255),
    'k': (40, 40, 56, 255), 'n': (100, 106, 132, 255), 'e': (34, 34, 52, 255), 'W': (252, 252, 252, 255),
    'V': (178, 140, 236, 255), 'v': (134, 94, 204, 255), 'u': (94, 62, 154, 255), 'U': (52, 34, 92, 255),
    'd': (70, 80, 120, 255), 'D': (40, 46, 74, 255), 'w': (206, 212, 228, 255),
    'G': (226, 226, 236, 255), 'g': (176, 176, 192, 255), 'j': (126, 126, 146, 255), 'J': (72, 72, 92, 255),
    'x': (164, 170, 196, 255), 'X': (92, 98, 126, 255), 't': (64, 176, 164, 255), 'c': (32, 112, 110, 255),
    'b': (156, 104, 64, 255), 'B': (100, 64, 42, 255), 'T': (84, 52, 40, 255),
    'O': (255, 178, 66, 255), 'Y': (255, 216, 124, 255), 'p': (222, 122, 42, 255), 'Z': (132, 62, 30, 255),
    'R': (236, 70, 70, 255), 'K': (74, 76, 98, 255), 'L': (120, 200, 255, 255), 'C': (255, 142, 152, 255),
    'h': (0, 0, 0, 60),
    'H': (120, 170, 236, 255), 'I': (82, 124, 206, 255), 'i': (56, 86, 160, 255), 'F': (30, 44, 96, 255),
    'M': (214, 218, 232, 255), 'm': (156, 162, 184, 255), 'E': (28, 34, 50, 255), 'N': (130, 240, 80, 255),
}
P = {k: v for k, v in P.items() if v}


def half(rows):
    w = len(rows[0])
    for i, r in enumerate(rows):
        assert len(r) == w, (i, r, len(r), w)
    return mirror(rows)


GIRL = half([
    "..........QQQQQQ", "........QQaaaaaa", ".......QaaAAAaaa", "......QaaAAaaaaa",
    ".....QaaaaaaaaAa", ".....Qaaaaaaaaaa", "....QqaaaaaaaaQa", "...kkqaaqqaaaQqa",
    "..knnkqqSqqaQSSq", "..knnkqSSSSqSSSS", "..knnkoSSeeSSSSS", "..knnkoSSeeSSSSS",
    "..knnkoSSeeSSSSS", "...kk.osSSSSSSSS", "......osSSSSSSSo", ".......osssSSSSS",
    "........oooooooo", "......UVVVVVVUss", ".....UVVvvvvvvUU", "....UVVUvvvvvvvv",
    "....UVvUvvvvvvvv", "....UvvUvvvvvvvv", "....UvuUvvvvVVVV", "....UuuUvvvvuuuu",
    "....oSSoUuuuuuuu", "....ooooUUUUUUUU", "........Dddddddd", "........Dddddddd",
    "........DdddddDD", "........DDDDDDD.", "........oSSSSo..", "........oSSSso..",
    "........osSSso..", ".......kWWWWWWk.", ".......kWWWwwwk.", "........kkkkkk..",
])
PROF = half([
    "................", "...........JJJJJ", ".........JJggggg", "........JgGGGggg",
    ".......JgGGggggg", "......JgggggggJJ", "......JgggJJJoSS", ".....JggJoSSSSSS",
    ".....JgJoSSSSSSS", ".....JjosSkkkkSS", ".....JjosSkWekkk", "......josSkkkkSS",
    "......oosSSSSSSS", "......osSSSSSSSS", ".......osSSggggg", "........osssSSSS",
    ".........ooooooo", ".....XwWWWWWXctt", "....XwWWWWWWWXtt", "...XwWXWWWWWWXtt",
    "...XwWXWWWWWWXtc", "...XwWXWWWWWWXtt", "...XwwXWWWWWWXtt", "...XwxXwWWWWWXcc",
    "...oSSoxwWWWWWXc", "...ooooXwwwwwXBB", ".......XXXXXXXbb", "........Bbbbbbbb",
    "........Bbbbbbbb", "........BbbbbbBB", "........BbbbbB..", "........BbbbbB..",
    ".......kkkkkkkk.", ".......kTTTTTTk.", "........kkkkkk..",
])
ANTENIN = half([
    "...RR...L...............", "..RRRR...L..............", "...RR....L..............",
    "...KK...L...............", "....KK..................", ".....KK.................",
    "......KK......ZZZZZZZZZZ", ".......KK..ZZZYYYYYYYOOO", "........KKZYYYYYOOOOOOOO",
    ".........ZYYYOOOOOOOOOOO", "........ZYYOOOOOOOOOOOOO", ".......ZYYOOOOOOOOOOOOOO",
    ".......ZYOOOOZZZOOOOOOOO", "......ZYOOOOZeeeZOOOOOOO", "......ZYOOOZeWWeeZOOOOOO",
    "......ZOOOOZeWeeeZOOOOOO", "......ZOOOOZeeeeeZOOOOOO", "......ZOOOOOZeeeZOOOOOOO",
    "......ZOOOOOOZZZOOOOOOOO", "......ZOOCCOOOOOOOOOOOZZ", "......ZOOCCOOOOOOOOOOOOO",
    "......ZpOOOOOOOOOOOOOOOO", ".......ZpOOOOOOOOOOOOOOO", ".......ZppOOOOOOOOOOOOOO",
    "........ZppppOOOOOOOOOOO", ".........ZZppppppppppppp", "...........ZZZZZZZZZZZZZ",
    "...........ZppppZ.......", "...........ZZZZZZ.......", "..........hhhhhhhhhhhhhh",
    "............hhhhhhhhhhhh",
])
SWITCHO = half([
    ".....FFFFFFFFFFFFFFFFFFF", "....FHHHHHHHHHHHHHHHHHHH", "...FHHIIIIIIIIIIIIIIIIII",
    "...FHIIIIIIIIIIIIIIIIIII", "...FHIIIFFFFIIIIIIIIIIII", "...FIIIFWWWWFIIIIIIIIIII",
    "...FIIFWWeeeFIIIIIIIIIII", "...FIIFWWeWeFIIIIIIIIIII", "...FIIIFeeeFIIIIIIIIIIII",
    "...FIIIIFFFIIIIIIIIIIFFF", "...FIICCIIIIIIIIIIIIIIIF", "...FiiiiiiiiiiiiiiiiiiiI",
    "...FFFFFFFFFFFFFFFFFFFFF", "...FMMMMMMMMMMMMMMMMMMMM", "...F" + "MEEEE" * 4,
    "...F" + "MEkkE" * 4, "...F" + "MEkkE" * 4, "...F" + "MEEEE" * 4,
    "...F" + "MMNMM" * 4, "...F" + "mmmmm" * 4, "....FFFFFFFFFFFFFFFFFFFF",
    "......FiiF..............", ".....FiiiiF.............", ".....FFFFFF.............",
    "....hhhhhhhhhhhhhhhhhhhh", "......hhhhhhhhhhhhhhhhhh",
])

tiles, out = sys.argv[1], sys.argv[2]
grass = Image.open(tiles).convert('RGBA').crop((0, 0, 48, 48))
ow = Image.new('RGBA', (48 * 3, 48 * 2))
for x in range(3):
    for y in range(2):
        ow.paste(grass, (x * 48, y * 48))
ow.alpha_composite(render(GIRL, P, 32, 48, 1), (16, 30))
ow.alpha_composite(render(PROF, P, 32, 48, 1), (88, 30))
ow = ow.resize((ow.width * 4, ow.height * 4), Image.NEAREST)

battle = Image.new('RGBA', (64 * 2 + 24, 64 + 8), (232, 240, 214, 255))
battle.alpha_composite(render(ANTENIN, P, 48, 48, 2), (8, 16))
battle.alpha_composite(render(SWITCHO, P, 48, 48, 4), (88, 16))
battle = battle.resize((battle.width * 4, battle.height * 4), Image.NEAREST)

sheet = Image.new('RGBA', (ow.width + battle.width + 32, max(ow.height, battle.height)), (40, 44, 56, 255))
sheet.alpha_composite(ow, (0, 0))
sheet.alpha_composite(battle, (ow.width + 32, 0))
sheet.save(out)
