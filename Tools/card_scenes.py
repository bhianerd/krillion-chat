"""Scene pictures for the 150 cards: small everyday moments between two doodle friends.

Writes one SVG per card (300 x 186, the card's picture window). Tools/render_cards.js turns
them into the app's PNGs. The card's words live in Tools/cards.json; the app sets them in type.
Props are shared with Stroll Patrol's trail deck (same owner), redrawn in the club's purple ink.
Run from the repository root: python3 Tools/card_scenes.py <out dir>
"""
import math, pathlib, sys

O = "#4f3861"

def note(x, y, s=1, c=O):
    return (f'<g transform="translate({x} {y}) scale({s})"><path d="M0 0 v-22 l14 -5 v22" fill="none" stroke="{c}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<ellipse cx="-4" cy="1" rx="6" ry="4.5" fill="{c}"/><ellipse cx="10" cy="-4" rx="6" ry="4.5" fill="{c}"/></g>')
def star(x, y, r, c="#fff6c8"):
    return f'<path d="M{x} {y-r} Q{x} {y} {x+r} {y} Q{x} {y} {x} {y+r} Q{x} {y} {x-r} {y} Q{x} {y} {x} {y-r} Z" fill="{c}"/>'
def P(d, fill, sw=4): return f'<path d="{d}" fill="{fill}" stroke="{O}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"/>'
def C_(cx, cy, r, fill, sw=4): return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" stroke="{O}" stroke-width="{sw}"/>'
def E_(cx, cy, rx, ry, fill, sw=4): return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{O}" stroke-width="{sw}"/>'
def R_(x, y, w, h, fill, rx=4, sw=4): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{O}" stroke-width="{sw}"/>'
def L_(d, c=O, sw=4): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"/>'
def T_(x, y, t, size=14, fill=O, anchor="middle"):
    return f'<text x="{x}" y="{y}" font-family="Nunito, Arial Rounded MT Bold, sans-serif" font-weight="900" font-size="{size}" fill="{fill}" text-anchor="{anchor}">{t}</text>'
