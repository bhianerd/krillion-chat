"""Scene pictures for the 150 cards, in the club's own style: the app's mascots in everyday moments.

The mascots are the ones in MessagesExtension/Art.swift, shape for shape and with the same moods.
Rooms, hills, bubbles and colors follow the original cards. Writes one SVG per card (300 x 186, the
card's picture window). Tools/render_cards.js turns them into the app's PNGs. The card's words live
in Tools/cards.json; the app sets them in type.
Run from the repository root: python3 Tools/card_scenes.py <out dir>
"""
import math, pathlib, sys

O = "#272036"

def note(x, y, s=1, c=O):
    return (f'<g transform="translate({x} {y}) scale({s})"><path d="M0 0 v-22 l14 -5 v22" fill="none" stroke="{c}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<ellipse cx="-4" cy="1" rx="6" ry="4.5" fill="{c}"/><ellipse cx="10" cy="-4" rx="6" ry="4.5" fill="{c}"/></g>')
def star(x, y, r, c="#fff6c8"):
    return f'<path d="M{x} {y-r} Q{x} {y} {x+r} {y} Q{x} {y} {x} {y+r} Q{x} {y} {x-r} {y} Q{x} {y} {x} {y-r} Z" fill="{c}"/>'
def P(d, fill, sw=4): return f'<path d="{d}" fill="{fill}" stroke="{O}" stroke-width="{sw*.78:.2f}" stroke-linejoin="round" stroke-linecap="round"/>'
def C_(cx, cy, r, fill, sw=4): return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" stroke="{O}" stroke-width="{sw*.78:.2f}"/>'
def E_(cx, cy, rx, ry, fill, sw=4): return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{O}" stroke-width="{sw*.78:.2f}"/>'
def R_(x, y, w, h, fill, rx=4, sw=4): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{O}" stroke-width="{sw*.78:.2f}"/>'
def L_(d, c=O, sw=4): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{sw*.78:.2f}" stroke-linecap="round" stroke-linejoin="round"/>'
def T_(x, y, t, size=14, fill=O, anchor="middle"):
    return f'<text x="{x}" y="{y}" font-family="Nunito, Arial Rounded MT Bold, sans-serif" font-weight="900" font-size="{size}" fill="{fill}" text-anchor="{anchor}">{t}</text>'
