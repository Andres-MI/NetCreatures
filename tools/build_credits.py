#!/usr/bin/env python3
"""Builds data/credits.json (in-game credits) from the Tuxemon attributions and our own sprite list.

Run it again after adding a tileset or a sprite: python3 tools/build_credits.py
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BY_SA = "CC BY-SA 4.0"
SECTIONS = ["Core Outdoor", "Core Outdoor Nature", "Core Buildings", "Core City and Country", "Core Indoor Walls", "Core Set Pieces"]
SPRITES = [  # name in the game, original, author, licence (docs/credits.md)
    ("Cablorm", "Tumbleworm", "tamashihoshi", BY_SA),
    ("Wavolt", "Arthrobolt", "josepharaoh99", BY_SA),
    ("Framix", "Bolt (Nut & Bolt)", "TacoBot", "dominio público (CC0)"),
    ("Routron", "Hydrone", "josepharaoh99", BY_SA),
    ("Coilith", "Legko", "Sanglorian", BY_SA),
    ("Jugador", "Girl 1 Sprite", "josepharaoh99", BY_SA),
    ("Profesor, técnico y Vera", "Professor Sprite", "Kurt Stine", BY_SA),
    ("Vecina", "Tennis Ace Trainer", "Sanglorian", BY_SA),
    ("Vecino", "Boss Sprite", "josepharaoh99", BY_SA),
]


def clean(line: str) -> str:
    line = re.sub(r"\[([^\]]+)\]\(mailto:[^)]*\)", r"\1", line)  # no e-mail addresses in the game
    line = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1 (\2)", line)
    return line.strip()


def tileset_lines() -> list[str]:
    text = (ROOT / "assets/tilesets/tuxemon/ATTRIBUTIONS.md").read_text(encoding="utf-8")
    entries = re.split(r"\n(?=\* )", text)
    out: list[str] = []
    for name in SECTIONS:
        found = [e for e in entries if f'["{name}"]' in e.split("\n")[0]]
        if len(found) != 1:
            raise SystemExit(f"{name}: {len(found)} entries in ATTRIBUTIONS.md")
        body = found[0].split("\n#")[0]
        lines = [clean(l) for l in body.lstrip("* ").split("\n")]
        out += [l for l in lines if l] + [""]
    return out[:-1]


credits = {"schema": 1, "sections": [
    {"title": "Criaturas y personajes",
     "lines": ["Del proyecto Tuxemon (https://github.com/Tuxemon/Tuxemon). Recortados, sin redibujar; los recortes se comparten con la misma licencia.", ""]
     + [f"{n}: «{o}», de {a}. {l}." for n, o, a, l in SPRITES]},
    {"title": "Escenarios",
     "lines": ["Tilesets del proyecto Tuxemon, sin modificar. Texto original de sus créditos:", ""] + tileset_lines()},
    {"title": "Licencias",
     "lines": ["CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/deed.es",
               "CC BY 4.0: https://creativecommons.org/licenses/by/4.0/deed.es",
               "CC BY 3.0: https://creativecommons.org/licenses/by/3.0/deed.es",
               "Los autores de estos recursos no participan en NetCreatures ni lo avalan."]},
]}
(ROOT / "data/credits.json").write_text(json.dumps(credits, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(sum(len(s["lines"]) for s in credits["sections"]), "lines")
