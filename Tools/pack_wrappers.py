"""Draw the four pack wrappers in the club's own style: flat pastels, thin wobbly outlines,
the rounded font and the app's mascots, all from Tools/card_scenes.py.
Run from the repository root on a Mac: python3 Tools/pack_wrappers.py (needs Pillow).
Pass a file name to also write a preview sheet.
"""
import math, pathlib, subprocess, sys, tempfile
from PIL import Image
from card_scenes import *

ASSETS = pathlib.Path("MessagesExtension/Assets.xcassets")
W_, H_, SCALE = 278, 484, 2
PLUM = "#4f3861"
KRILL, GLOBE, VOLCANO, EXPLORER, CLAPPER, BOOK, PENCIL, TILES = range(8)

def words(x, y, t, size, fill=PLUM, weight=900):
    return f'<text x="{x}" y="{y}" font-family="ui-rounded" font-weight="{weight}" font-size="{size}" fill="{fill}" text-anchor="middle">{t}</text>'

def outline():
    """The bag: straight-ish sides with a wobble, and soft teeth along both crimps."""
    wob = lambda t, s: math.sin(t * .045 + s) * 1.3 + math.sin(t * .021 + s * 2) * .9
    n, x0, x1 = 17, 9, W_ - 9
    step = (x1 - x0) / n
    top = f"M{x0} 14" + "".join(f" Q{x0+step*(i+.5):.1f} {3+wob(i*40,1):.1f} {x0+step*(i+1):.1f} 14" for i in range(n))
    right = "".join(f" L{x1+wob(y,2):.1f} {y}" for y in range(24, H_ - 20, 10))
    bottom = f" L{x1} {H_-14}" + "".join(f" Q{x1-step*(i+.5):.1f} {H_-3+wob(i*40,3):.1f} {x1-step*(i+1):.1f} {H_-14}" for i in range(n))
    left = "".join(f" L{x0+wob(y,4):.1f} {y}" for y in range(H_ - 24, 20, -10))
    return top + right + bottom + left + " Z"
BAG = outline()

def chip(x, y, t, fill, w):
    return wobbly(x, y, w, 25, 12, 3, fill, 1.8) + words(x, y + 5, t, 13.5, weight=800)

def pack(name, paper, crimp, label, mode, scene, k):
    crimps = f'<rect x="0" y="0" width="{W_}" height="33" fill="{crimp}"/><rect x="0" y="{H_-33}" width="{W_}" height="33" fill="{crimp}"/>'
    ribs = "".join(thin(f"M{x} 16 V28 M{x} {H_-28} V{H_-16}", 1.4, THIN) for x in range(20, W_ - 12, 9))
    seams = thin(f"M8 33 Q{W_/2} 35 {W_-8} 33 M8 {H_-33} Q{W_/2} {H_-35} {W_-8} {H_-33}", 2)
    art = wobbly(W_ / 2, 278, 230, 214, 24, k + 2, "#fff", 0)
    clip = f'<clipPath id="art{k}">{wobbly(W_/2, 278, 230, 214, 24, k+2, "#fff", 0)}</clipPath>'
    border = wobbly(W_ / 2, 278, 230, 214, 24, k + 2, "none", 2.4)
    o = f'<defs><clipPath id="bag{k}"><path d="{BAG}"/></clipPath>{clip}</defs>'
    o += f'<g clip-path="url(#bag{k})"><rect width="{W_}" height="{H_}" fill="{paper}"/>{crimps}{ribs}{seams}</g>'
    o += words(W_ / 2, 78, "Daily Doodle", 35)
    o += star(27, 52, 8, BUTTERY) + star(251, 92, 7, "#fff") + star(28, 100, 5, "#fff") + star(250, 50, 5, BLUSHY)
    o += wobbly(W_ / 2, 121, 212, 38, 17, k + 5, label, 2.2) + words(W_ / 2, 128, name, 20)
    o += f'<g clip-path="url(#art{k})">{scene}</g>{border}'
    o += chip(94, 416, mode, "#fff", 98) + chip(191, 416, "2 cards", label, 82)
    return o + f'<path d="{BAG}" fill="none" stroke="{THIN}" stroke-width="2.6" stroke-linejoin="round"/>'

# Each picture is 230 x 214 with its corner at 24, 171. Wide places are scaled to cover it.
def at(body, x=24, y=171, s=1): return f'<g transform="translate({x} {y}) scale({s})">{body}</g>'
def backdrop(k, n, right): return at(place(k, n, right), -20, 171, 1.16)
def paper_plane(x, y, s):
    return f'<g transform="translate({x} {y}) scale({s}) rotate(-8)">' + P("M-62 6 L66 -34 L10 38 L-6 16 Z", W) + P("M66 -34 L-6 16 L-10 40 L10 24 Z", "#d6dbeb", 3) + '</g>'

def daydream():
    sky = f'<rect x="20" y="165" width="240" height="226" fill="#aee5f4"/>' + sun(214, 208) + cloud(62, 204, .9) + cloud(218, 300, .7) + cloud(48, 318, .7)
    trail = f'<path d="M30 372 Q74 380 96 350" fill="none" stroke="#fffbf4" stroke-width="4" stroke-linecap="round" stroke-dasharray="2 10"/>'
    return sky + at(hills(line=150), -10, 222, 1.05) + trail + mascot(EXPLORER, 128, 262, 1.25, "joy", -8) + paper_plane(140, 326, 1.25) + prop("letter", 216, 256, .62, 12) + twinkles([(96, 192, 5), (44, 262, 4)])