CREAM, RED, GOLD, LEAF, SKY, BARK, PINK, PURPLE = "#fffbf4", "#ff8c9e", "#ffdb73", "#99c9ac", "#b4def2", "#dbb07a", "#ffb3c1", "#8e6bb8"
PROPS = {
    "cup": P("M-20 -26 l5 50 q15 7 30 0 l5 -50 Z", CREAM) + P("M-17 -10 l3 24 q14 6 28 0 l3 -24 Z", "#cc9e6b") + R_(-24, -34, 48, 11, LEAF, 5),
    "mug": P("M-18 -18 h32 v30 q0 10 -10 10 h-12 q-10 0 -10 -10 Z", "#ffc27a") + L_("M14 -10 q14 0 12 12 q-2 8 -12 6") + L_("M-6 -28 q-4 -6 0 -12 M4 -28 q-4 -6 0 -12", CREAM, 4),
    "phone": R_(-15, -28, 30, 54, "#503962", 7) + R_(-10, -21, 20, 36, SKY, 3, 2.5) + C_(0, 20, 2.5, CREAM, 0),
    "book": P("M-28 -18 q14 -6 28 2 q14 -8 28 -2 v36 q-14 -6 -28 2 q-14 -8 -28 -2 Z", "#8fc9f5") + L_("M0 -16 v36") + L_("M-22 -8 q8 -3 16 1 M-22 0 q8 -3 16 1 M6 -7 q8 -4 16 -1", CREAM, 2.5),
    "tv": R_(-30, -22, 60, 40, "#b98357", 8) + R_(-24, -16, 48, 28, "#b4def2", 4, 3) + L_("M-12 -22 l-10 -12 M12 -22 l10 -12") + L_("M-16 18 v6 M16 18 v6"),
    "headphones": L_("M-22 6 q0 -32 22 -32 q22 0 22 32", O, 7) + R_(-30, 0, 14, 22, RED, 6) + R_(16, 0, 14, 22, RED, 6),
    "camera": R_(-28, -16, 56, 36, "#503962", 7) + R_(-12, -24, 20, 10, "#503962", 3) + C_(0, 2, 12, SKY) + C_(0, 2, 5, "#272036", 0) + C_(18, -8, 3, GOLD, 0),
    "letter": R_(-30, -20, 60, 40, CREAM, 4) + L_("M-28 -18 L0 4 L28 -18") + C_(0, 4, 6, RED, 3),
    "heart": P("M0 18 C-26 2 -24 -20 -10 -20 C-4 -20 0 -14 0 -10 C0 -14 4 -20 10 -20 C24 -20 26 2 0 18 Z", "#ff8c9e"),
    "pan": E_(-6, 0, 24, 18, "#503962") + L_("M16 -4 l24 -10", O, 8) + E_(-6, 0, 12, 9, CREAM, 2.5) + C_(-4, 1, 5, GOLD, 0),
    "sun": "".join(L_(f"M{round(26*math.cos(a/8*6.283),1)} {round(26*math.sin(a/8*6.283),1)} L{round(36*math.cos(a/8*6.283),1)} {round(36*math.sin(a/8*6.283),1)}", "#e9a01d", 5) for a in range(8)) + C_(0, 0, 20, "#ffdb73"),
    "cloud": P("M-28 10 q-8 -14 8 -16 q2 -14 18 -12 q10 -10 22 2 q14 0 12 14 q0 12 -12 12 h-40 q-10 0 -8 0 Z", CREAM),
    "map": P("M-30 -20 l20 6 l20 -6 l20 6 v38 l-20 -6 l-20 6 l-20 -6 Z", "#e9d5a8") + L_("M-10 -14 v38 M10 -20 v38", O, 2.5) + L_("M-22 10 q10 -12 18 -2 q8 8 18 -8", RED, 3),
    "pin": P("M0 26 C-16 6 -18 -4 -18 -10 a18 18 0 0 1 36 0 c0 6 -2 16 -18 36 Z", RED) + C_(0, -10, 7, CREAM, 3),
    "puzzle": P("M-22 -22 h14 q0 -10 8 -10 q8 0 8 10 h14 v14 q10 0 10 8 q0 8 -10 8 v16 h-44 Z", "#99c9ac"),
    "sprout": P("M-18 10 h36 l-5 18 h-26 Z", "#f5a06e") + L_("M0 10 v-20", "#6fae8c", 5) + P("M0 -8 q-22 -2 -22 -18 q18 -2 22 18 Z", "#a8d180") + P("M0 -12 q20 -4 22 -18 q-18 -2 -22 18 Z", "#a8d180"),
    "clapper": R_(-28, -8, 56, 32, "#503962", 3) + P("M-28 -10 l52 -16 l4 12 l-52 16 Z", "#503962") + L_("M-16 -14 l8 10 M-2 -18 l8 10 M12 -22 l8 10", CREAM, 4) + L_("M-18 4 h36 M-18 12 h24", CREAM, 3),
    "bowl": P("M-30 -4 h60 q-4 28 -30 28 q-26 0 -30 -28 Z", RED) + L_("M-18 -6 q4 -14 10 -2 q4 -14 10 -2 q4 -14 10 -2", "#f6d48a", 4) + L_("M10 -6 l16 -30 M16 -4 l18 -28", BARK, 4),
    "palette": P("M0 -24 c22 0 32 14 28 26 c-3 10 -14 4 -18 10 c-4 8 4 14 -8 14 c-26 0 -32 -16 -32 -26 c0 -14 12 -24 30 -24 Z", "#f3dcb2") + C_(-12, -8, 5, RED, 2) + C_(2, -14, 5, GOLD, 2) + C_(16, -6, 5, "#8fc9f5", 2) + C_(-14, 8, 5, LEAF, 2),
    "polaroid": R_(-24, -28, 48, 56, CREAM, 3) + R_(-18, -22, 36, 34, SKY, 2, 2.5) + P("M-18 12 l10 -14 l8 8 l6 -6 l12 12 Z", "#99c9ac", 2.5) + C_(10, -14, 4, "#ffdb73", 0),
    "juice": R_(-16, -20, 32, 44, "#ffc27a", 3) + R_(-10, -4, 20, 18, CREAM, 3, 2.5) + L_("M6 -20 l6 -16 l8 2", O, 3) + C_(0, 5, 4, "#ef9a46", 0),
    "controller": P("M-30 4 q-2 -20 14 -20 h32 q16 0 14 20 q-2 18 -14 12 l-8 -6 h-16 l-8 6 q-12 6 -14 -12 Z", "#a194db") + L_("M-18 -2 h10 M-13 -7 v10", O, 3.5) + C_(14, -6, 3, RED, 0) + C_(20, 0, 3, GOLD, 0),
    "megaphone": P("M-24 -8 l34 -18 v44 l-34 -18 Z", RED) + R_(-32, -9, 10, 16, CREAM, 3) + L_("M18 -14 q8 6 0 20 M24 -20 q12 12 0 32", O, 3),
    "card": R_(-18, -26, 36, 52, CREAM, 5) + T_(-10, -10, "A", 12, RED) + P("M0 12 C-12 4 -10 -6 -4 -6 C-2 -6 0 -4 0 -2 C0 -4 2 -6 4 -6 C10 -6 12 4 0 12 Z", RED, 2),
    "notepad": R_(-22, -26, 44, 52, "#fff6c8", 3) + L_("M-14 -12 h28 M-14 -2 h28 M-14 8 h20", "#c9b78a", 3) + L_("M-16 -26 v-6 M-4 -26 v-6 M8 -26 v-6", O, 3),
    "sign": R_(-5, -10, 10, 40, BARK, 2) + P("M-30 -26 h50 l10 10 l-10 10 h-50 Z", "#e5b594"),
    "choco": R_(-24, -16, 48, 32, "#b98357", 3) + L_("M-8 -16 v32 M8 -16 v32 M-24 0 h48", "#503962", 3) + P("M6 -18 h20 v36 h-20 Z", RED),
    "mailbox": R_(-4, 6, 8, 30, BARK, 2) + P("M-26 8 v-18 a16 16 0 0 1 32 0 v18 Z", "#8fc9f5") + L_("M10 -6 v-18 h12 v8 h-12", RED, 4),
    "cupcake": P("M-18 0 h36 l-6 24 h-24 Z", "#ffb3c1") + P("M-22 2 q-4 -14 8 -16 q4 -14 14 -10 q10 -6 14 6 q12 2 8 20 Z", CREAM) + C_(0, -22, 5, RED, 3),
    "popcorn": P("M-20 -6 l6 34 h28 l6 -34 Z", CREAM) + L_("M-10 -6 l3 34 M2 -6 v34 M14 -6 l-3 34", RED, 4) + "".join(C_(x, y, 7, "#fff6c8", 3) for x, y in [(-14, -10), (-2, -14), (10, -10), (-8, -20), (6, -22)]),
    "trophy": P("M-17 -24 h34 v10 q0 26 -17 30 q-17 -4 -17 -30 Z", GOLD) + L_("M-17 -18 q-12 0 -10 12 q2 8 12 8 M17 -18 q12 0 10 12 q-2 8 -12 8") + R_(-5, 14, 10, 10, "#f5b85c", 2) + R_(-15, 22, 30, 9, BARK, 3),
    "gift": R_(-24, -10, 48, 34, RED, 3) + R_(-28, -18, 56, 12, RED, 3) + R_(-5, -18, 10, 42, GOLD, 0, 3) + P("M0 -18 q-20 -16 -18 -2 Z M0 -18 q20 -16 18 -2 Z", GOLD, 3),
    "plate": E_(0, 6, 32, 9, CREAM) + P("M-16 2 q14 -16 30 0 l10 -7 v14 l-10 -7 q-16 14 -30 0 Z", SKY, 3),
    "tent": P("M-34 24 L0 -26 L34 24 Z", "#ef9a46") + P("M0 -26 L-10 24 h20 Z", "#f5a06e") + L_("M0 -26 l-6 -8 M0 -26 l6 -8"),
    "boot": P("M-16 -26 h20 v26 l16 6 q8 4 6 14 h-44 Z", "#dbb07a") + L_("M-16 -14 h20 M-16 -4 h20", CREAM, 3) + R_(-18, 18, 46, 8, "#503962", 3, 2),
    "partyhat": P("M-16 22 L0 -26 L16 22 Z", "#8fc9f5") + L_("M-11 8 l20 -4 M-6 -6 l13 -3", GOLD, 4) + C_(0, -28, 5, RED, 3),
    "balloon": E_(0, -10, 16, 20, RED) + L_("M0 10 q-6 10 2 18 q6 8 -2 16", O, 2.5) + P("M-3 10 h6 l-3 4 Z", RED, 2),
    "lantern": R_(-14, -14, 28, 34, "#ffdb73", 4) + R_(-18, -20, 36, 8, BARK, 3) + R_(-18, 18, 36, 8, BARK, 3) + L_("M-8 -20 q8 -14 16 0") + f'<circle cx="0" cy="2" r="26" fill="#ffdb73" opacity=".18"/>',
    "fire": P("M-24 22 l48 -10 M-24 12 l48 10", "none", 7) + P("M0 -26 q20 18 10 34 q-10 8 -20 0 q-10 -16 10 -34 Z", "#f28c38") + P("M0 -4 q8 8 4 14 q-4 4 -8 0 q-4 -6 4 -14 Z", "#ffdb73", 2),
    "bouquet": P("M-10 6 l10 26 l10 -26 Z", "#a8d180") + "".join(C_(x, y, 9, c, 3) + C_(x, y, 3, GOLD, 0) for x, y, c in [(-14, -6, "#ff8c9e"), (0, -16, "#ffb3c1"), (14, -6, "#b48fd8"), (0, 2, "#fff6c8")]),
    "frame": R_(-26, -24, 52, 48, "#e5b594", 4) + R_(-18, -16, 36, 32, "#f3ead8", 2, 2.5) + P("M-11 14 q-2 -22 11 -22 q13 0 11 22 Z", "#8fdcb9", 2.5) + C_(-4, 3, 1.8, O, 0) + C_(4, 3, 1.8, O, 0) + L_("M-3 8 q3 3 6 0", O, 2),
    "drum": E_(0, -12, 26, 9, CREAM) + P("M-26 -12 v24 q26 14 52 0 v-24", RED) + L_("M-26 -12 l12 30 l14 -26 l14 26 l12 -30", CREAM, 3) + L_("M16 -26 l16 -16 M24 -22 l18 -10", BARK, 4),
    "mask": P("M-28 -20 q14 6 26 0 q2 24 -12 30 q-16 -4 -14 -30 Z", GOLD) + P("M2 -16 q14 6 26 0 q2 24 -12 30 q-16 -4 -14 -30 Z", SKY) + L_("M-20 -6 h4 M-10 -6 h4 M-20 6 q5 -4 10 0 M10 -2 h4 M20 -2 h4 M10 14 q5 4 10 0", O, 3),
    "scroll": R_(-18, -24, 36, 48, "#fff0c8", 2) + E_(0, -24, 22, 6, "#e9d5a8", 3) + E_(0, 24, 22, 6, "#e9d5a8", 3) + L_("M-10 -12 h20 M-10 -4 h20 M-10 4 h14 M-10 12 h18", "#c9b78a", 2.5),
    "bell": P("M-20 14 q2 -30 20 -32 q18 2 20 32 Z", GOLD) + R_(-24, 12, 48, 8, "#f5b85c", 4, 3) + C_(0, 24, 5, BARK, 3) + L_("M-28 -12 q-6 8 0 16 M28 -12 q6 8 0 16", O, 3),
    "sock": P("M-10 -28 h22 v30 q12 4 12 16 q0 12 -14 12 h-12 q-16 0 -14 -14 Z", "#99c9ac") + L_("M-10 -20 h22 M-10 -12 h22", CREAM, 4),
    "lemon": P("M-26 2 q0 -22 26 -24 q26 2 26 24 q0 20 -26 22 q-26 -2 -26 -22 Z", "#ffdb73") + L_("M-26 2 l-6 0 M26 2 l6 0") + C_(-8, -8, 3, "#fff6c8", 0),
    "box": P("M-28 -10 l28 -12 l28 12 v32 l-28 12 l-28 -12 Z", "#e5b594") + L_("M-28 -10 l28 12 l28 -12 M0 2 v32") + L_("M-14 -16 l28 12", "#c79a5e", 5),
    "ticket": P("M-30 -16 h60 v10 q-8 6 0 12 v10 h-60 v-10 q8 -6 0 -12 Z", "#ffc27a") + L_("M-12 -16 v32", O, 2.5) + T_(8, 5, "ADMIT", 9),
    "cake": R_(-26, -4, 52, 28, "#ffb3c1", 4) + P("M-26 -4 q6 8 13 0 q6 8 13 0 q6 8 13 0 q6 8 13 0 v-6 h-52 Z", CREAM, 3) + R_(-3, -26, 6, 18, "#8fc9f5", 2, 2.5) + P("M0 -36 q5 5 0 10 q-5 -5 0 -10 Z", GOLD, 2),
    "loaf": P("M-28 14 q-4 -34 28 -34 q32 0 28 34 Z", "#d9963e") + L_("M-12 -12 l-6 10 M0 -14 l-6 10 M12 -12 l-6 10", "#a8682a", 3),
    "calendar": R_(-26, -22, 52, 48, CREAM, 4) + R_(-26, -22, 52, 14, RED, 4) + L_("M-14 -28 v10 M14 -28 v10", O, 4) + "".join(C_(x, y, 3, "#c9b78a", 0) for x in (-14, 0, 14) for y in (2, 14)) + C_(0, 14, 7, "none", 3),
    "laptop": R_(-26, -24, 52, 34, "#503962", 4) + R_(-21, -19, 42, 24, SKY, 2, 2.5) + P("M-34 12 h68 l-6 10 h-56 Z", "#cbd0dc"),
    "bubble": P("M-28 -22 h56 q6 0 6 6 v24 q0 6 -6 6 h-30 l-12 12 v-12 h-14 q-6 0 -6 -6 v-24 q0 -6 6 -6 Z", CREAM),
    "noteR": '<g>' + L_("M0 0 v-22 l14 -5 v22", O, 4) + '<ellipse cx="-4" cy="1" rx="6" ry="4.5" fill="#503962"/><ellipse cx="10" cy="-4" rx="6" ry="4.5" fill="#503962"/></g>',
    "pinecone": R_(-3, 8, 6, 30, BARK, 3, 3) + E_(0, -4, 12, 16, BARK) + L_("M-8 -10 l8 4 M-6 -2 l8 4 M-4 6 l8 4", "#b98357", 3),
    "ring": C_(0, 0, 14, "none", 6) + C_(0, 0, 14, "none", 0),
    "laurel": L_("M-20 20 q-14 -24 4 -40 M20 20 q14 -24 -4 -40", "#6fae8c", 4) + "".join(E_(x, y, 6, 3.5, "#a8d180", 2) for x, y in [(-22, 6), (-24, -8), (-18, -20), (22, 6), (24, -8), (18, -20)]),
    "quest": T_(0, 12, "?", 40, "#8fc9f5"),
    "bang": T_(0, 12, "!", 40, RED),
    "zzz": T_(-6, 6, "z", 18, "#a194db") + T_(6, -6, "z", 24, "#a194db") + T_(20, -20, "Z", 30, "#a194db"),
    "sparkle": P("M0 -18 Q0 0 18 0 Q0 0 0 18 Q0 0 -18 0 Q0 0 0 -18 Z", "#fff6c8", 2.5),
    "noodles": P("M-30 -4 h60 q-4 28 -30 28 q-26 0 -30 -28 Z", "#f2f2f2") + L_("M-20 -6 q6 -12 12 0 q6 -12 12 0 q6 -12 12 0", "#f6d48a", 4) + C_(14, -6, 6, "#f28c38", 2.5) + L_("M10 -8 l18 -30 M16 -6 l20 -26", BARK, 4),
    "flag": L_("M-12 30 v-60", BARK, 5) + P("M-12 -30 h34 l-8 10 l8 10 h-34 Z", RED),
    "toast": R_(-24, -20, 48, 40, "#e7b66a", 10) + R_(-18, -14, 36, 28, "#f6dca4", 7, 3),
    "dice": R_(-18, -18, 36, 36, CREAM, 7) + "".join(C_(x, y, 3.5, O, 0) for x, y in [(-8, -8), (0, 0), (8, 8)]),
    "glasses": C_(-12, 0, 10, "none", 4) + C_(12, 0, 10, "none", 4) + L_("M-2 0 h4"),
    "hourglass": P("M-14 -24 h28 l-12 24 l12 24 h-28 l12 -24 Z", "#cfe7f2") + P("M-8 16 h16 l-8 -10 Z", GOLD, 0) + R_(-18, -28, 36, 6, BARK, 2, 3) + R_(-18, 22, 36, 6, BARK, 2, 3),
    "suitcase": R_(-28, -14, 56, 38, "#8fc9f5", 6) + R_(-10, -24, 20, 12, "none", 4) + L_("M-14 -14 v38 M14 -14 v38", "#503962", 4),
    "rope": L_("M-30 0 q10 -14 20 0 q10 14 20 0 q10 -14 20 0", "#e5b594", 6),
}