CREAM, RED, GOLD, LEAF, SKY, BARK, PINK, PURPLE = "#fffaf0", "#d9534f", "#f0b838", "#6f9551", "#9fc3d8", "#9a6a3c", "#f2a2a0", "#8e6bb8"
PROPS = {
    "cup": P("M-20 -26 l5 50 q15 7 30 0 l5 -50 Z", CREAM) + P("M-17 -10 l3 24 q14 6 28 0 l3 -24 Z", "#c98a52") + R_(-24, -34, 48, 11, LEAF, 5),
    "mug": P("M-18 -18 h32 v30 q0 10 -10 10 h-12 q-10 0 -10 -10 Z", "#f2a541") + L_("M14 -10 q14 0 12 12 q-2 8 -12 6") + L_("M-6 -28 q-4 -6 0 -12 M4 -28 q-4 -6 0 -12", CREAM, 4),
    "phone": R_(-15, -28, 30, 54, "#3d3638", 7) + R_(-10, -21, 20, 36, SKY, 3, 2.5) + C_(0, 20, 2.5, CREAM, 0),
    "book": P("M-28 -18 q14 -6 28 2 q14 -8 28 -2 v36 q-14 -6 -28 2 q-14 -8 -28 -2 Z", "#4a8fc0") + L_("M0 -16 v36") + L_("M-22 -8 q8 -3 16 1 M-22 0 q8 -3 16 1 M6 -7 q8 -4 16 -1", CREAM, 2.5),
    "tv": R_(-30, -22, 60, 40, "#6b4426", 8) + R_(-24, -16, 48, 28, "#9fd3e8", 4, 3) + L_("M-12 -22 l-10 -12 M12 -22 l10 -12") + L_("M-16 18 v6 M16 18 v6"),
    "headphones": L_("M-22 6 q0 -32 22 -32 q22 0 22 32", O, 7) + R_(-30, 0, 14, 22, RED, 6) + R_(16, 0, 14, 22, RED, 6),
    "camera": R_(-28, -16, 56, 36, "#5c6670", 7) + R_(-12, -24, 20, 10, "#5c6670", 3) + C_(0, 2, 12, SKY) + C_(0, 2, 5, "#2b3b5e", 0) + C_(18, -8, 3, GOLD, 0),
    "letter": R_(-30, -20, 60, 40, CREAM, 4) + L_("M-28 -18 L0 4 L28 -18") + C_(0, 4, 6, RED, 3),
    "heart": P("M0 18 C-26 2 -24 -20 -10 -20 C-4 -20 0 -14 0 -10 C0 -14 4 -20 10 -20 C24 -20 26 2 0 18 Z", "#ef6b7a"),
    "pan": E_(-6, 0, 24, 18, "#4a4446") + L_("M16 -4 l24 -10", O, 8) + E_(-6, 0, 12, 9, CREAM, 2.5) + C_(-4, 1, 5, GOLD, 0),
    "sun": "".join(L_(f"M{round(26*math.cos(a/8*6.283),1)} {round(26*math.sin(a/8*6.283),1)} L{round(36*math.cos(a/8*6.283),1)} {round(36*math.sin(a/8*6.283),1)}", "#e9a01d", 5) for a in range(8)) + C_(0, 0, 20, "#f6c453"),
    "cloud": P("M-28 10 q-8 -14 8 -16 q2 -14 18 -12 q10 -10 22 2 q14 0 12 14 q0 12 -12 12 h-40 q-10 0 -8 0 Z", CREAM),
    "map": P("M-30 -20 l20 6 l20 -6 l20 6 v38 l-20 -6 l-20 6 l-20 -6 Z", "#e9d5a8") + L_("M-10 -14 v38 M10 -20 v38", O, 2.5) + L_("M-22 10 q10 -12 18 -2 q8 8 18 -8", RED, 3),
    "pin": P("M0 26 C-16 6 -18 -4 -18 -10 a18 18 0 0 1 36 0 c0 6 -2 16 -18 36 Z", RED) + C_(0, -10, 7, CREAM, 3),
    "puzzle": P("M-22 -22 h14 q0 -10 8 -10 q8 0 8 10 h14 v14 q10 0 10 8 q0 8 -10 8 v16 h-44 Z", "#7fb26a"),
    "sprout": P("M-18 10 h36 l-5 18 h-26 Z", "#c96f26") + L_("M0 10 v-20", "#4f7a52", 5) + P("M0 -8 q-22 -2 -22 -18 q18 -2 22 18 Z", "#8cc06e") + P("M0 -12 q20 -4 22 -18 q-18 -2 -22 18 Z", "#8cc06e"),
    "clapper": R_(-28, -8, 56, 32, "#3d3638", 3) + P("M-28 -10 l52 -16 l4 12 l-52 16 Z", "#3d3638") + L_("M-16 -14 l8 10 M-2 -18 l8 10 M12 -22 l8 10", CREAM, 4) + L_("M-18 4 h36 M-18 12 h24", CREAM, 3),
    "bowl": P("M-30 -4 h60 q-4 28 -30 28 q-26 0 -30 -28 Z", RED) + L_("M-18 -6 q4 -14 10 -2 q4 -14 10 -2 q4 -14 10 -2", "#f6d48a", 4) + L_("M10 -6 l16 -30 M16 -4 l18 -28", BARK, 4),
    "palette": P("M0 -24 c22 0 32 14 28 26 c-3 10 -14 4 -18 10 c-4 8 4 14 -8 14 c-26 0 -32 -16 -32 -26 c0 -14 12 -24 30 -24 Z", "#f3dcb2") + C_(-12, -8, 5, RED, 2) + C_(2, -14, 5, GOLD, 2) + C_(16, -6, 5, "#4a8fc0", 2) + C_(-14, 8, 5, LEAF, 2),
    "polaroid": R_(-24, -28, 48, 56, CREAM, 3) + R_(-18, -22, 36, 34, SKY, 2, 2.5) + P("M-18 12 l10 -14 l8 8 l6 -6 l12 12 Z", "#7fb26a", 2.5) + C_(10, -14, 4, "#f6c453", 0),
    "juice": R_(-16, -20, 32, 44, "#f2a541", 3) + R_(-10, -4, 20, 18, CREAM, 3, 2.5) + L_("M6 -20 l6 -16 l8 2", O, 3) + C_(0, 5, 4, "#ef9a46", 0),
    "controller": P("M-30 4 q-2 -20 14 -20 h32 q16 0 14 20 q-2 18 -14 12 l-8 -6 h-16 l-8 6 q-12 6 -14 -12 Z", "#7c8fa6") + L_("M-18 -2 h10 M-13 -7 v10", O, 3.5) + C_(14, -6, 3, RED, 0) + C_(20, 0, 3, GOLD, 0),
    "megaphone": P("M-24 -8 l34 -18 v44 l-34 -18 Z", RED) + R_(-32, -9, 10, 16, CREAM, 3) + L_("M18 -14 q8 6 0 20 M24 -20 q12 12 0 32", O, 3),
    "card": R_(-18, -26, 36, 52, CREAM, 5) + T_(-10, -10, "A", 12, RED) + P("M0 12 C-12 4 -10 -6 -4 -6 C-2 -6 0 -4 0 -2 C0 -4 2 -6 4 -6 C10 -6 12 4 0 12 Z", RED, 2),
    "notepad": R_(-22, -26, 44, 52, "#fff6c8", 3) + L_("M-14 -12 h28 M-14 -2 h28 M-14 8 h20", "#c9b78a", 3) + L_("M-16 -26 v-6 M-4 -26 v-6 M8 -26 v-6", O, 3),
    "sign": R_(-5, -10, 10, 40, BARK, 2) + P("M-30 -26 h50 l10 10 l-10 10 h-50 Z", "#d9b07a"),
    "choco": R_(-24, -16, 48, 32, "#6b4426", 3) + L_("M-8 -16 v32 M8 -16 v32 M-24 0 h48", "#4f3861", 3) + P("M6 -18 h20 v36 h-20 Z", RED),
    "mailbox": R_(-4, 6, 8, 30, BARK, 2) + P("M-26 8 v-18 a16 16 0 0 1 32 0 v18 Z", "#4a8fc0") + L_("M10 -6 v-18 h12 v8 h-12", RED, 4),
    "cupcake": P("M-18 0 h36 l-6 24 h-24 Z", "#f2a2a0") + P("M-22 2 q-4 -14 8 -16 q4 -14 14 -10 q10 -6 14 6 q12 2 8 20 Z", CREAM) + C_(0, -22, 5, RED, 3),
    "popcorn": P("M-20 -6 l6 34 h28 l6 -34 Z", CREAM) + L_("M-10 -6 l3 34 M2 -6 v34 M14 -6 l-3 34", RED, 4) + "".join(C_(x, y, 7, "#fff6c8", 3) for x, y in [(-14, -10), (-2, -14), (10, -10), (-8, -20), (6, -22)]),
    "trophy": P("M-17 -24 h34 v10 q0 26 -17 30 q-17 -4 -17 -30 Z", GOLD) + L_("M-17 -18 q-12 0 -10 12 q2 8 12 8 M17 -18 q12 0 10 12 q-2 8 -12 8") + R_(-5, 14, 10, 10, "#d99a1f", 2) + R_(-15, 22, 30, 9, BARK, 3),
    "gift": R_(-24, -10, 48, 34, RED, 3) + R_(-28, -18, 56, 12, RED, 3) + R_(-5, -18, 10, 42, GOLD, 0, 3) + P("M0 -18 q-20 -16 -18 -2 Z M0 -18 q20 -16 18 -2 Z", GOLD, 3),
    "plate": E_(0, 6, 32, 9, CREAM) + P("M-16 2 q14 -16 30 0 l10 -7 v14 l-10 -7 q-16 14 -30 0 Z", SKY, 3),
    "tent": P("M-34 24 L0 -26 L34 24 Z", "#ef9a46") + P("M0 -26 L-10 24 h20 Z", "#c96f26") + L_("M0 -26 l-6 -8 M0 -26 l6 -8"),
    "boot": P("M-16 -26 h20 v26 l16 6 q8 4 6 14 h-44 Z", "#9a6b45") + L_("M-16 -14 h20 M-16 -4 h20", CREAM, 3) + R_(-18, 18, 46, 8, "#4f3861", 3, 2),
    "partyhat": P("M-16 22 L0 -26 L16 22 Z", "#4a8fc0") + L_("M-11 8 l20 -4 M-6 -6 l13 -3", GOLD, 4) + C_(0, -28, 5, RED, 3),
    "balloon": E_(0, -10, 16, 20, RED) + L_("M0 10 q-6 10 2 18 q6 8 -2 16", O, 2.5) + P("M-3 10 h6 l-3 4 Z", RED, 2),
    "lantern": R_(-14, -14, 28, 34, "#f6c453", 4) + R_(-18, -20, 36, 8, BARK, 3) + R_(-18, 18, 36, 8, BARK, 3) + L_("M-8 -20 q8 -14 16 0") + f'<circle cx="0" cy="2" r="26" fill="#f6c453" opacity=".18"/>',
    "fire": P("M-24 22 l48 -10 M-24 12 l48 10", "none", 7) + P("M0 -26 q20 18 10 34 q-10 8 -20 0 q-10 -16 10 -34 Z", "#f28c38") + P("M0 -4 q8 8 4 14 q-4 4 -8 0 q-4 -6 4 -14 Z", "#f6c453", 2),
    "bouquet": P("M-10 6 l10 26 l10 -26 Z", "#8cc06e") + "".join(C_(x, y, 9, c, 3) + C_(x, y, 3, GOLD, 0) for x, y, c in [(-14, -6, "#ef6b7a"), (0, -16, "#f2a2a0"), (14, -6, "#b48fd8"), (0, 2, "#fff6c8")]),
    "frame": R_(-26, -24, 52, 48, "#d9b07a", 4) + R_(-18, -16, 36, 32, "#f3ead8", 2, 2.5) + P("M-11 14 q-2 -22 11 -22 q13 0 11 22 Z", "#8fdcb9", 2.5) + C_(-4, 3, 1.8, O, 0) + C_(4, 3, 1.8, O, 0) + L_("M-3 8 q3 3 6 0", O, 2),
    "drum": E_(0, -12, 26, 9, CREAM) + P("M-26 -12 v24 q26 14 52 0 v-24", RED) + L_("M-26 -12 l12 30 l14 -26 l14 26 l12 -30", CREAM, 3) + L_("M16 -26 l16 -16 M24 -22 l18 -10", BARK, 4),
    "mask": P("M-28 -20 q14 6 26 0 q2 24 -12 30 q-16 -4 -14 -30 Z", GOLD) + P("M2 -16 q14 6 26 0 q2 24 -12 30 q-16 -4 -14 -30 Z", SKY) + L_("M-20 -6 h4 M-10 -6 h4 M-20 6 q5 -4 10 0 M10 -2 h4 M20 -2 h4 M10 14 q5 4 10 0", O, 3),
    "scroll": R_(-18, -24, 36, 48, "#fff0c8", 2) + E_(0, -24, 22, 6, "#e9d5a8", 3) + E_(0, 24, 22, 6, "#e9d5a8", 3) + L_("M-10 -12 h20 M-10 -4 h20 M-10 4 h14 M-10 12 h18", "#c9b78a", 2.5),
    "bell": P("M-20 14 q2 -30 20 -32 q18 2 20 32 Z", GOLD) + R_(-24, 12, 48, 8, "#d99a1f", 4, 3) + C_(0, 24, 5, BARK, 3) + L_("M-28 -12 q-6 8 0 16 M28 -12 q6 8 0 16", O, 3),
    "sock": P("M-10 -28 h22 v30 q12 4 12 16 q0 12 -14 12 h-12 q-16 0 -14 -14 Z", "#7fb26a") + L_("M-10 -20 h22 M-10 -12 h22", CREAM, 4),
    "lemon": P("M-26 2 q0 -22 26 -24 q26 2 26 24 q0 20 -26 22 q-26 -2 -26 -22 Z", "#f6d84a") + L_("M-26 2 l-6 0 M26 2 l6 0") + C_(-8, -8, 3, "#fff6c8", 0),
    "box": P("M-28 -10 l28 -12 l28 12 v32 l-28 12 l-28 -12 Z", "#d9b07a") + L_("M-28 -10 l28 12 l28 -12 M0 2 v32") + L_("M-14 -16 l28 12", "#c79a5e", 5),
    "ticket": P("M-30 -16 h60 v10 q-8 6 0 12 v10 h-60 v-10 q8 -6 0 -12 Z", "#f2a541") + L_("M-12 -16 v32", O, 2.5) + T_(8, 5, "ADMIT", 9),
    "cake": R_(-26, -4, 52, 28, "#f2a2a0", 4) + P("M-26 -4 q6 8 13 0 q6 8 13 0 q6 8 13 0 q6 8 13 0 v-6 h-52 Z", CREAM, 3) + R_(-3, -26, 6, 18, "#4a8fc0", 2, 2.5) + P("M0 -36 q5 5 0 10 q-5 -5 0 -10 Z", GOLD, 2),
    "loaf": P("M-28 14 q-4 -34 28 -34 q32 0 28 34 Z", "#d9963e") + L_("M-12 -12 l-6 10 M0 -14 l-6 10 M12 -12 l-6 10", "#a8682a", 3),
    "calendar": R_(-26, -22, 52, 48, CREAM, 4) + R_(-26, -22, 52, 14, RED, 4) + L_("M-14 -28 v10 M14 -28 v10", O, 4) + "".join(C_(x, y, 3, "#c9b78a", 0) for x in (-14, 0, 14) for y in (2, 14)) + C_(0, 14, 7, "none", 3),
    "laptop": R_(-26, -24, 52, 34, "#5c6670", 4) + R_(-21, -19, 42, 24, SKY, 2, 2.5) + P("M-34 12 h68 l-6 10 h-56 Z", "#8e989f"),
    "bubble": P("M-28 -22 h56 q6 0 6 6 v24 q0 6 -6 6 h-30 l-12 12 v-12 h-14 q-6 0 -6 -6 v-24 q0 -6 6 -6 Z", CREAM),
    "noteR": '<g>' + L_("M0 0 v-22 l14 -5 v22", O, 4) + '<ellipse cx="-4" cy="1" rx="6" ry="4.5" fill="#4f3861"/><ellipse cx="10" cy="-4" rx="6" ry="4.5" fill="#4f3861"/></g>',
    "pinecone": R_(-3, 8, 6, 30, BARK, 3, 3) + E_(0, -4, 12, 16, BARK) + L_("M-8 -10 l8 4 M-6 -2 l8 4 M-4 6 l8 4", "#6b4426", 3),
    "ring": C_(0, 0, 14, "none", 6) + C_(0, 0, 14, "none", 0),
    "laurel": L_("M-20 20 q-14 -24 4 -40 M20 20 q14 -24 -4 -40", "#4f7a52", 4) + "".join(E_(x, y, 6, 3.5, "#8cc06e", 2) for x, y in [(-22, 6), (-24, -8), (-18, -20), (22, 6), (24, -8), (18, -20)]),
    "quest": T_(0, 12, "?", 40, "#4a8fc0"),
    "bang": T_(0, 12, "!", 40, RED),
    "zzz": T_(-6, 6, "z", 18, "#7c8fa6") + T_(6, -6, "z", 24, "#7c8fa6") + T_(20, -20, "Z", 30, "#7c8fa6"),
    "sparkle": P("M0 -18 Q0 0 18 0 Q0 0 0 18 Q0 0 -18 0 Q0 0 0 -18 Z", "#fff6c8", 2.5),
    "noodles": P("M-30 -4 h60 q-4 28 -30 28 q-26 0 -30 -28 Z", "#f2f2f2") + L_("M-20 -6 q6 -12 12 0 q6 -12 12 0 q6 -12 12 0", "#f6d48a", 4) + C_(14, -6, 6, "#f28c38", 2.5) + L_("M10 -8 l18 -30 M16 -6 l20 -26", BARK, 4),
    "flag": L_("M-12 30 v-60", BARK, 5) + P("M-12 -30 h34 l-8 10 l8 10 h-34 Z", RED),
    "toast": R_(-24, -20, 48, 40, "#e7b66a", 10) + R_(-18, -14, 36, 28, "#f6dca4", 7, 3),
    "dice": R_(-18, -18, 36, 36, CREAM, 7) + "".join(C_(x, y, 3.5, O, 0) for x, y in [(-8, -8), (0, 0), (8, 8)]),
    "glasses": C_(-12, 0, 10, "none", 4) + C_(12, 0, 10, "none", 4) + L_("M-2 0 h4"),
    "hourglass": P("M-14 -24 h28 l-12 24 l12 24 h-28 l12 -24 Z", "#cfe7f2") + P("M-8 16 h16 l-8 -10 Z", GOLD, 0) + R_(-18, -28, 36, 6, BARK, 2, 3) + R_(-18, 22, 36, 6, BARK, 2, 3),
    "suitcase": R_(-28, -14, 56, 38, "#4a8fc0", 6) + R_(-10, -24, 20, 12, "none", 4) + L_("M-14 -14 v38 M14 -14 v38", "#2f6a96", 4),
    "rope": L_("M-30 0 q10 -14 20 0 q10 14 20 0 q10 -14 20 0", "#d9b07a", 6),
}