def pals():
    back = f'<rect x="20" y="165" width="240" height="226" fill="#d4c6ff"/>' + twinkles([(214, 200, 6), (48, 352, 6), (238, 246, 4), (40, 292, 4)])
    def screen(x, y, fill, body, rot):
        return (f'<g transform="translate({x} {y}) rotate({rot})">' + wobbly(0, 0, 128, 96, 12, x, "#fffbf4", 2.4) + f'<rect x="-56" y="-28" width="112" height="68" rx="6" fill="{fill}" stroke="{THIN}" stroke-width="1.8"/>'
                + dot(-50, -37, 3, BLUSHY) + dot(-40, -37, 3, BUTTERY) + dot(-30, -37, 3, MINTY) + body + '</g>')
    return (back + screen(98, 226, "#aee5f4", mascot(GLOBE, -18, 8, .62, "joy", -4) + prop("heart", 30, 4, .7, 8), -5)
            + screen(178, 326, "#ffc1b6", mascot(TILES, 18, 6, .64, "happy", 4) + prop("mug", -30, 12, .72), 4) + prop("speech", 208, 226, .8, 6) + prop("star2", 70, 326, .8, -10))

def sketchbook():
    room = backdrop("room", 2, True)
    table = P("M14 338 Q139 326 264 338 V400 H14 Z", "#e5b594", 3)
    return (room + mascot(BOOK, 84, 288, 1.12, "joy", -5) + mascot(PENCIL, 196, 286, 1.14, "happy", 6) + table
            + prop("notepad", 140, 354, .95, -5) + prop("mug", 60, 358, .85) + prop("cupcake", 218, 358, .85) + prop("heart", 140, 240, .6, 6))

def inkstorm():
    back = backdrop("pop", 1, True)
    drop = lambda x, y, s, r, c: f'<g transform="translate({x} {y}) rotate({r}) scale({s})">' + P("M0 -18 Q16 4 10 12 Q0 22 -10 12 Q-16 4 0 -18 Z", c, 3) + '</g>'
    puddle = blob(140, 366, 196, 40, 2, .07, "#9ed4ff", 2.4)
    drops = "".join(drop(*d) for d in [(56, 214, .9, -24, SKYEY), (86, 190, .6, 10, LAVENDER), (222, 216, .9, 24, SKYEY), (196, 188, .6, -10, MINTY), (42, 280, .6, -30, MINTY), (240, 284, .6, 30, LAVENDER)])
    return back + puddle + drops + mascot(VOLCANO, 92, 306, 1.18, "wow", -6) + mascot(KRILL, 190, 312, 1.12, "joy", 5, True) + prop("palette", 142, 366, .72, -6)

PACKS = [
    pack("Daydream Dispatch", "#ffe9b0", "#ffdb73", "#aee5f4", "Remote", daydream(), 0),
    pack("Pixel Pals", "#c4ecf5", "#9ed4ff", "#ffc1d0", "Remote", pals(), 1),
    pack("Sketchbook Social", "#ffd9bd", "#fab373", "#bdeccb", "In person", sketchbook(), 2),
    pack("Inkstorm", "#ddd0ff", "#bcabf0", "#ffc1b6", "In person", inkstorm(), 3),
]

def main():
    svg = "".join(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W_}" height="{H_}" viewBox="0 0 {W_} {H_}" style="position:absolute;left:{i*W_}px;top:0">{DEFS}{p}</svg>' for i, p in enumerate(PACKS))
    with tempfile.TemporaryDirectory() as t:
        page, shot = pathlib.Path(t, "packs.html"), pathlib.Path(t, "packs.png")
        page.write_text(f'<!doctype html><meta charset="utf-8"><style>body{{margin:0}}</style>{svg}')
        subprocess.run(["swift", "Tools/render_page.swift", page, shot, str(W_ * 4), str(H_), str(W_ * 4 * SCALE)], check=True, timeout=90)
        sheet = Image.open(shot).convert("RGBA")
    for i in range(4):
        image = sheet.crop((i * W_ * SCALE, 0, (i + 1) * W_ * SCALE, H_ * SCALE))
        assert image.getpixel((0, 0))[3] == 0 and image.getpixel((W_, H_))[3] == 255
        folder = ASSETS / f"Pack{i}.imageset"
        image.save(folder / f"Pack{i}.png", optimize=True)
        print(f"Pack{i}: {image.size}, {(folder / f'Pack{i}.png').stat().st_size // 1024} KB")
    if len(sys.argv) > 1:
        preview = Image.new("RGB", (W_ * SCALE * 4 + 100, H_ * SCALE + 40), "#efe7fb")
        for i in range(4):
            art = sheet.crop((i * W_ * SCALE, 0, (i + 1) * W_ * SCALE, H_ * SCALE))
            preview.paste(art, (20 + i * (W_ * SCALE + 20), 20), art)
        preview.save(sys.argv[1])

if __name__ == "__main__":
    main()