INK = O
W = "#fffbf4"
MINT, BUTTER, LAV, BLUSH, BLUE, PEACH = "#9fe3c4", "#ffd97a", "#c9b3f7", "#ffb3c1", "#a5d4f5", "#ffbf94"
dot = lambda x, y, r, c: C_(x, y, r, c, 0)
def many(f, pts): return "".join(f(*p) for p in pts)

PROPS.update({
    "candle": R_(-4, -10, 8, 24, CREAM, 2, 3) + P("M0 -24 q7 8 0 14 q-7 -6 0 -14 Z", "#ffdb73", 2),
    "dots": many(lambda x: dot(x, 0, 3.5, O), [(-10,), (0,), (10,)]),
    "mic": R_(-9, -28, 18, 32, "#cbd0dc", 9) + L_("M-16 -8 q0 20 16 20 q16 0 16 -20 M0 12 v12 M-10 24 h20"),
    "voice": R_(-34, -15, 68, 30, W, 15) + P("M-24 -8 l12 8 l-12 8 Z", RED, 2.5) + L_("M-4 -4 v8 M4 -9 v18 M12 -5 v10 M20 -8 v16 M27 -3 v6", O, 3.5),
    "car": P("M-40 12 v-14 q0 -6 8 -7 l8 -1 l10 -16 h26 l12 16 q16 0 16 12 v10 Z", RED) + P("M-9 -10 l7 -11 h8 v11 Z M11 -10 v-11 h4 l8 11 Z", SKY, 3) + C_(-20, 13, 9, "#503962") + C_(22, 13, 9, "#503962"),
    "taco": P("M-30 14 q0 -34 30 -34 q30 0 30 34 Z", GOLD) + many(lambda x, y, c: C_(x, y, 7, c, 3), [(-20, -12, LEAF), (-7, -21, RED), (8, -21, LEAF), (21, -12, RED)]) + P("M-30 14 q4 -26 30 -26 q26 0 30 26 Z", "#ffdb73"),
    "basket": P("M-28 -4 h56 l-6 28 h-44 Z", "#d9a765") + L_("M-24 6 h48 M-22 15 h44", "#a8743c", 3) + L_("M-20 -4 q20 -40 40 0", O, 5) + P("M-28 -4 h30 l-8 14 Z", RED, 3),
    "pancakes": E_(0, 20, 32, 7, W) + E_(0, 13, 25, 8, "#d9963e") + E_(0, 4, 25, 8, "#e7b66a") + E_(0, -5, 25, 8, "#d9963e") + P("M-8 -14 h14 v8 h-14 Z", "#fff0a8", 3) + L_("M14 -6 q8 6 6 16", "#a8682a", 5),
    "croissant": P("M-32 12 q0 -32 32 -32 q32 0 32 32 q-8 6 -14 -2 q-4 -10 -18 -10 q-14 0 -18 10 q-6 8 -14 2 Z", "#e7a24e") + L_("M-18 -12 l6 12 M0 -20 v18 M18 -12 l-6 12", "#a8682a", 3),
    "bed": R_(-40, -24, 8, 46, BARK, 3) + R_(-36, -2, 74, 18, LAV, 5) + R_(-32, -12, 22, 14, W, 6) + L_("M34 16 v8"),
    "strip": R_(-14, -34, 28, 68, "#503962", 3) + many(lambda y, c: R_(-9, y, 18, 16, c, 2, 2) + dot(-3, y + 7, 1.8, O) + dot(4, y + 7, 1.8, O) + L_(f"M-3 {y+11} q3 3 6 0", O, 1.8), [(-29, BLUSH), (-8, MINT), (13, BUTTER)]),
    "dog": P("M-22 -14 q-12 0 -10 20 q6 8 12 0 Z M22 -14 q12 0 10 20 q-6 8 -12 0 Z", "#a87a4a") + P("M-22 -8 q0 -20 22 -20 q22 0 22 20 v12 q0 20 -22 20 q-22 0 -22 -20 Z", "#f3dcb2") + dot(-9, -4, 3.5, O) + dot(9, -4, 3.5, O) + E_(0, 5, 6, 4, O, 0) + L_("M0 9 q-5 7 -9 2 M0 9 q5 7 9 2", O, 3),
    "laundry": P("M-28 -4 h56 l-5 30 h-46 Z", BLUE) + L_("M-14 4 l2 16 M0 4 v16 M14 4 l-2 16", W, 4) + P("M-24 -4 q0 -16 14 -14 q4 -12 16 -4 q16 -4 16 18 Z", BLUSH) + L_("M-8 -16 q4 6 2 12", O, 2.5),
    "list": R_(-22, -28, 44, 56, W, 4) + many(lambda y: L_(f"M-15 {y} l4 4 l6 -8", "#4f9a5a", 3.5) + L_(f"M2 {y} h13", "#b9a9c6", 3.5), [(-14,), (0,), (14,)]),
    "video": R_(-38, -26, 76, 52, "#503962", 7) + R_(-32, -20, 64, 40, BLUE, 3, 2.5) + P("M-7 -11 l18 11 l-18 11 Z", W, 3),
    "house": P("M-24 -4 v28 h48 v-28 Z", W) + P("M-32 -2 L0 -30 L32 -2 Z", RED) + R_(-6, 6, 13, 18, BARK, 2, 3) + R_(-19, 3, 9, 9, BUTTER, 1, 2.5),
    "bench": R_(-40, -18, 80, 8, BARK, 3, 3) + R_(-40, -6, 80, 8, BARK, 3, 3) + R_(-44, 6, 88, 8, "#b5874f", 3, 3) + L_("M-32 -18 v42 M32 -18 v42", O, 5),
    "icecream": P("M-14 -2 h28 L0 34 Z", "#e7b66a") + L_("M-7 3 l10 14 M7 3 l-9 14", "#a8682a", 2.5) + C_(-9, -10, 12, BLUSH) + C_(9, -10, 12, MINT) + C_(0, -23, 12, W) + C_(0, -36, 4, RED, 3),
    "boat": P("M-34 4 h68 l-14 20 h-40 Z", W) + P("M0 4 V-30 L24 4 Z", BUTTER) + P("M0 4 V-24 L-18 4 Z", BLUSH) ,
    "waves": L_("M-60 0 q10 -10 20 0 q10 10 20 0 q10 -10 20 0 q10 10 20 0 q10 -10 20 0 q10 10 20 0", "#5b9fd0", 5),
    "bag": P("M-20 -10 h40 l4 36 h-48 Z", BUTTER) + L_("M-10 -10 q0 -16 10 -16 q10 0 10 16"),
    "groceries": P("M-22 -6 h44 l-3 34 h-38 Z", "#d9a765") + P("M-14 -6 q-6 -18 4 -24 q8 8 4 24 Z", "#a8d180", 3) + R_(2, -26, 10, 20, "#e7b66a", 5, 3) ,
    "record": C_(0, 0, 26, "#503962") + C_(0, 0, 17, "none", 1.5) + C_(0, 0, 9, BLUSH, 3) + dot(0, 0, 2.5, O),
    "clock": C_(0, 0, 24, W) + L_("M0 -14 V0 L10 6", O, 4) + L_("M-18 -24 l-8 6 M18 -24 l8 6", RED, 6),
    "fort": P("M-60 26 Q-56 -16 -34 -22 Q0 -12 34 -22 Q56 -16 60 26 Z", LAV) + P("M-20 26 Q-18 -6 0 -8 Q18 -6 20 26 Z", "#503962") + many(lambda x, y: star(x, y, 7, BUTTER), [(-38, 2), (38, 2), (-32, 16), (34, 17)]),
    "blocks": R_(-14, 8, 28, 16, RED, 2, 3) + R_(-11, -8, 24, 16, BUTTER, 2, 3) + R_(-13, -24, 22, 16, MINT, 2, 3) + R_(-7, -38, 16, 14, BLUE, 2, 3),
    "fruit": E_(0, 14, 36, 13, W) + C_(-13, 6, 8, "#f28c38", 3) + C_(13, 6, 8, "#f28c38", 3) + dot(-13, 6, 2.5, O) + dot(13, 6, 2.5, O) + P("M-16 18 q16 14 32 0 q-16 5 -32 0 Z", GOLD, 2.5),
    "watermelon": P("M-34 -10 h68 q-4 36 -34 36 q-30 0 -34 -36 Z", LEAF) + P("M-27 -10 h54 q-4 28 -27 28 q-23 0 -27 -28 Z", RED, 2.5) + many(lambda x, y: E_(x, y, 2, 3.2, O, 0), [(-12, -2), (0, 6), (12, -2)]),
    "shades": P("M-30 -8 h26 q0 18 -13 18 q-13 0 -13 -18 Z M4 -8 h26 q0 18 -13 18 q-13 0 -13 -18 Z", "#503962") + L_("M-4 -6 h8"),
    "shirt": P("M-14 -24 q14 10 28 0 l18 12 l-9 14 l-7 -4 v28 h-32 v-28 l-7 4 l-9 -14 Z", BLUSH) + L_("M-10 6 h20", W, 4),
    "plant": P("M-14 8 h28 l-4 20 h-20 Z", RED) + P("M0 8 q-24 -8 -20 -30 q20 4 20 30 Z M0 8 q24 -8 20 -30 q-20 4 -20 30 Z", "#a8d180") + P("M0 8 q-10 -22 0 -40 q10 18 0 40 Z", "#99c9ac"),
    "drawer": R_(-30, -20, 60, 44, "#d9a765", 4) + L_("M-30 2 h60") + C_(0, -8, 3.5, GOLD, 2.5) + C_(0, 14, 3.5, GOLD, 2.5),
    "statue": R_(-20, 12, 40, 14, "#a19cab", 2) + P("M-8 12 l-3 -22 l-13 -14 l5 -5 l12 10 h14 l12 -10 l5 5 l-13 14 l-3 22 Z", "#d8d3e2") + C_(0, -28, 9, "#d8d3e2"),
    "lamp": L_("M-14 24 h28 M0 24 v-26", O, 5) + P("M-12 -28 h24 l8 26 h-40 Z", BUTTER),
    "leaf": P("M-20 18 Q-26 -20 22 -24 Q24 20 -20 18 Z", "#a8d180") + L_("M-24 24 L10 -12"),
    "lights": L_("M-50 -14 Q0 14 50 -14", O, 2.5) + many(lambda x, y, c: C_(x, y, 7, c, 2.5), [(-34, -1, RED), (0, 7, GOLD), (34, -1, BLUE)]),
    "swatch": many(lambda x, y, r: C_(x, y, r, "#f28c38", 3.5), [(-22, 6, 11), (0, -12, 13), (22, 8, 10)]),
    "strangething": P("M-14 24 h28 l-4 -10 h-20 Z", BARK) + P("M-12 14 q-12 -14 0 -24 q-2 -16 12 -18 q14 2 12 18 q12 10 0 24 Z", LAV) + C_(0, -10, 9, W, 3) + dot(0, -10, 4, O) + L_("M-10 -26 l-8 -10 M10 -26 l8 -10"),
    "pillow": P("M-26 -14 q26 6 52 0 q-6 14 0 28 q-26 -6 -52 0 q6 -14 0 -28 Z", BLUSH),
    "globe": C_(0, -4, 22, BLUE) + P("M-14 -14 q10 -8 16 0 q2 10 -8 10 q-10 2 -8 -10 Z M4 4 q12 -4 12 4 q-4 10 -10 6 Z", "#a8d180", 2) + L_("M-14 26 h28 M0 18 v8"),
    "earlook": R_(-26, -18, 52, 36, W, 4) + L_("M-14 -4 h28 M-14 6 h18", "#b9a9c6", 3.5) + L_("M-26 -18 l26 20 l26 -20", O, 3),
    "footprints": many(lambda x, y: E_(x, y, 5, 8, "#fff6c8", 2.5), [(-24, 10), (-8, -4), (8, 10), (24, -4)]),
    "moon": P("M8 -26 A26 26 0 1 0 24 14 A22 22 0 1 1 8 -26 Z", "#fff0a8"),
    "speech": PROPS["bubble"] + PROPS["heart"].replace('d="M0 18', 'transform="translate(0 -4) scale(.6)" d="M0 18'),
})

