"""Build text-free card frames for the set 02 cards from the original Daily Doodle card art.

Each frame is an original card of that tier with its words lifted out: the title, the
mode tag, the number, the flavor line, the dare and the footer word are rebuilt by
blending each pixel column between clean rows above and below, so the paper tint, the
tinted dare box, the border and the corner sparkles all stay exactly as drawn. The scene
window becomes a hole; the app draws an original card's scene behind it, outline and all.
The tier tag stays as drawn (each source card carries its own tier's tag) and the mode tag
is set in from a card that has it, so there is one frame per tier and mode.
Cards are 760 x 1056 px. Run from the repository root: python3 Tools/card_frames.py
(needs Pillow and NumPy).
"""
import json, pathlib
from PIL import Image, ImageDraw
import numpy as np

ASSETS = pathlib.Path("MessagesExtension/Assets.xcassets")
# One original card per tier: Common, Rare, Legendary.
SOURCES = {0: 0, 1: 64, 2: 7}
# Mode tags, cut from cards that carry them: (card, (left, top, right, bottom)).
MODE_TAGS = {"remote": (64, (171, 583, 321, 641)), "inperson": (7, (256, 583, 428, 641))}
# Right edge of each source card's tier tag, so the mode tag sits just after it.
TIER_RIGHT = {0: 229, 1: 168, 2: 253}

def load(n):
    return np.asarray(Image.open(ASSETS / f"Prize{n}.imageset/prize{n}.png").convert("RGBA")).copy()

def fill(a, x0, x1, y0, y1):
    """Replace rows y0..y1 (inclusive) in columns x0..x1 by blending row y0-1 into row y1+1."""
    top = a[y0 - 1, x0:x1 + 1].astype(float)
    bottom = a[y1 + 1, x0:x1 + 1].astype(float)
    n = y1 - y0 + 2
    for i, y in enumerate(range(y0, y1 + 1), start=1):
        t = i / n
        a[y, x0:x1 + 1] = (top * (1 - t) + bottom * t).round().astype(a.dtype)

def frame(tier, mode):
    a = load(SOURCES[tier])
    assert a.shape[:2] == (1056, 760), "Cards must be 760 x 1056 px"
    fill(a, 110, 650, 56, 146)                     # title, between the corner sparkles
    fill(a, TIER_RIGHT[tier] + 3, 712, 580, 646)   # mode tag and number
    fill(a, 60, 700, 664, 742)                     # flavor line
    fill(a, 80, 672, 761, 901)                     # dare, inside its tinted box
    fill(a, 186, 576, 932, 990)                    # footer words, between its sparkles
    card, box = MODE_TAGS[mode]
    tag = Image.fromarray(load(card)).crop(box)
    out = Image.fromarray(a)
    out.paste(tag, (TIER_RIGHT[tier] + 5, box[1]), tag)
    # Scene window: a rounded hole a little outside its outline. The scene card drawn behind
    # supplies the window, its outline and the paper around it.
    hole = Image.new("L", out.size, 255)
    ImageDraw.Draw(hole).rounded_rectangle((42, 152, 717, 571), radius=40, fill=0)
    out.putalpha(Image.fromarray(np.minimum(np.asarray(out.getchannel("A")), np.asarray(hole))))
    return out

for tier in SOURCES:
    for mode in MODE_TAGS:
        name = f"CardFrame{tier}{mode.capitalize()}"
        folder = ASSETS / f"{name}.imageset"
        folder.mkdir(exist_ok=True)
        frame(tier, mode).save(folder / f"{name.lower()}.png", optimize=True)
        (folder / "Contents.json").write_text(json.dumps({
            "images": [{"filename": f"{name.lower()}.png", "idiom": "universal", "scale": "2x"}],
            "info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
        print("Wrote", name)