INK = O
W = "#fffaf4"
MINT, BUTTER, LAV, BLUSH, BLUE, PEACH = "#9fe3c4", "#ffd97a", "#c9b3f7", "#ffb3c1", "#a5d4f5", "#ffbf94"
dot = lambda x, y, r, c: C_(x, y, r, c, 0)
def many(f, pts): return "".join(f(*p) for p in pts)

PROPS.update({
    "candle": R_(-4, -10, 8, 24, CREAM, 2, 3) + P("M0 -24 q7 8 0 14 q-7 -6 0 -14 Z", "#f6c453", 2),
    "dots": many(lambda x: dot(x, 0, 3.5, O), [(-10,), (0,), (10,)]),
    "mic": R_(-9, -28, 18, 32, "#8e989f", 9) + L_("M-16 -8 q0 20 16 20 q16 0 16 -20 M0 12 v12 M-10 24 h20"),
    "voice": R_(-34, -15, 68, 30, W, 15) + P("M-24 -8 l12 8 l-12 8 Z", RED, 2.5) + L_("M-4 -4 v8 M4 -9 v18 M12 -5 v10 M20 -8 v16 M27 -3 v6", O, 3.5),
    "car": P("M-40 12 v-14 q0 -6 8 -7 l8 -1 l10 -16 h26 l12 16 q16 0 16 12 v10 Z", RED) + P("M-9 -10 l7 -11 h8 v11 Z M11 -10 v-11 h4 l8 11 Z", SKY, 3) + C_(-20, 13, 9, "#5c6670") + C_(22, 13, 9, "#5c6670"),
    "taco": P("M-30 14 q0 -34 30 -34 q30 0 30 34 Z", GOLD) + many(lambda x, y, c: C_(x, y, 7, c, 3), [(-20, -12, LEAF), (-7, -21, RED), (8, -21, LEAF), (21, -12, RED)]) + P("M-30 14 q4 -26 30 -26 q26 0 30 26 Z", "#f6c453"),
    "basket": P("M-28 -4 h56 l-6 28 h-44 Z", "#d9a765") + L_("M-24 6 h48 M-22 15 h44", "#a8743c", 3) + L_("M-20 -4 q20 -40 40 0", O, 5) + P("M-28 -4 h30 l-8 14 Z", RED, 3),
    "pancakes": E_(0, 20, 32, 7, W) + E_(0, 13, 25, 8, "#d9963e") + E_(0, 4, 25, 8, "#e7b66a") + E_(0, -5, 25, 8, "#d9963e") + P("M-8 -14 h14 v8 h-14 Z", "#fff0a8", 3) + L_("M14 -6 q8 6 6 16", "#a8682a", 5),
    "croissant": P("M-32 12 q0 -32 32 -32 q32 0 32 32 q-8 6 -14 -2 q-4 -10 -18 -10 q-14 0 -18 10 q-6 8 -14 2 Z", "#e7a24e") + L_("M-18 -12 l6 12 M0 -20 v18 M18 -12 l-6 12", "#a8682a", 3),
    "bed": R_(-40, -24, 8, 46, BARK, 3) + R_(-36, -2, 74, 18, LAV, 5) + R_(-32, -12, 22, 14, W, 6) + L_("M34 16 v8"),
    "strip": R_(-14, -34, 28, 68, "#5b4870", 3) + many(lambda y, c: R_(-9, y, 18, 16, c, 2, 2) + dot(-3, y + 7, 1.8, O) + dot(4, y + 7, 1.8, O) + L_(f"M-3 {y+11} q3 3 6 0", O, 1.8), [(-29, BLUSH), (-8, MINT), (13, BUTTER)]),
    "dog": P("M-22 -14 q-12 0 -10 20 q6 8 12 0 Z M22 -14 q12 0 10 20 q-6 8 -12 0 Z", "#a87a4a") + P("M-22 -8 q0 -20 22 -20 q22 0 22 20 v12 q0 20 -22 20 q-22 0 -22 -20 Z", "#f3dcb2") + dot(-9, -4, 3.5, O) + dot(9, -4, 3.5, O) + E_(0, 5, 6, 4, O, 0) + L_("M0 9 q-5 7 -9 2 M0 9 q5 7 9 2", O, 3),
    "laundry": P("M-28 -4 h56 l-5 30 h-46 Z", BLUE) + L_("M-14 4 l2 16 M0 4 v16 M14 4 l-2 16", W, 4) + P("M-24 -4 q0 -16 14 -14 q4 -12 16 -4 q16 -4 16 18 Z", BLUSH) + L_("M-8 -16 q4 6 2 12", O, 2.5),
    "list": R_(-22, -28, 44, 56, W, 4) + many(lambda y: L_(f"M-15 {y} l4 4 l6 -8", "#4f9a5a", 3.5) + L_(f"M2 {y} h13", "#b9a9c6", 3.5), [(-14,), (0,), (14,)]),
    "video": R_(-38, -26, 76, 52, "#5b4870", 7) + R_(-32, -20, 64, 40, BLUE, 3, 2.5) + P("M-7 -11 l18 11 l-18 11 Z", W, 3),
    "house": P("M-24 -4 v28 h48 v-28 Z", W) + P("M-32 -2 L0 -30 L32 -2 Z", RED) + R_(-6, 6, 13, 18, BARK, 2, 3) + R_(-19, 3, 9, 9, BUTTER, 1, 2.5),
    "bench": R_(-40, -18, 80, 8, BARK, 3, 3) + R_(-40, -6, 80, 8, BARK, 3, 3) + R_(-44, 6, 88, 8, "#b5874f", 3, 3) + L_("M-32 -18 v42 M32 -18 v42", O, 5),
    "icecream": P("M-14 -2 h28 L0 34 Z", "#e7b66a") + L_("M-7 3 l10 14 M7 3 l-9 14", "#a8682a", 2.5) + C_(-9, -10, 12, BLUSH) + C_(9, -10, 12, MINT) + C_(0, -23, 12, W) + C_(0, -36, 4, RED, 3),
    "boat": P("M-34 4 h68 l-14 20 h-40 Z", W) + P("M0 4 V-30 L24 4 Z", BUTTER) + P("M0 4 V-24 L-18 4 Z", BLUSH) ,
    "waves": L_("M-60 0 q10 -10 20 0 q10 10 20 0 q10 -10 20 0 q10 10 20 0 q10 -10 20 0 q10 10 20 0", "#5b9fd0", 5),
    "bag": P("M-20 -10 h40 l4 36 h-48 Z", BUTTER) + L_("M-10 -10 q0 -16 10 -16 q10 0 10 16"),
    "groceries": P("M-22 -6 h44 l-3 34 h-38 Z", "#d9a765") + P("M-14 -6 q-6 -18 4 -24 q8 8 4 24 Z", "#8cc06e", 3) + R_(2, -26, 10, 20, "#e7b66a", 5, 3) ,
    "record": C_(0, 0, 26, "#5b4870") + C_(0, 0, 17, "none", 1.5) + C_(0, 0, 9, BLUSH, 3) + dot(0, 0, 2.5, O),
    "clock": C_(0, 0, 24, W) + L_("M0 -14 V0 L10 6", O, 4) + L_("M-18 -24 l-8 6 M18 -24 l8 6", RED, 6),
    "fort": P("M-60 26 Q-56 -16 -34 -22 Q0 -12 34 -22 Q56 -16 60 26 Z", LAV) + P("M-20 26 Q-18 -6 0 -8 Q18 -6 20 26 Z", "#5b4870") + many(lambda x, y: star(x, y, 7, BUTTER), [(-38, 2), (38, 2), (-32, 16), (34, 17)]),
    "blocks": R_(-14, 8, 28, 16, RED, 2, 3) + R_(-11, -8, 24, 16, BUTTER, 2, 3) + R_(-13, -24, 22, 16, MINT, 2, 3) + R_(-7, -38, 16, 14, BLUE, 2, 3),
    "fruit": E_(0, 14, 36, 13, W) + C_(-13, 6, 8, "#f28c38", 3) + C_(13, 6, 8, "#f28c38", 3) + dot(-13, 6, 2.5, O) + dot(13, 6, 2.5, O) + P("M-16 18 q16 14 32 0 q-16 5 -32 0 Z", GOLD, 2.5),
    "watermelon": P("M-34 -10 h68 q-4 36 -34 36 q-30 0 -34 -36 Z", LEAF) + P("M-27 -10 h54 q-4 28 -27 28 q-23 0 -27 -28 Z", RED, 2.5) + many(lambda x, y: E_(x, y, 2, 3.2, O, 0), [(-12, -2), (0, 6), (12, -2)]),
    "shades": P("M-30 -8 h26 q0 18 -13 18 q-13 0 -13 -18 Z M4 -8 h26 q0 18 -13 18 q-13 0 -13 -18 Z", "#5b4870") + L_("M-4 -6 h8"),
    "shirt": P("M-14 -24 q14 10 28 0 l18 12 l-9 14 l-7 -4 v28 h-32 v-28 l-7 4 l-9 -14 Z", BLUSH) + L_("M-10 6 h20", W, 4),
    "plant": P("M-14 8 h28 l-4 20 h-20 Z", RED) + P("M0 8 q-24 -8 -20 -30 q20 4 20 30 Z M0 8 q24 -8 20 -30 q-20 4 -20 30 Z", "#8cc06e") + P("M0 8 q-10 -22 0 -40 q10 18 0 40 Z", "#6f9551"),
    "drawer": R_(-30, -20, 60, 44, "#d9a765", 4) + L_("M-30 2 h60") + C_(0, -8, 3.5, GOLD, 2.5) + C_(0, 14, 3.5, GOLD, 2.5),
    "statue": R_(-20, 12, 40, 14, "#b9b3c4", 2) + P("M-8 12 l-3 -22 l-13 -14 l5 -5 l12 10 h14 l12 -10 l5 5 l-13 14 l-3 22 Z", "#d8d3e2") + C_(0, -28, 9, "#d8d3e2"),
    "lamp": L_("M-14 24 h28 M0 24 v-26", O, 5) + P("M-12 -28 h24 l8 26 h-40 Z", BUTTER),
    "leaf": P("M-20 18 Q-26 -20 22 -24 Q24 20 -20 18 Z", "#8cc06e") + L_("M-24 24 L10 -12"),
    "lights": L_("M-50 -14 Q0 14 50 -14", O, 2.5) + many(lambda x, y, c: C_(x, y, 7, c, 2.5), [(-34, -1, RED), (0, 7, GOLD), (34, -1, BLUE)]),
    "swatch": many(lambda x, y, r: C_(x, y, r, "#f28c38", 3.5), [(-22, 6, 11), (0, -12, 13), (22, 8, 10)]),
    "strangething": P("M-14 24 h28 l-4 -10 h-20 Z", BARK) + P("M-12 14 q-12 -14 0 -24 q-2 -16 12 -18 q14 2 12 18 q12 10 0 24 Z", LAV) + C_(0, -10, 9, W, 3) + dot(0, -10, 4, O) + L_("M-10 -26 l-8 -10 M10 -26 l8 -10"),
    "pillow": P("M-26 -14 q26 6 52 0 q-6 14 0 28 q-26 -6 -52 0 q6 -14 0 -28 Z", BLUSH),
    "globe": C_(0, -4, 22, BLUE) + P("M-14 -14 q10 -8 16 0 q2 10 -8 10 q-10 2 -8 -10 Z M4 4 q12 -4 12 4 q-4 10 -10 6 Z", "#8cc06e", 2) + L_("M-14 26 h28 M0 18 v8"),
    "earlook": R_(-26, -18, 52, 36, W, 4) + L_("M-14 -4 h28 M-14 6 h18", "#b9a9c6", 3.5) + L_("M-26 -18 l26 20 l26 -20", O, 3),
    "footprints": many(lambda x, y: E_(x, y, 5, 8, "#fff6c8", 2.5), [(-24, 10), (-8, -4), (8, 10), (24, -4)]),
    "moon": P("M8 -26 A26 26 0 1 0 24 14 A22 22 0 1 1 8 -26 Z", "#fff0a8"),
    "speech": PROPS["bubble"] + PROPS["heart"].replace('d="M0 18', 'transform="translate(0 -4) scale(.6)" d="M0 18'),
})