def prop(name, x, y, s=1.0, rot=0):
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({s})">{PROPS[name]}</g>'


# ---------- hand-drawn lines and mascots, from Art.swift ----------
THIN = "#725f81"   # the mascots' softer outline: ink at 80%
BLUSHY, BUTTERY, MINTY, SKYEY, LAVENDER = "#ff8c9e", "#ffdb73", "#9ee6c7", "#9ed4ff", "#ccb8ff"

def blob(cx, cy, w, h, seed, wobble, fill, sw=0, line=THIN):
    n, pts = 36, []
    for i in range(n):
        t = i / n * 2 * math.pi
        r = 1 + wobble * math.sin(3 * t + seed) + wobble * .5 * math.sin(5 * t + seed * 1.7)
        pts.append((cx + w / 2 * r * math.cos(t), cy + h / 2 * r * math.sin(t)))
    mid = lambda a, b: ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    d = "M%.1f %.1f" % mid(pts[-1], pts[0]) + "".join(" Q%.1f %.1f %.1f %.1f" % (*pts[i], *mid(pts[i], pts[(i + 1) % n])) for i in range(n))
    return f'<path d="{d}Z" fill="{fill}"' + (f' stroke="{line}" stroke-width="{sw}"' if sw else "") + '/>'
def wobbly(cx, cy, w, h, corner, seed, fill, sw=2.2, line=THIN):
    x0, y0, x1, y1 = cx - w / 2 + 1.5, cy - h / 2 + 1.5, cx + w / 2 - 1.5, cy + h / 2 - 1.5
    c = min(corner, (x1 - x0) / 2, (y1 - y0) / 2)
    centres, pts = [(x1 - c, y0 + c), (x1 - c, y1 - c), (x0 + c, y1 - c), (x0 + c, y0 + c)], []
    for k, (px, py) in enumerate(centres):
        a0 = -math.pi / 2 + k * math.pi / 2
        pts += [(px + c * math.cos(a0 + j / 6 * math.pi / 2), py + c * math.sin(a0 + j / 6 * math.pi / 2)) for j in range(7)]
        (nx, ny), a1 = centres[(k + 1) % 4], a0 + math.pi / 2
        ax, ay, bx, by = px + c * math.cos(a1), py + c * math.sin(a1), nx + c * math.cos(a1), ny + c * math.sin(a1)
        pts += [(ax + (bx - ax) * j / 10, ay + (by - ay) * j / 10) for j in range(1, 10)]
    out = []
    for i, (x, y) in enumerate(pts):
        j = math.sin(i * .9 + seed) * 1.1 + math.sin(i * .37 + seed * 2) * .8
        out.append(f"{x+j:.1f} {y-j*.6:.1f}")
    return f'<path d="M{" L".join(out)}Z" fill="{fill}" stroke="{line}" stroke-width="{sw}" stroke-linejoin="round"/>'
