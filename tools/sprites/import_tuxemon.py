"""Copy the Tuxemon sprites we use (CC-BY-SA 4.0 / public domain) into assets/art/.

Usage: python3 -I tools/sprites/import_tuxemon.py <path to a Tuxemon checkout>
Creature sheets (128x88): front = (0,0,64,64), back = (64,0,128,64), icon = (0,64,24,88). Only cropped,
not redrawn. Overworld character sheets (48x128, 3x4 frames of 16x32) are copied as is.
Authors and licenses: docs/credits.md.
"""
import shutil
import sys
from pathlib import Path
from PIL import Image

CREATURES = {"cablorm": "tumbleworm", "wavolt": "arthrobolt", "framix": "bolt", "routron": "hydrone", "coilith": "legko"}
# Only sheets with a clear author in ATTRIBUTIONS.md. Do NOT use "adventurer" (formerly red_*.png, no
# attribution) or "shopassistant" (two contradictory entries).
CHARACTERS = {"player": "girl1", "professor": "professor", "npc_a": "tennisplayer", "npc_b": "boss",
              "technician": "professor_blue", "leader_vera": "professor_fiery"}

root = Path(sys.argv[1]) / "mods/tuxemon"
repo = Path(__file__).resolve().parents[2]
out_c = repo / "assets/art/creatures"
out_p = repo / "assets/art/characters"
out_c.mkdir(parents=True, exist_ok=True)
out_p.mkdir(parents=True, exist_ok=True)
for ours, theirs in CREATURES.items():
    sheet = Image.open(root / f"gfx/sprites/battle/{theirs}-sheet.png").convert("RGBA")
    sheet.crop((0, 0, 64, 64)).save(out_c / f"{ours}_front.png")
    sheet.crop((64, 0, 128, 64)).save(out_c / f"{ours}_back.png")
    sheet.crop((0, 64, 24, 88)).save(out_c / f"{ours}_icon.png")
for ours, theirs in CHARACTERS.items():
    shutil.copyfile(root / f"sprites/{theirs}.png", out_p / f"{ours}.png")
print("ok")