def prop(name, x, y, s=1.0, rot=0):
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({s})">{PROPS[name]}</g>'

# ---------- the friends: soft doodle blobs, no game mascots ----------
FRIENDS = {
    "pink": ("#ffa9bb", "M-31 34 Q-38 -34 0 -36 Q38 -34 31 34 Q0 44 -31 34 Z", "sprout"),
    "mint": ("#8fdcb9", "M-27 35 Q-32 -46 0 -46 Q32 -46 27 35 Q0 43 -27 35 Z", "tuft"),
    "butter": ("#ffd46b", "M-35 32 Q-42 -28 0 -29 Q42 -28 35 32 Q0 45 -35 32 Z", "bow"),
    "lav": ("#bda4f2", "M-28 35 Q-36 -14 -22 -34 Q0 -46 22 -34 Q36 -14 28 35 Q0 43 -28 35 Z", "ears"),
    "sky": ("#93c9f2", "M-32 34 Q-34 -36 0 -38 Q34 -36 32 34 Q0 42 -32 34 Z", "beanie"),
    "peach": ("#ffb184", "M-30 35 Q-40 -30 0 -40 Q40 -30 30 35 Q0 43 -30 35 Z", "curl"),
}
def friend(kind, x, y, s=1.0, face="happy", flip=False, arms="out"):
    fill, body, top = FRIENDS[kind]
    t = {"sprout": L_("M0 -36 q0 -8 2 -12", "#4f7a52", 4) + P("M2 -46 q-14 0 -14 -11 q13 0 14 11 Z M2 -46 q14 0 15 -12 q-14 0 -15 12 Z", "#8cc06e", 3),
         "tuft": L_("M-6 -46 q-2 -8 -8 -10 M0 -46 v-13 M6 -46 q2 -8 8 -10"),
         "bow": P("M0 -30 l-16 -9 v18 Z M0 -30 l16 -9 v18 Z", "#ef6b7a", 3) + C_(0, -30, 4, "#ef6b7a", 3),
         "ears": P("M-22 -32 q-8 -20 2 -24 q10 6 10 18 Z M22 -32 q8 -20 -2 -24 q-10 6 -10 18 Z", fill),
         "beanie": P("M-28 -18 q0 -30 28 -30 q28 0 28 30 q-28 -8 -56 0 Z", "#ef6b7a") + C_(0, -49, 6, W, 3),
         "curl": L_("M0 -40 q-2 -14 8 -14 q8 1 5 8 q-3 4 -6 1")}[top]
    limbs = L_("M-13 37 v9 h-6 M13 37 v9 h6", O, 5)
    if arms == "up": limbs += L_("M-29 4 q-14 -6 -15 -22 M29 4 q14 -6 15 -22", O, 5)
    else: limbs += L_("M-30 8 q-11 3 -14 12 M30 8 q11 3 14 12", O, 5)
    y0 = -4
    eye = lambda ex: dot(ex, y0, 5, O) + dot(ex + 1.7, y0 - 1.8, 1.7, "#fff")
    if face == "sleep": e = L_(f"M-17 {y0} q5 5 10 0 M7 {y0} q5 5 10 0", O, 3.5)
    elif face in ("joy", "sing"): e = L_(f"M-17 {y0+3} q5 -8 10 0 M7 {y0+3} q5 -8 10 0", O, 3.5)
    elif face == "wow": e = many(lambda ex: C_(ex, y0, 6.5, "#fff", 3) + dot(ex, y0, 2.8, O), [(-12,), (12,)])
    elif face == "sly": e = eye(-12) + eye(12) + L_(f"M-19 {y0-9} l12 3 M19 {y0-12} l-12 2", O, 3)
    else: e = eye(-12) + eye(12)
    m = {"sing": E_(0, 13, 6, 8, "#8a3550", 3), "wow": E_(0, 13, 4.5, 6, "#8a3550", 3), "joy": P("M-9 7 h18 q-2 11 -9 11 q-7 0 -9 -11 Z", "#8a3550", 3),
         "sly": L_("M-6 11 q7 5 12 -2", O, 3.2), "sleep": L_("M-4 11 q4 3 8 0", O, 3.2)}.get(face, L_("M-7 9 q7 8 14 0", O, 3.2))
    cheeks = f'<ellipse cx="-20" cy="9" rx="5" ry="3.2" fill="#ef6b7a" opacity=".45"/><ellipse cx="20" cy="9" rx="5" ry="3.2" fill="#ef6b7a" opacity=".45"/>'
    behind = t if top == "ears" else ""
    front = "" if top == "ears" else t
    inner = limbs + behind + P(body, fill) + f'<ellipse cx="0" cy="24" rx="15" ry="11" fill="#fff" opacity=".35"/>' + cheeks + e + m + front
    return f'<g transform="translate({x} {y}) scale({-s if flip else s} {s})">{inner}</g>'

