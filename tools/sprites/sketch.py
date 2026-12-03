"""Style sketch: player, professor and one creature on a pack grass tile."""
import sys
from PIL import Image
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from spritelib import mirror, render

BODY = [
    "......kkBBBBBBBY", ".....kBBBBBBBBBY", "....kBBkBBBBBBBY", "....kBBkBBBBBBBY",
    "....kBBkBBBBBBBY", "....kbBkBBBBBBBY", "....kSSkbBBBBBBY", "....kSSkbbbbbbbY",
    ".....kkkkkkkkkkk", "........kPPPPPPP", "........kPPPPPPk", "........kPPPPPPk",
    "........kPPPPPkk", "........kPPPPPk.", "........kPPPPPk.", "........kPPPPPk.", "........kPPPPPk.", ".......kRRRRRRk.",
    ".......kRRRRRRk.", "........kkkkkk..",
]
FACE = [
    ".....kHHSSSSSSSS", ".....kHSSkkSSSSS", ".....kHSSkWSSSSS", ".....kHSSkkSSSSS",
    ".....ksSSSSSSSSS", "......ksSSSSSSSS", "......ksSSSSSSkk", ".......ksssSSSSS",
    "........kkkkkkkk",
]
CAP = [
    "..........kkkkkk", "........kkRRRRRR", ".......kRRRRRRRR", "......kRRRRRRRWW",
    "......kRRRRRRWWW", ".....krRRRRRRWWW", ".....krrrrrrrrrr", ".....kHHHkkkkkkk",
]
HAIR = [
    "..........kkkkkk", "........kkGGGGGG", ".......kGGGGGGGG", "......kGGGGGGGGG",
    "......kGgGGGGGGG", ".....kGgGGGGGGGG", ".....kGgggGGGgGG", ".....kGGkkkkkkkk",
]
# Professor: glasses + white coat
PROF_FACE = [r for r in FACE]
PROF_FACE[1] = ".....kGSkkkkkSSS"
PROF_FACE[2] = ".....kGSkWkWkkkk"
PROF_FACE[3] = ".....kGSkkkkkSSS"
PROF_BODY = [r.replace('B', 'W').replace('b', 'w').replace('Y', 'k').replace('P', 'T')
             .replace('R', 'H') for r in BODY]

player = render(mirror(CAP + FACE + BODY), width=32, height=48, bottom_pad=2)
prof = render(mirror(HAIR + PROF_FACE + PROF_BODY), width=32, height=48, bottom_pad=2)

SWITCH = mirror([
    "....kkkkkkkkkkkkkkkkkkkk", "...kLLLLLLLLLLLLLLLLLLLL", "...kLBBBBBBBBBBBBBBBBBBB",
    "...kBBBBBBBBBBBBBBBBBBBB", "...kBBBkkkkkBBBBBBBBBBBB", "...kBBkWWWWWkBBBBBBBBBBB",
    "...kBBkWWWkkkBBBBBBBBBBB", "...kBBkWWWkkkBBBBBBBBBBB", "...kBBBkkkkkBBBBBBBBBBBB",
    "...kBBBBBBBBBBBBBBBBkkkk", "...kBBBBBBBBBBBBBBBBBBBk", "...kDDDDDDDDDDDDDDDDDDDD",
    "...kkkkkkkkkkkkkkkkkkkkk", "...kMMMMMMMMMMMMMMMMMMMM", "...k" + "Mkkkk" * 4,
    "...k" + "MkEEk" * 4, "...k" + "MkEEk" * 4, "...k" + "Mkkkk" * 4,
    "...k" + "MMNMM" * 4, "...k" + "mmmmm" * 4, "...kkkkkkkkkkkkkkkkkkkkk",
    "......kmmk..............", "......kmmk..............", ".....kkkkk..............",
    "....hhhhhhhhhhhhhhhhhhhh", "......hhhhhhhhhhhhhhhhhh",
])
creature = render(SWITCH, width=48, height=48, bottom_pad=4)

tiles, pack_char, out = sys.argv[1], sys.argv[2], sys.argv[3]
grass = Image.open(tiles).convert('RGBA').crop((0, 0, 48, 48))
ref = Image.open(pack_char).convert('RGBA').crop((32, 0, 64, 48))
scene = Image.new('RGBA', (48 * 5, 48 * 2))
for x in range(5):
    for y in range(2):
        scene.paste(grass, (x * 48, y * 48))
for i, spr in enumerate([ref, player, prof]):
    scene.alpha_composite(spr, (i * 48 + 8, 24))
scene.alpha_composite(creature, (3 * 48 + 24, 24))
scene.resize((scene.width * 4, scene.height * 4), Image.NEAREST).save(out)
