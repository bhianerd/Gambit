"""Build text-free card frames for expansion cards from the original Gambit card art.

Each frame keeps the original border, title bar, label strip, divider and (for
legendary) the foil ribbon. Text areas are rebuilt by interpolating each pixel
column between clean rows above and below, so the paper tint and chrome survive.
The coordinates match the Gambit layout (760 x 1056 px cards). Pass one finished card per
tier; the script writes CardFrame0-2.imageset folders into the asset catalog you name.

    python3 Tools/card_frames.py --assets MyGame/Assets.xcassets \
        --common Prize1.imageset/prize1.png --rare Prize64.imageset/prize64.png \
        --legendary Prize92.imageset/prize92.png

Needs Pillow and NumPy.
"""
import argparse, json, pathlib
from PIL import Image
import numpy as np

parser = argparse.ArgumentParser()
parser.add_argument("--assets", default="MessagesExtension/Assets.xcassets")
parser.add_argument("--common", default="Prize1.imageset/prize1.png")
parser.add_argument("--rare", default="Prize64.imageset/prize64.png")
parser.add_argument("--legendary", default="Prize92.imageset/prize92.png")
args = parser.parse_args()
ASSETS = pathlib.Path(args.assets)
SOURCES = {0: args.common, 1: args.rare, 2: args.legendary}

def fill(a, x0, x1, y0, y1):
    """Replace rows y0..y1 (inclusive) in columns x0..x1 by blending row y0-1 into row y1+1."""
    top = a[y0 - 1, x0:x1 + 1].astype(float)
    bottom = a[y1 + 1, x0:x1 + 1].astype(float)
    n = y1 - y0 + 2
    for i, y in enumerate(range(y0, y1 + 1), start=1):
        t = i / n
        a[y, x0:x1 + 1] = (top * (1 - t) + bottom * t).round().astype(a.dtype)

def frame(tier):
    a = np.asarray(Image.open(ASSETS / SOURCES[tier]).convert("RGBA")).copy()
    assert a.shape[:2] == (1056, 760), "Cards must be 760 x 1056 px"
    fill(a, 74, 686, 56, 136)       # title text
    a[168:562, 56:704] = 0          # art window becomes transparent; the scene is drawn behind
    fill(a, 60, 700, 596, 638)      # tier, mode and number
    fill(a, 40, 720, 650, 750)      # flavor line
    fill(a, 40, 720, 762, 920 if tier == 2 else 945)  # challenge
    if tier < 2:
        fill(a, 200, 560, 950, 990) # set footer
    return Image.fromarray(a)

for tier in SOURCES:
    folder = ASSETS / f"CardFrame{tier}.imageset"
    folder.mkdir(exist_ok=True)
    frame(tier).save(folder / f"cardframe{tier}.png", optimize=True)
    (folder / "Contents.json").write_text(json.dumps({
        "images": [{"filename": f"cardframe{tier}.png", "idiom": "universal", "scale": "2x"}],
        "info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
print("Wrote CardFrame0-2")