def thin(d, sw=2, c=THIN, fill="none"): return f'<path d="{d}" fill="{fill}" stroke="{c}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"/>'
def face(x, y, gap, size, mood, cheek=BLUSHY):
    I, r, o = "#4f3861", size / 2, ""
    for side in (-1, 1):
        ex = side * gap / 2
        o += f'<circle cx="{ex}" cy="0" r="{r}" fill="#fff" stroke="{THIN}" stroke-width="1.6"/>'
        if mood == "dizzy": o += thin(f"M{ex-r*.44} {-r*.44} L{ex+r*.44} {r*.44} M{ex+r*.44} {-r*.44} L{ex-r*.44} {r*.44}", 2, I)
        else:
            p = size * (.2 if mood == "worried" else .3)
            o += dot(ex + 1, 1.2, p, I) + dot(ex - .6, -1.4, size * .11, "#fff")
        if mood in ("smug", "sleepy"): o += f'<path d="M{ex-r} 0 A{r} {r} 0 0 1 {ex+r} 0 Z" fill="{cheek}" stroke="{THIN}" stroke-width="1.6"/>'
        if mood in ("worried", "focused"):
            o += f'<rect x="{-size*.425}" y="-1.1" width="{size*.85}" height="2.2" rx="1.1" fill="{I}" transform="translate({ex} {-size*(.5 if mood == "focused" else .75)}) rotate({side*(-20 if mood == "focused" else 20)})"/>'
        o += f'<ellipse cx="{side*(gap/2+9)}" cy="10" rx="4.5" ry="2.75" fill="{cheek}" opacity=".75"/>'
    smile = "M-4.5 9 Q0 15 4.5 9"
    o += {"happy": thin(smile, 2, I), "smug": f'<g transform="translate(2 0) rotate(-16 0 11)">{thin(smile, 2, I)}</g>', "worried": thin("M-4.5 14 Q0 8 4.5 14", 2, I),
          "focused": thin("M-4 12 h8", 2, I), "sleepy": thin("M-4 12 h8", 2, I), "wow": f'<ellipse cx="0" cy="13" rx="3.6" ry="4.6" fill="{I}"/>', "dizzy": f'<ellipse cx="0" cy="14" rx="4.5" ry="5.5" fill="{I}"/>',
          "sing": f'<path d="M-6 8.5 h12 q-1 9 -6 9 q-5 0 -6 -9 Z" fill="{I}"/><path d="M-3 15 q3 -3 6 0 q-1 2.300 -3 2.300 q-2 0 -3 -2.300 Z" fill="{cheek}"/>'}[mood]
    return f'<g transform="translate({x} {y})">{o}</g>'

def krill(m):
    a, b = "#ff99b3", "#ffb8c9"
    o = thin("M58 32 Q52 14 70 6 M66 32 Q72 12 90 14") + dot(70, 6, 3, BUTTERY) + dot(90, 14, 3, BUTTERY) + thin("".join(f"M{x} 76 L{x-2} 86 " for x in (34, 42, 50, 58)))
    o += "".join(f'<g transform="translate(15 52) rotate({t+250})">{blob(0, 0, 14, 8, t, .05, b, 1.6)}</g>' for t in (-28, 0, 28))
    o += "".join(blob(x, y, d, d, i * 1.3, .04, a if i % 2 else b, 1.8) for i, (x, y, d) in enumerate([(19, 64, 15), (27, 75, 20), (42, 68, 26)]))
    return o + blob(62, 52, 50, 46, .7, .035, a, 2) + face(63, 48, 17, 14, m, "#ff6685")
def globe(m):
    land = blob(28, 30, 30, 22, 1, .14, MINTY) + blob(76, 66, 24, 30, 3, .16, MINTY) + blob(30, 76, 18, 12, 5, .12, MINTY) + blob(50, 10, 26, 8, 2, .1, "#fff")
    return f'<g transform="translate(8 8) scale(.84)"><circle cx="50" cy="50" r="50" fill="{SKYEY}"/><g clip-path="url(#ball)">{land}</g></g><circle cx="50" cy="50" r="42" fill="none" stroke="{THIN}" stroke-width="2.2"/>' + thin("M24 28 A34 34 0 0 1 44 16.5", 3, "#fff") + face(50, 50, 22, 15, m)
def volcano(m):
    o = "".join(blob(x, y, d, d, i, .08, "#fff", 1.4, "#a99db1") for i, (x, y, d) in enumerate([(40, 16, 14), (52, 10, 18), (64, 17, 13)])) + star(82, 20, 5, BUTTERY)
    o += thin("M8 92 Q22 50 36 34 Q50 28 64 34 Q78 50 92 92 Q50 98 8 92 Z", 2.2, THIN, "#f5b38c")
    return o + thin("M36 34 Q50 28 64 34 Q67 38 66 44 Q62 50 58 46 Q54 40 50 42 Q47 52 42 50 Q36 50 34 42 Q33 37 36 34 Z", 1.8, THIN, "#ff7a7a") + face(50, 66, 20, 13, m)
def explorer(m):
    g = "#a8d180"
    o = f'<g transform="translate(9 21)"><circle cx="37" cy="37" r="37" fill="#fdde9e"/><g clip-path="url(#hatball)">{blob(14, 58, 30, 20, 2, .15, g)}{blob(66, 30, 26, 26, 4, .14, g)}</g><circle cx="37" cy="37" r="37" fill="none" stroke="{THIN}" stroke-width="2.2"/></g>'
    o += f'<ellipse cx="46" cy="28" rx="34" ry="7" fill="#cc9e6b" stroke="{THIN}" stroke-width="2" transform="rotate(-6 46 28)"/>' + thin("M27 28 Q27 8 43 7 Q62 6 64 24", 2, THIN, "#dbb07a") + face(44, 56, 20, 14, m)
    return o + thin("M80 80 L92 94", 5) + f'<circle cx="74" cy="72" r="12" fill="#fff" fill-opacity=".85" stroke="{THIN}" stroke-width="3"/>' + txt(74, 77.500, "?", 15, "#4f3861")
def stripes(x, y, rot=0):
    return (f'<g transform="translate({x} {y}) rotate({rot})"><g clip-path="url(#stick)"><rect x="0" y="-7" width="78" height="14" fill="#fff"/>' + "".join(f'<rect x="{3+i*16}" y="-13" width="8" height="26" fill="{THIN}" transform="rotate(28 {7+i*16} 0)"/>' for i in range(5))
            + f'</g><rect x="0" y="-7" width="78" height="14" rx="3" fill="none" stroke="{THIN}" stroke-width="2"/></g>')
def clapper(m):
    pop = "".join(blob(x, y, d, d, i + 1, .16, "#fff2bf", 1.5) for i, (x, y, d) in enumerate([(82, 18, 11), (93, 34, 9), (66, 6, 8)]))
    return wobbly(50, 68, 78, 50, 10, 2, "#a194db") + stripes(11, 42) + stripes(11, 30, -18) + face(50, 65, 22, 14, m) + pop
def book(m):
    o = wobbly(56, 58, 66, 74, 9, 5, "#fff", 2) + thin("M30 86 H84 M30 90 H84", 1.2, "#c9c2cf") + wobbly(48, 53, 68, 70, 9, 3, "#fab373") + thin("M23 20 V86", 1.6, "#b58a7d")
    return o + f'<path d="M66 18 V40 L71 35 L76 40 V18 Z" fill="{BLUSHY}"/>' + txt(40, 36, "Aa", 15, "#7b5968") + face(50, 56, 20, 14, m) + star(90, 14, 7, BUTTERY)
