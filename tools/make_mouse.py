#!/usr/bin/env python3
"""Draw the gaming mouse picture used in the panel, as white masks the addon tints.

Usage: python3 tools/make_mouse.py
Writes media/mouse/<piece>.tga (128x256 each). Every piece covers the whole mouse, so all pieces line up
when they are put on the same frame; the addon crops them with TEXCOORD and flips them for left-handed mode.
Also prints the Lua hit boxes (frame pixels) for Panel.lua's MOUSE_BOXES.
Shapes match art/mockups/mouse-keys-preview.png (right-handed: thumb buttons on the left).
"""
import os

from PIL import Image, ImageChops, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "media", "mouse")

TEX_W, TEX_H = 128, 256      # texture size (power of two)
X0, X1, Y0, Y1 = 4.8, 115.2, -4, 180  # logical area drawn (the mouse, with a small margin); aspect 0.6
PX = 1.15                    # texture pixels per logical unit: 110 x 184 -> 127 x 212
SS = 4                       # supersampling for smooth edges
EDGE_W = 1.3                 # outline width, logical units
FRAME_W, FRAME_H = 90, 150   # size of the mouse frame in the game (MOUSE_W, MOUSE_H)

XS = 0.84  # the mouse is squeezed sideways around x = 60 (a slimmer mouse)


def sq(pts):
    return [(60 + (x - 60) * XS, y) for x, y in pts]


def catmull(pts, n=20):
    out, L = [], len(pts)
    for i in range(L):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % L], pts[(i + 2) % L]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2
                                    + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in (0, 1)))
    return out


BODY = sq(catmull([(60, 2), (92, 8), (108, 30), (112, 70), (116, 112), (112, 150), (92, 172), (60, 176), (28, 172),
                   (10, 154), (2, 126), (0, 100), (6, 86), (10, 66), (12, 30), (28, 8)], 24))
LEFT = sq(catmull([(54, 2), (34, 5), (18, 18), (12, 40), (11, 62), (14, 74), (34, 78), (54, 72)], 14))
RIGHT = [(120 - x, y) for x, y in LEFT]
B5 = sq([(3, 84), (13, 80), (15, 100), (5, 102)])   # forward thumb button (higher)
B4 = sq([(1, 107), (14, 103), (16, 124), (3, 127)])  # back thumb button (lower)


def rrect(x, y, w, h, r, n=6):
    """Rounded rectangle as a polygon."""
    import math
    pts = []
    for cx, cy, a0 in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


CHANNEL = rrect(55, 10, 10, 62, 5)
WHEEL = rrect(56.5, 20, 7, 26, 3.5)


def to_px(pts):
    return [((x - X0) * PX * SS, (y - Y0) * PX * SS) for x, y in pts]


def canvas():
    return Image.new("L", (TEX_W * SS, TEX_H * SS), 0)


def fill(pts):
    im = canvas()
    ImageDraw.Draw(im).polygon(to_px(pts), fill=255)
    return im


def edge(pts):
    im = canvas()
    P = to_px(pts)
    ImageDraw.Draw(im).line(P + [P[0]], fill=255, width=int(EDGE_W * PX * SS), joint="curve")
    return im


def lines(segs, width):
    im = canvas()
    d = ImageDraw.Draw(im)
    for a, b in segs:
        d.line(to_px([a, b]), fill=255, width=int(width * PX * SS))
    return im


def save(name, mask):
    mask = mask.resize((TEX_W, TEX_H), Image.LANCZOS)
    white = Image.new("RGBA", (TEX_W, TEX_H), (255, 255, 255, 0))
    white.putalpha(mask)
    white.save(os.path.join(OUT, name + ".tga"))


def box(pts):
    """Hit box in frame pixels: x, y (from top left), w, h."""
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    k = FRAME_H / (Y1 - Y0)
    return (round((min(xs) - X0) * k), round((min(ys) - Y0) * k),
            round((max(xs) - min(xs)) * k), round((max(ys) - min(ys)) * k))


def main():
    os.makedirs(OUT, exist_ok=True)
    save("body", fill(BODY))
    save("body_edge", edge(BODY))
    save("channel", fill(CHANNEL))
    for name, pts in (("left", LEFT), ("right", RIGHT), ("wheel", WHEEL), ("b4", B4), ("b5", B5)):
        save(name, fill(pts))
        save(name + "_edge", edge(pts))
    # Decoration: DPI button under the wheel, wheel ridges, thumb rest line, back strip.
    deco = ImageChops.lighter(edge(rrect(57, 52, 6, 10, 2)),
                              lines([((57.5, 23 + k * 5), (62.5, 23 + k * 5)) for k in range(5)]
                                    + [(sq([(6, 134)])[0], sq([(30, 160)])[0]), ((44, 168), (76, 168))], 1))
    save("deco", deco)
    print("TEXCOORD right, bottom = %.4f, %.4f" % ((X1 - X0) * PX / TEX_W, (Y1 - Y0) * PX / TEX_H))
    print("frame aspect check: %.3f vs %.3f" % ((X1 - X0) / (Y1 - Y0), FRAME_W / FRAME_H))
    print("MOUSE_BOXES = {")
    for slot, pts in (("L", LEFT), ("R", RIGHT), ("WHEEL", CHANNEL), ("B4", B4), ("B5", B5)):
        print("    %s = { %d, %d, %d, %d }," % ((slot,) + box(pts)))
    print("}")


if __name__ == "__main__":
    main()
