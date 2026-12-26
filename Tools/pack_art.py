"""Build the four pack wrappers from Tools/pack-sources.

1. Daydream Dispatch and Inkstorm were drawn without a mode badge. The badge from the
   matching pack is set in just above "1 CARD", where the other two packs carry theirs:
   REMOTE from Pixel Pals, IN PERSON from Sketchbook Social.
2. The cream backdrop around each wrapper is removed so packs sit cleanly on any screen.
Run from the repository root: python3 Tools/pack_art.py (needs Pillow and NumPy).
"""
import json, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC = pathlib.Path("Tools/pack-sources")
ASSETS = pathlib.Path("MessagesExtension/Assets.xcassets")
# Badge crops (left, top, right, bottom), outline included.
BADGES = {"remote": (1, (158, 388, 286, 423)), "inPerson": (2, (90, 388, 223, 423))}
# Packs that need a badge: the badge's center x and its top edge (1 CARD sits at 421-452).
ADD = {0: dict(badge="remote", cx=156, top=383), 3: dict(badge="inPerson", cx=225, top=383)}

def load(i):
    return Image.open(SRC / f"Pack{i}.jpg").convert("RGB")

def add_badge(art, spec):
    source, box = BADGES[spec["badge"]]
    pill = load(source).crop(box)
    w, h = pill.size
    # Only the pill itself: a capsule just inside the crop, softened by a pixel.
    mask = Image.new("L", (w * 4, h * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((4, 4, w * 4 - 5, h * 4 - 5), radius=h * 2 - 4, fill=255)
    mask = mask.resize((w, h), Image.LANCZOS)
    out = art.copy()
    out.paste(pill, (spec["cx"] - w // 2, spec["top"]), mask)
    return out

def cut_backdrop(img):
    a = np.asarray(img).copy()
    h, w, _ = a.shape
    bg = np.median(np.concatenate([a[:4].reshape(-1, 3), a[-4:].reshape(-1, 3)]), axis=0)
    dist = np.sqrt(((a.astype(float) - bg) ** 2).sum(2))
    near = dist < 38
    outside = np.zeros((h, w), bool)
    stack = [(y, x) for y in (0, h - 1) for x in range(w)] + [(y, x) for x in (0, w - 1) for y in range(h)]
    while stack:
        y, x = stack.pop()
        if outside[y, x] or not near[y, x]:
            continue
        outside[y, x] = True
        if y > 0: stack.append((y - 1, x))
        if y < h - 1: stack.append((y + 1, x))
        if x > 0: stack.append((y, x - 1))
        if x < w - 1: stack.append((y, x + 1))
    alpha = np.where(outside, 0, 255).astype(np.uint8)
    # Along the cut, pixels blend ink and backdrop. Take the backdrop's share out of both the
    # alpha and the color, so no pale halo is left on darker screens.
    ring = (np.asarray(Image.fromarray(alpha).filter(ImageFilter.MinFilter(5))) < 255) & ~outside
    ink = np.array([38, 26, 52], float)
    span = np.sqrt(((ink - bg) ** 2).sum())
    coverage = np.clip(dist / span * 1.15, 0, 1)
    alpha = np.where(ring, (coverage * 255).round(), alpha).astype(np.uint8)
    cov = np.maximum(coverage, 0.05)[..., None]
    clean = np.clip((a.astype(float) - (1 - cov) * bg) / cov, 0, 255)
    a = np.where(ring[..., None], clean, a).round().astype(np.uint8)
    rgba = np.dstack([a, alpha])
    ys, xs = np.nonzero(alpha)
    return Image.fromarray(rgba).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

for i in range(4):
    art = load(i)
    if i in ADD:
        art = add_badge(art, ADD[i])
    image = cut_backdrop(art)
    folder = ASSETS / f"Pack{i}.imageset"
    for old in folder.glob("Pack*.*"):
        old.unlink()
    image.save(folder / f"Pack{i}.png", optimize=True)
    (folder / "Contents.json").write_text(json.dumps({
        "images": [{"filename": f"Pack{i}.png", "idiom": "universal", "scale": "1x"}],
        "info": {"author": "xcode", "version": 1}}) + "\n")
    print(f"Pack{i}: {image.size}")