def pencil(m):
    o = wobbly(50, 14, 44, 20, 10, 2, BLUSHY, 2) + wobbly(50, 27, 46, 10, 3, 4, "#d6dbeb", 1.8) + wobbly(50, 54, 44, 46, 6, 6, "#ffd666") + thin("M42 33 V76 M58 33 V76", 1.4, "#d9b26a")
    return o + thin("M28 77 H72 L50 97 Z", 2.2, THIN, "#fadbb3") + '<path d="M45 91 H55 L50 97 Z" fill="#4f3861"/>' + face(50, 54, 16, 12, m) + star(85, 20, 7, BUTTERY)
def tiles(m):
    o = "".join(f'<g transform="rotate({t} {x} {y})">{wobbly(x, y, 31, 31, 7, i+2, c)}</g>' for i, (c, t, x, y) in enumerate([(BUTTERY, -11, 24, 30), (MINTY, 9, 76, 34)]))
    return o + f'<g transform="rotate(3 50 60)">{wobbly(50, 60, 59, 59, 10, 5, LAVENDER, 2.6)}</g>' + face(50, 60, 16, 11, m)
def txt(x, y, t, size, fill=O): return f'<text x="{x}" y="{y}" font-family="Nunito, Arial, sans-serif" font-weight="900" font-size="{size}" fill="{fill}" text-anchor="middle">{t}</text>'
DEFS = ('<defs><clipPath id="ball"><circle cx="50" cy="50" r="50"/></clipPath><clipPath id="hatball"><circle cx="37" cy="37" r="37"/></clipPath>'
        '<clipPath id="stick"><rect x="0" y="-7" width="78" height="14" rx="3"/></clipPath></defs>')
MASCOTS = [krill, globe, volcano, explorer, clapper, book, pencil, tiles]
MOODS = {"happy": "happy", "joy": "happy", "sing": "sing", "wow": "wow", "sly": "smug", "sleep": "sleepy"}
def mascot(i, x, y, s, mood, rot=0, flip=False):
    """Centered on x, y. Only the krill faces a way, so only it flips."""
    side = "-1" if flip and MASCOTS[i] is krill else "1"
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({s})"><g transform="scale({side} 1) translate(-50 -50)">{MASCOTS[i](MOODS.get(mood, mood))}</g></g>'

# ---------- places, like the original cards ----------
H = 186
WALLS = [("#ffdf96", "#f0c878", "#efa873"), ("#ffc1b6", "#f2a79c", "#ee8480"), ("#aee5f4", "#8fcfe3", "#e5b594"), ("#bdeccb", "#9ed6b0", "#7fb8a6"), ("#d4c6ff", "#bcabf0", "#a194db"), ("#ffcfe6", "#f3b2d0", "#e88bb8"), ("#ffc887", "#efb06c", "#ee8480"), ("#c8f2e2", "#a9dcc9", "#e5b594")]
SKIES = ["#aee5f4", "#ffdf96", "#ffc1b6", "#c8f2e2", "#d4c6ff", "#aee5f4"]
def cloud(x, y, s=1): return f'<g transform="translate({x} {y}) scale({s})">' + P("M-27 9 Q-30 -3 -17 -4 Q-13 -18 0 -14 Q10 -20 15 -7 Q29 -7 27 9 Z", "#fffbf4", 2.6) + '</g>'
def sun(x, y): return C_(x, y, 23, "#ffdb73", 3.4) + cloud(x + 8, y + 15, .85)
def window(x, y, night=False):
    sky = "#503962" if night else "#b4def2"
    return R_(x, y, 74, 58, "#fffbf4", 3, 3.4) + R_(x + 6, y + 6, 62, 46, sky, 1, 2.6) + (many(lambda a, b: star(x + a, y + b, 4, "#fff"), [(18, 16), (52, 38)]) if night else cloud(x + 26, y + 38, .5)) + L_(f"M{x+37} {y+6} v46 M{x+6} {y+29} h62", O, 2.6)
def hills(c="#99c9ac", g="#d0e8ae", line=132):
    return P(f"M-6 {line+6} Q50 {line-52} 116 {line} Q190 {line-58} 306 {line+4} V200 H-6 Z", c, 3) + P(f"M-6 {line+12} Q90 {line-2} 170 {line+8} T306 {line+2} V200 H-6 Z", g, 3)
def twinkles(pts): return many(lambda x, y, r: star(x, y, r, "#fff"), pts)
def place(k, n, right):
    """`right` says which side is emptier, for the window or sun."""
    side = 212 if right else 14
    if k in ("room", "cozy", "kitchen"):
        wall, stripe, floor = WALLS[(n * 3 + (0 if k == "room" else 2 if k == "cozy" else 5)) % 8]
        o = f'<rect width="300" height="{H}" fill="{wall}"/>' + "".join(f'<path d="M{x} 0 V126" stroke="{stripe}" stroke-width="1.6"/>' for x in range(9, 300, 17)) + window(side, 14, n % 5 == 0)
        o += f'<rect x="-5" y="126" width="310" height="8" fill="#fffbf4" stroke="{O}" stroke-width="2.6"/><rect x="-5" y="134" width="310" height="60" fill="{floor}" stroke="{O}" stroke-width="2.6"/>'
        return o + (E_(150, 166, 112, 13, "#fdde9e", 3) if k == "cozy" else "")
    if k in ("park", "sunset"):
        sky = SKIES[n % 6] if k == "park" else "#ffb79c"
        return f'<rect width="300" height="{H}" fill="{sky}"/>' + cloud(262 if not right else 40, 34, .95) + sun(250 if right else 52, 40 if k == "park" else 62) + (hills() if k == "park" else hills("#c98fae", "#99c9ac"))
    if k == "night":
        return f'<rect width="300" height="{H}" fill="#7a6394"/>' + twinkles([(24, 26, 5), (78, 48, 3.5), (128, 16, 4.500), (182, 40, 3.500), (222, 18, 4), (282, 82, 4.500), (100, 86, 3), (200, 78, 3)]) + prop("moon", 262 if right else 36, 34, .75) + hills("#5f7f92", "#7fb8a6")
    if k == "city":
        o = f'<rect width="300" height="{H}" fill="{SKIES[n % 6]}"/>' + cloud(150, 26, .8)
        for x, y, w, c in [(-8, 48, 50, "#ccb8ff"), (42, 74, 42, "#ffb3c1"), (214, 62, 42, "#9ee6c7"), (256, 38, 52, "#ffdb73")]:
            o += R_(x, y, w, 140 - y, c, 1, 3) + "".join(R_(wx, wy, 8, 10, "#fffbf4", 1, 2) for wx in range(x + 10, x + w - 12, 16) for wy in range(y + 10, 118, 20))
        return o + f'<rect x="-5" y="132" width="310" height="60" fill="#a19cab" stroke="{O}" stroke-width="2.6"/><path d="M-6 172 H300" stroke="#fffbf4" stroke-width="5" stroke-dasharray="30 18"/>'
    if k == "pop":
        c, d = [("#ffdf96", "#ffd27a"), ("#ffcfe6", "#ffbedb"), ("#d4c6ff", "#c6b5fb"), ("#aee5f4", "#9bdaee")][n % 4]
        rays = "".join(f'<path d="M150 120 L{150+400*math.cos(a/9*math.pi):.0f} {120+400*math.sin(a/9*math.pi):.0f} L{150+400*math.cos((a+.5)/9*math.pi):.0f} {120+400*math.sin((a+.5)/9*math.pi):.0f} Z" fill="{d}"/>' for a in range(18))
        return f'<rect width="300" height="{H}" fill="{c}"/>' + rays + f'<rect x="-5" y="134" width="310" height="60" fill="#e5b594" stroke="{O}" stroke-width="2.6"/>'
    if k == "stage":
        return (f'<rect width="300" height="{H}" fill="#7a6394"/><path d="M150 -30 L48 150 H252 Z" fill="#ffe9b8"/>' + twinkles([(76, 30, 4), (228, 34, 4)])
                + f'<rect x="-5" y="140" width="310" height="60" fill="#f0a873" stroke="{O}" stroke-width="2.6"/>' + P("M-6 -6 H56 Q50 60 16 84 Q34 120 30 150 H-6 Z M306 -6 H244 Q250 60 284 84 Q266 120 270 150 H306 Z", "#d9778c", 3.4))
    raise KeyError(k)
def say(x, y, words, rot=0):
    w = max(40, len(words) * 7.8 + 22)
    x = min(max(x, w / 2 + 5), 295 - w / 2)
    return f'<g transform="translate({x:.0f} {y}) rotate({rot})">' + R_(-w / 2, -12, w, 24, "#fffbf4", 11, 3) + txt(0, 4.700, words, 13) + '</g>'