# ---------- places ----------
H = 186
def grad(a, b, i="g"):
    return (f'<defs><linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient></defs>'
            f'<rect width="300" height="{H}" fill="url(#{i})"/>')
def tree(x, y, s=1): return f'<g transform="translate({x} {y}) scale({s})">' + R_(-5, -22, 10, 26, BARK, 2) + P("M-24 -24 q-10 -20 10 -26 q4 -20 20 -12 q18 0 14 18 q14 12 -2 22 q-24 8 -42 -2 Z", "#86c78e") + '</g>'
def ground(c, y=138): return P(f"M-6 {y+4} Q90 {y-8} 170 {y+2} T306 {y-2} V200 H-6 Z", c)
def room(wall, floor, stripe):
    return (f'<rect width="300" height="{H}" fill="{wall}"/>' + "".join(f'<path d="M{x} 0 V138" stroke="{stripe}" stroke-width="9"/>' for x in range(12, 300, 30))
            + f'<rect x="-5" y="138" width="310" height="60" fill="{floor}" stroke="{O}" stroke-width="4"/>')
def place(k):
    if k == "park": return grad("#bfe6fb", "#effaff") + prop("cloud", 60, 32, .7) + prop("cloud", 236, 26, .55) + tree(22, 144, .95) + tree(282, 142, .8) + ground("#a9dca0")
    if k == "sunset": return grad("#ff9f8c", "#ffe3a8") + f'<circle cx="150" cy="112" r="40" fill="#ffe89a"/>' + ground("#8fc49a")
    if k == "night": return grad("#3a2f66", "#7a68b5") + many(lambda x, y, r: star(x, y, r), [(28, 24, 6), (82, 44, 4), (128, 18, 5), (190, 40, 4), (276, 74, 5)]) + prop("moon", 256, 34, .7) + ground("#5d8f7b")
    if k == "room": return room("#fde3c8", "#e0a878", "#fbd8b6") + E_(150, 164, 104, 13, "#f7a6b2", 3)
    if k == "cozy": return room("#dccff8", "#a98bcf", "#d2c2f3") + E_(150, 164, 104, 13, "#ffe3a0", 3)
    if k == "kitchen": return room("#d3f1e3", "#f3c98b", "#c5eadb") + R_(14, 12, 56, 30, "#fffaf4", 4, 3) + L_("M42 12 v30", O, 3)
    if k == "city":
        b = "".join(R_(x, y, w, 150 - y, c, 2, 3) + "".join(f'<rect x="{wx}" y="{wy}" width="6" height="8" fill="#fff3bf"/>' for wx in range(x + 8, x + w - 8, 14) for wy in range(y + 10, 128, 18)) for x, y, w, c in [(-6, 50, 48, "#c9b3f7"), (46, 78, 40, "#ffb3c1"), (214, 66, 42, "#9fd3e8"), (258, 40, 50, "#ffcf8f")])
        return grad("#cfeafd", "#fff4e0") + b + f'<rect x="-5" y="138" width="310" height="60" fill="#b9b3c4" stroke="{O}" stroke-width="4"/>' + '<path d="M0 170 H300" stroke="#fff" stroke-width="4" stroke-dasharray="20 14"/>'
    if k == "pop": return f'<rect width="300" height="{H}" fill="#ffe08a"/>' + "".join(f'<path d="M150 100 L{150+300*math.cos(a/9*math.pi):.0f} {100+300*math.sin(a/9*math.pi):.0f} L{150+300*math.cos((a+.5)/9*math.pi*1):.0f} {100+300*math.sin((a+.5)/9*math.pi):.0f} Z" fill="#ffd05c"/>' for a in range(18)) + ground("#ffb184")
    if k == "stage": return f'<rect width="300" height="{H}" fill="#5b4870"/>' + '<path d="M150 -20 L60 150 H240 Z" fill="#fff" opacity=".16"/>' + P("M-6 -6 H52 Q46 70 20 150 H-6 Z M306 -6 H248 Q254 70 280 150 H306 Z", "#ef6b7a") + f'<rect x="-5" y="142" width="310" height="60" fill="#c98a52" stroke="{O}" stroke-width="4"/>'
    raise KeyError(k)

