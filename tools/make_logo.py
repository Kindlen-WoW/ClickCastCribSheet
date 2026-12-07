#!/usr/bin/env python3
"""Draw the Click Cast Crib Sheet logo: "C³S" (C to the power of 3, then S) in gold on deep blue.

Usage: python3 tools/make_logo.py [out_dir]
Writes logo.png (400x400) and logo-1024.png into out_dir (default: art/).
Also writes the in-game textures media/icon.tga (square, addon list) and media/minimap.tga (round, minimap button).
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

S = 2048  # work size; downscaled at the end for smooth edges
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"

BG_LIGHT = (40, 90, 150)
BG_DARK = (6, 14, 34)
GOLD_TOP = (255, 236, 150)
GOLD_BOTTOM = (196, 120, 20)
EXTRUDE = (90, 52, 8)
OUTLINE = (20, 10, 0)


def background():
    img = Image.new("RGB", (S, S), BG_DARK)
    px = img.load()
    cx, cy, r = S / 2, S * 0.40, S * 0.78
    for y in range(S):
        for x in range(S):
            t = min(1.0, math.hypot(x - cx, y - cy) / r) ** 1.3
            px[x, y] = tuple(int(BG_LIGHT[i] * (1 - t) + BG_DARK[i] * t) for i in range(3))
    return img.convert("RGBA")


def text_mask():
    """White C, small raised 3, S on black, centred."""
    big = ImageFont.truetype(FONT, int(S * 0.42))
    small = ImageFont.truetype(FONT, int(S * 0.21))
    gap = int(S * 0.01)
    parts = [("C", big, 0), ("3", small, -int(S * 0.15)), ("S", big, 0)]
    widths = [ImageDraw.Draw(Image.new("L", (1, 1))).textbbox((0, 0), t, font=f, anchor="ls") for t, f, _ in parts]
    total = sum(b[2] - b[0] for b in widths) + gap * 2
    mask = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(mask)
    x = (S - total) / 2
    base = S * 0.71
    for (t, f, lift), b in zip(parts, widths):
        d.text((x - b[0], base + lift), t, font=f, fill=255, anchor="ls")
        x += b[2] - b[0] + gap
    # Centre the ink (the extrusion adds a little down-right, so nudge up-left)
    l, t, r, btm = mask.getbbox()
    return ImageChops.offset(mask, int((S - (l + r)) / 2) - 16, int((S - (t + btm)) / 2) - 16)


def gradient(top, bottom, box):
    y0, y1 = box[1], box[3]
    g = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(g)
    for y in range(S):
        t = min(1, max(0, (y - y0) / max(1, y1 - y0)))
        d.line([(0, y), (S, y)], fill=tuple(int(top[i] * (1 - t) + bottom[i] * t) for i in range(3)) + (255,))
    return g


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "art"
    os.makedirs(out_dir, exist_ok=True)
    img = background()
    mask = text_mask()
    box = mask.getbbox()

    # Drop shadow
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 190), (0, 0), ImageChops.offset(mask, 40, 50).filter(ImageFilter.GaussianBlur(30)))
    img.alpha_composite(shadow)

    # 3D extrusion: stacked copies down and right, then a dark outline round everything
    depth = 34
    ext = Image.new("L", (S, S), 0)
    for i in range(1, depth + 1):
        ext = ImageChops.lighter(ext, ImageChops.offset(mask, i, i))
    outline = ImageChops.lighter(ext, mask).filter(ImageFilter.MaxFilter(25))
    img.paste(OUTLINE + (255,), (0, 0), outline)
    img.paste(EXTRUDE + (255,), (0, 0), ext)

    # Gold face with a bright top edge (bevel)
    img.paste(gradient(GOLD_TOP, GOLD_BOTTOM, box), (0, 0), mask)
    inner = mask.filter(ImageFilter.MinFilter(13))
    rim = ImageChops.subtract(mask, ImageChops.offset(inner, 6, 6)).filter(ImageFilter.GaussianBlur(2))
    img.paste((255, 250, 220, 255), (0, 0), rim.point(lambda v: v * 0.8))

    # Round copy for the minimap button: circle cut-out with a gold ring.
    media = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "media")
    os.makedirs(media, exist_ok=True)
    rnd = img.copy()
    ImageDraw.Draw(rnd).ellipse([0, 0, S - 1, S - 1], outline=(200, 150, 50, 255), width=int(S * 0.05))
    circle = Image.new("L", (S, S), 0)
    ImageDraw.Draw(circle).ellipse([0, 0, S - 1, S - 1], fill=255)
    rnd.putalpha(circle)
    rnd.resize((64, 64), Image.LANCZOS).save(os.path.join(media, "minimap.tga"))

    # Thin gold frame, like a WoW icon border
    d = ImageDraw.Draw(img)
    m = int(S * 0.03)
    d.rounded_rectangle([m, m, S - m, S - m], radius=int(S * 0.06), outline=(150, 110, 40, 255), width=int(S * 0.018))
    d.rounded_rectangle([m * 2, m * 2, S - m * 2, S - m * 2], radius=int(S * 0.045),
                        outline=(60, 40, 10, 255), width=int(S * 0.006))

    out = img.convert("RGB")
    out.resize((1024, 1024), Image.LANCZOS).save(os.path.join(out_dir, "logo-1024.png"))
    out.resize((400, 400), Image.LANCZOS).save(os.path.join(out_dir, "logo.png"))
    out.resize((64, 64), Image.LANCZOS).save(os.path.join(media, "icon.tga"))
    print("wrote", os.path.join(out_dir, "logo.png"), "logo-1024.png, media/icon.tga, media/minimap.tga")


if __name__ == "__main__":
    main()