def call(n, a, b, items, faces, words):
    """Two friends apart, a jagged line between them, each up close to their phone."""
    c1, c2 = [("#fbcbc4", "#aac9e8"), ("#ffdf96", "#c6b5fb"), ("#bdeccb", "#ffc1b6"), ("#d4c6ff", "#aee5f4")][n % 4]
    o = f'<rect width="300" height="{H}" fill="{c1}"/><path d="M172 -5 H310 V200 H128 Z" fill="{c2}"/><path d="M172 -5 L128 195" stroke="{O}" stroke-width="2.8"/>'
    o += mascot(a, 58, 122, 1.35, faces[0], -5) + mascot(b, 244, 126, 1.35, faces[-1], 5, flip=True)
    phone = lambda x, y, r: f'<g transform="translate({x} {y}) rotate({r})">' + R_(-13, -23, 26, 46, O, 6, 0) + R_(-9.500, -17, 19, 32, "#9ee6c7", 2, 0) + thin("M-4 -4 v3 M4 -4 v3 M-4 4 q4 4 8 0", 2.4, O) + '</g>'
    left, right, mid = (items + ["-", "-", "-"])[:3]
    o += prop(left, 122, 146, .8, -6) if left != "-" else phone(124, 140, 10)
    o += prop(right, 178, 150, .8, 6) if right != "-" else phone(180, 144, -10)
    w = words.split("/")
    o += say(60, 24, w[0], -5) + (say(238, 28, w[1], 5) if len(w) > 1 else "")
    if mid != "-": o += prop(mid, 152 if len(w) > 1 else 226, 62 if len(w) > 1 else 34, .62)
    return o

def scene(n, spec):
    kind, where, items, *rest = spec
    faces = (rest[0] if rest else "happy joy").split()
    items, words = [i for i in items.split() if not (i == "sun" and where in ("park", "sunset"))], SAYS[n]
    a = (n * 3) % 8
    b = (a + 1 + n % 7) % 8
    if kind == "call": body = call(n, a, b, items, faces, words)
    elif kind == "solo":
        flip = n % 2 == 0                     # friend on the right, looking back at the thing
        X = (lambda x: 300 - x) if flip else (lambda x: x)
        body = place(where, n, not flip) + mascot(a, X(84), 114, 1.4, faces[0], 5 if flip else -5, flip) + prop(items[0], X(206), 120, 1.55, 4 if flip else -4)
        body += "".join(prop(p, X(x), y, s, r) for p, (x, y, s, r) in zip(items[1:], [(268, 152, .72, 8), (152, 58, .62, -8)]))
        body += say(X(138), 24, words, 4 if flip else -4)
    else:
        v = 0 if items[0] == "fort" else n % 3
        if v == 2:                            # both on one side of something big
            flip = n % 2 == 0
            X = (lambda x: 300 - x) if flip else (lambda x: x)
            body = place(where, n, not flip) + mascot(b, X(140), 122, .92, faces[-1], 7, flip) + mascot(a, X(60), 114, 1.25, faces[0], -6, flip) + prop(items[0], X(226), 120, 1.6)
            extra, bubble = [(X(274), 158, .6, 8), (X(182), 62, .55, -8)], say(X(112), 24, words, -4)
        else:                                 # one each side, one bigger than the other
            big, small = (1.25, .98) if v == 0 else (.98, 1.25)
            body = place(where, n, v == 0) + mascot(a, 58, 116 if v == 0 else 124, big, faces[0], -6) + mascot(b, 244, 124 if v == 0 else 116, small, faces[-1], 6, True) + prop(items[0], 152, 128, 1.3, -3)
            extra, bubble = [(152, 70, .62, 6), (106, 160, .5, -8)], say(118 if v == 0 else 182, 24, words, -4 if v == 0 else 4)
        body += "".join(prop(p, *s) for p, s in zip(items[1:], extra)) + bubble
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 {H}">{DEFS}{body}</svg>'

# What somebody in each picture is saying. Calls have a line each.
SAYS = dict(enumerate("""GUESS WHAT!|ASK AWAY|THIS WAY!|OOH, SNACKS|OH NO.|YOU'RE GREAT|TA-DA!|YOU PICK|SOUP, OH SOUP|LEFT!/OR RIGHT?|MY SONG!|WISH YOU WERE HERE|RAIN CHECK
HOP IN!|TRUST ME|ONCE UPON A TIME|UP! UP!|GOOD DOG|ONE MORE?|YOU GOT THIS|NOT TODAY|SAY CHEESE|SO WEIRD...|FOR YOU|TA-DA!|ON IT|SECRET RECIPE|WHY DO WE HAVE THIS?|GO GO GO!/OK! OK!|NOPE, YOURS
IT'S FREE!|LISTEN TO THIS|LA LA LAAA|HMM. 7 OUT OF 10|WORTH IT|TOGETHER?|HIT SEND|DEAL?|BE HONEST|SOCKS AGAIN/SAME HERE|BACK IN FIVE|SHH, SLEEP|THE USUAL!|YOU SHOULDN'T HAVE|I'M EARLY?!
SHH...|NICE NIGHT|READ THIS|BRUNCH!|FOLD, FOLD, FOLD|FUNNY FACES!|DON'T SEND THAT|TACOS!|SMELLS DONE|WHERE ARE WE?|YOU'RE HIRED|YOU'RE THE BEST|PICK A TREAT|EXTRA CHEESE?|WE'LL BE FINE
VETO!|DON'T FORGET!|SO EARLY...|TRY THIS|FROM 2014/WHY?!|CHEERS/CHEERS|WHO'S THAT?/UH...|SO...?/OK, SO|IT'S SO BAD/I LOVE IT|$100?/EASY|CHAPTER 1/READY|PARIS?/YES!!|DON'T LOOK|YUM/YUM
MY STREET!/AWW|ONE'S A LIE/HMM...|CHEERS!/CHEERS!|NO CAMERAS|THE LAST BITE|SO TOURISTY|60 SECONDS!|STAYING IN|HOLD STILL|STEP ONE...|OUR OLD HOUSE/WOW|TA-DA, FRIDAY!|LA LA/LAAA|YOUR TURN/OH NO|I PACKED YOURS
FOR YOU!|TWO FOR ONE|WHERE TO?|JUST LIKE THEN|TONIGHT'S MENU|STOP TWO!|ROLLING.../OK, HI|WE WON!|TURN IT UP|MIDNIGHT!|WE DID IT!|LOOK AT THIS SKY|MOO? BAA?|THIS ONE?|SUNNY, ISH|GUESS!
DEAR YOU,|FOUND ONE!|WHAT IS IT?|HEAR THAT?|MORNING.../MORNING!|LEFT AT THE STARS|GOT TEN?/ALWAYS|AND THEN.../OH NO!|...|GO!/TOO TALL!|WE'RE LIVE|TRUE OR FALSE?|ALL ORANGE|TEN THINGS|SO THERE I WAS|WORLD PREMIERE/BRAVO!
AND HERE WE HAVE|SPEECH!/THANK YOU|STIR!/STIRRING!|DAY FIVE!|PICNIC TIME|THEY MATCH!|SO, TELL ME|THAT'S FOUR!|I ORDERED FOR YOU|...|LOOK AT THIS ONE|LEFT? RIGHT?|IT'S A DOG!|TWO SCOOPS|GOOD MORNING!|FULL SPEED!
JUDGE THE COVER|SAME POSE|WHAT IS THAT?!|THAT'S A B?|SO GREEN|EXHIBIT A|ONE MORE LIGHT|BEST OF THREE|NEXT STOP...|FANCY!|SNACKS ON ME|NO GROWN-UPS|REMEMBER THIS?""".replace("\n", "|").split("|"), 1))