def call(left, right, lp, rp, faces, mid=None):
    """Two friends apart, each on their own screen."""
    o = f'<rect width="300" height="{H}" fill="#e9e0fb"/>' + "".join(dot(x, y, 2.5, "#d5c6f5") for x in range(10, 300, 22) for y in range(10, H, 22))
    for i, (who, x, c, p) in enumerate(((left, 78, "#cdeefb", lp), (right, 222, "#ffe6c4", rp))):
        o += (f'<clipPath id="c{i}"><rect x="{x-62}" y="22" width="124" height="142" rx="12"/></clipPath>' + R_(x - 62, 22, 124, 142, c, 12)
              + f'<g clip-path="url(#c{i})">' + friend(who, x, 108, .95, faces[i], flip=bool(i)) + (prop(p, x + (30 if i == 0 else -30), 134, .72, 6 if i == 0 else -6) if p else "") + '</g>' + R_(x - 62, 22, 124, 142, "none", 12))
    if mid: o += C_(150, 60, 23, W) + prop(mid, 150, 60, .55)
    return o

KINDS = list(FRIENDS)
def scene(n, spec):
    kind, where, items, *rest = spec
    faces = (rest[0] if rest else "happy joy").split()
    arms = "up" if faces[0] in ("joy", "wow", "sing") else "out"
    a, b = KINDS[n % 6], KINDS[(n * 5 + 2 + n // 6) % 6]
    if a == b: b = KINDS[(KINDS.index(a) + 2) % 6]
    items = items.split()
    if kind == "call":
        body = call(a, b, items[0] if items[0] != "-" else None, items[1] if items[1] != "-" else None, faces, items[2] if len(items) > 2 else None)
    elif kind == "solo":
        body = place(where) + friend(a, 82, 112, 1.12, faces[0], arms=arms) + prop(items[0], 202, 114, 1.4)
        spots = [(258, 60, .75, 8), (150, 40, .65, -8)]
        body += "".join(prop(p, *s) for p, s in zip(items[1:], spots))
    else:
        body = place(where) + friend(a, 58, 112, 1.05, faces[0], arms=arms) + friend(b, 242, 112, 1.05, faces[-1], flip=True) + prop(items[0], 150, 122, 1.22)
        spots = [(150, 48, .8, 0), (102, 34, .5, -10)]
        body += "".join(prop(p, *s) for p, s in zip(items[1:], spots))
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 {H}">{body}</svg>'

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
PROPS["star2"] = P("M0 -24 L7 -8 L24 -6 L11 6 L15 23 L0 14 L-15 23 L-11 6 L-24 -6 L-7 -8 Z", GOLD)

if __name__ == "__main__":
    out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
    assert sorted(SCENES) == list(range(1, 151))
    for n, spec in SCENES.items(): (out / f"scene-{n}.svg").write_text(scene(n, spec))
    print("Wrote", len(SCENES), "scenes")