SCENES = {
 1: ("solo", "park", "voice sun heart", "sing"), 2: ("duo", "cozy", "quest bubble", "sly wow"), 3: ("duo", "park", "sign footprints", "joy wow"),
 4: ("duo", "room", "popcorn choco", "joy wow"), 5: ("solo", "cozy", "polaroid bang", "wow"), 6: ("solo", "pop", "voice heart heart", "joy"),
 7: ("solo", "stage", "strangething video", "joy"), 8: ("duo", "night", "plate candle", "happy joy"), 9: ("solo", "kitchen", "bowl noteR", "sing"),
 10: ("call", "", "pin map phone", "joy happy"), 11: ("solo", "cozy", "record noteR noteR", "sing"), 12: ("solo", "park", "mailbox letter", "joy"),
 13: ("solo", "city", "calendar cloud", "happy"), 14: ("duo", "city", "car", "joy happy"), 15: ("solo", "city", "list pin", "joy"),
 16: ("solo", "night", "book bubble", "sleep"), 17: ("solo", "room", "clock sun", "sleep"), 18: ("solo", "park", "dog heart phone", "wow"),
 19: ("solo", "cozy", "tv popcorn", "wow"), 20: ("duo", "pop", "megaphone sparkle", "sing wow"), 21: ("solo", "cozy", "pillow zzz", "sleep"),
 22: ("solo", "pop", "frame camera", "wow"), 23: ("solo", "night", "bed cloud", "sleep"), 24: ("solo", "cozy", "headphones noteR heart", "joy"),
 25: ("duo", "park", "map pin", "joy wow"), 26: ("duo", "room", "list sparkle", "joy joy"), 27: ("solo", "kitchen", "pan notepad", "joy"),
 28: ("duo", "room", "drawer sock", "wow sly"), 29: ("call", "", "megaphone - heart", "sing joy"), 30: ("duo", "pop", "letter bang", "sly wow"),
 31: ("duo", "park", "basket heart", "joy joy"), 32: ("solo", "city", "headphones voice", "happy"), 33: ("solo", "stage", "mic noteR noteR", "sing"),
 34: ("solo", "kitchen", "choco notepad", "wow"), 35: ("duo", "city", "croissant pin", "joy happy"), 36: ("duo", "park", "flag heart", "joy joy"),
 37: ("duo", "room", "laptop bubble", "wow happy"), 38: ("duo", "room", "ticket heart", "sly joy"), 39: ("duo", "room", "shirt sparkle", "wow joy"),
 40: ("call", "", "laundry plate phone", "joy happy"), 41: ("solo", "city", "bag list", "joy"), 42: ("duo", "kitchen", "pancakes zzz", "joy sleep"),
 43: ("solo", "kitchen", "cup sparkle heart", "joy"), 44: ("duo", "city", "croissant heart", "joy wow"), 45: ("solo", "city", "clock sparkle bang", "joy"),
 46: ("duo", "cozy", "book mug", "happy sleep"), 47: ("duo", "night", "footprints heart", "happy joy"), 48: ("solo", "room", "book sun", "joy"),
 49: ("duo", "kitchen", "pancakes juice", "joy joy"), 50: ("duo", "room", "laundry sock", "joy wow"), 51: ("duo", "pop", "strip heart", "joy sly"),
 52: ("solo", "cozy", "phone quest bubble", "wow"), 53: ("duo", "kitchen", "taco sparkle", "joy wow"), 54: ("duo", "kitchen", "loaf cupcake", "joy joy"),
 55: ("duo", "park", "house map", "wow joy"), 56: ("duo", "stage", "notepad bubble", "sing joy"), 57: ("solo", "pop", "speech heart heart", "joy"),
 58: ("duo", "city", "groceries heart", "joy joy"), 59: ("solo", "kitchen", "toast sparkle heart", "joy"), 60: ("solo", "room", "plant sun heart", "happy"),
 61: ("duo", "kitchen", "bowl bang", "sly wow"), 62: ("solo", "cozy", "bell notepad", "wow"), 63: ("duo", "sunset", "mug", "sleep joy"),
 64: ("duo", "kitchen", "toast lemon", "wow joy"), 65: ("call", "", "phone - face", "joy wow"), 66: ("call", "", "mug mug heart", "happy joy"),
 67: ("call", "", "polaroid polaroid quest", "sly wow"), 68: ("call", "", "- - speech", "joy joy"), 69: ("call", "", "popcorn popcorn clapper", "wow wow"),
 70: ("call", "", "map suitcase sun", "joy happy"), 71: ("call", "", "book book bubble", "happy sly"), 72: ("call", "", "- - trophy", "wow joy"),
 73: ("solo", "room", "laundry phone", "sly"), 74: ("call", "", "noodles taco heart", "joy joy"), 75: ("call", "", "house pin map", "joy wow"),
 76: ("call", "", "voice voice quest", "sly wow"), 77: ("call", "", "juice mug sparkle", "joy joy"), 78: ("solo", "stage", "camera bang", "joy"),
 79: ("duo", "kitchen", "cake heart", "sly joy"), 80: ("duo", "city", "camera map", "joy wow"), 81: ("solo", "pop", "hourglass bang", "wow"),
 82: ("duo", "cozy", "lamp popcorn", "happy joy"), 83: ("duo", "park", "camera polaroid", "joy happy"), 84: ("duo", "kitchen", "pan video", "wow joy"),
 85: ("call", "", "house - footprints", "happy wow"), 86: ("duo", "night", "ticket lights", "joy wow"), 87: ("call", "", "mic mic noteR", "sing sing"),
 88: ("call", "", "controller controller trophy", "sly wow"), 89: ("duo", "park", "basket heart", "joy joy"), 90: ("solo", "park", "box choco lemon", "joy"),
 91: ("duo", "night", "ticket plate", "sly joy"), 92: ("duo", "sunset", "suitcase quest", "sly wow"), 93: ("duo", "park", "frame heart", "joy joy"),
 94: ("duo", "cozy", "plate candle", "joy wow"), 95: ("duo", "city", "cupcake croissant", "joy joy"), 96: ("call", "", "mic - heart", "happy joy"),
 97: ("duo", "room", "trophy dice", "joy sly"), 98: ("duo", "sunset", "car noteR", "joy sing"), 99: ("duo", "night", "pancakes sparkle", "joy joy"),
 100: ("duo", "sunset", "list star2", "joy wow"),
 101: ("solo", "sunset", "phone sun", "happy"), 102: ("solo", "cozy", "voice dog quest", "sing"), 103: ("solo", "pop", "polaroid phone", "joy"),
 104: ("solo", "stage", "cloud sun mic", "sing"), 105: ("solo", "cozy", "clapper face quest", "sly"), 106: ("solo", "room", "letter heart", "happy"),
 107: ("solo", "city", "swatch clock", "wow"), 108: ("solo", "pop", "leaf camera quest", "sly"), 109: ("solo", "room", "bell quest voice", "sly"),
 110: ("call", "", "mug mug sun", "sleep happy"), 111: ("solo", "night", "sign footprints", "wow"), 112: ("call", "", "- - clock", "joy happy"),
 113: ("call", "", "scroll scroll dots", "sing wow"), 114: ("solo", "stage", "clapper camera", "wow"), 115: ("call", "", "blocks blocks clock", "wow joy"),
 116: ("solo", "cozy", "mic record noteR", "sing"), 117: ("duo", "stage", "quest heart", "wow joy"), 118: ("solo", "park", "swatch camera", "joy"),
 119: ("solo", "cozy", "list heart", "joy"), 120: ("solo", "night", "scroll voice", "sing"), 121: ("call", "", "clapper popcorn sparkle", "joy wow"),
 122: ("solo", "city", "phone pin", "joy"), 123: ("call", "", "controller trophy megaphone", "wow joy"), 124: ("call", "", "pan pan heart", "joy joy"),
 125: ("solo", "pop", "calendar polaroid", "joy"),
 126: ("duo", "park", "basket map", "joy joy"), 127: ("duo", "park", "leaf leaf", "wow joy"), 128: ("duo", "park", "bench bubble", "happy happy"),
 129: ("duo", "city", "swatch bang", "wow joy"), 130: ("duo", "city", "cup cupcake", "joy wow"), 131: ("duo", "park", "footprints zzz", "sleep sleep"),
 132: ("duo", "city", "watermelon lemon", "wow joy"), 133: ("duo", "park", "sign quest", "sly joy"), 134: ("duo", "night", "lantern dog", "joy wow"),
 135: ("duo", "park", "icecream sun", "joy wow"), 136: ("solo", "kitchen", "fruit sun", "joy"), 137: ("duo", "park", "boat flag", "sly wow"),
 138: ("duo", "cozy", "book quest", "joy wow"), 139: ("duo", "city", "statue camera", "joy joy"), 140: ("duo", "room", "strangething bang", "wow wow"),
 141: ("duo", "kitchen", "pancakes heart", "joy joy"), 142: ("duo", "park", "plant sun", "happy joy"), 143: ("duo", "cozy", "frame globe", "joy wow"),
 144: ("duo", "night", "footprints lights", "happy wow"), 145: ("duo", "room", "dice trophy", "sly joy"), 146: ("duo", "park", "map quest", "wow sly"),
 147: ("duo", "kitchen", "noodles scroll", "joy joy"), 148: ("duo", "room", "controller popcorn", "sly joy"), 149: ("duo", "night", "fort", "joy happy"),
 150: ("duo", "cozy", "polaroid heart", "joy joy"),
}
PROPS["face"] = C_(0, 0, 22, GOLD) + L_("M-12 -5 q4 -6 8 0 M4 -5 q4 -6 8 0", O, 3) + P("M-12 4 h24 q-2 12 -12 12 q-10 0 -12 -12 Z", W, 3)
PROPS["frame"] = R_(-26, -26, 52, 52, "#e5b594", 4) + R_(-19, -19, 38, 38, "#ffdf96", 2, 2.5) + '<g transform="translate(-17 -16) scale(.34)">' + volcano("happy") + '</g>'
PROPS["star2"] = P("M0 -24 L7 -8 L24 -6 L11 6 L15 23 L0 14 L-15 23 L-11 6 L-24 -6 L-7 -8 Z", GOLD)

if __name__ == "__main__":
    out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
    assert sorted(SCENES) == sorted(SAYS) == list(range(1, 151))
    for n, spec in SCENES.items(): (out / f"scene-{n}.svg").write_text(scene(n, spec))
    print("Wrote", len(SCENES), "scenes")
