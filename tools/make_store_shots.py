#!/usr/bin/env python3
"""Compose App Store screenshot frames for Echoes: The Glass Atelier.

Usage: python3 tools/make_store_shots.py <shots-tall> <shots-wide> <out_dir>
Outputs 8 iPhone 6.9-inch frames (1320x2868) and 8 iPad 13-inch frames (2064x2752).
"""
import math
import os
import random
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "assets", "fonts")
SERIF_BOLD = os.path.join(FONTS, "NotoSerifDisplay-Bold.ttf")
SANS_BOLD = os.path.join(FONTS, "Lato-Bold.ttf")
SANS_SEMI = os.path.join(FONTS, "Lato-Semibold.ttf")

BG_TOP = (6, 10, 24)
BG_MID = (13, 23, 51)
BG_BOTTOM = (25, 27, 70)
DEEP = (4, 7, 18)
CREAM = (247, 239, 224)
GOLD = (255, 211, 122)
BRASS = (199, 165, 106)
BRASS_LIGHT = (240, 215, 157)
VIOLET = (184, 145, 255)
EMERALD = (65, 224, 166)
SAPPHIRE = (100, 149, 255)
RUBY = (255, 85, 115)
ROSE = (255, 143, 163)
AMBER = (242, 180, 94)
TEAL = (78, 209, 199)
MUTED = (168, 178, 208)

KICKER = "ECHOES  ·  THE GLASS ATELIER  ·  A LIGHT-BENDING PUZZLE"
FOOTER = "36 windows  ·  6 chapters  ·  Daily Window  ·  Fully offline  ·  No ads  ·  No IAP"

SHOTS = [
    ("01_title.png", "BEND THE LIGHT.\nWAKE THE GLASS.", GOLD),
    ("02_journey.png", "SIX CHAPTERS.\nTHIRTY-SIX WINDOWS.", VIOLET),
    ("02c_gallery.png", "EVERY WINDOW,\nA PANE OF LIGHT.", AMBER),
    ("05_beams_partial.png", "SPLIT WHITE LIGHT\nINTO JEWELS.", EMERALD),
    ("07_solved_board.png", "EVERY LANTERN\nAWAKE.", GOLD),
    ("08_result.png", "THREE STARS.\nNOT A RAY WASTED.", RUBY),
    ("11_daily.png", "A NEW WINDOW\nEVERY DAY.", TEAL),
    ("12_ending.png", "THE ATELIER\nIS AWAKE.", ROSE),
]


def font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def diamond(draw, cx, cy, rx, ry, fill=None, outline=None, width=1):
    pts = [(cx, cy - ry), (cx + rx, cy), (cx, cy + ry), (cx - rx, cy)]
    if fill is not None:
        draw.polygon(pts, fill=fill)
    if outline is not None:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def background(size):
    w, h = size
    img = Image.new("RGB", size, BG_TOP)
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.60:
            col = lerp(BG_TOP, BG_MID, t / 0.60)
        else:
            col = lerp(BG_MID, BG_BOTTOM, (t - 0.60) / 0.40)
        d.line([(0, y), (w, y)], fill=col)

    # Violet, teal and gold atmospheric glows.
    for cx, cy, rr, col in (
        (w * 0.84, h * 0.10, w * 0.38, VIOLET + (24,)),
        (w * 0.18, h * 0.64, w * 0.34, TEAL + (18,)),
        (w * 0.50, h * 0.24, w * 0.42, BRASS + (24,)),
        (w * 0.78, h * 0.86, w * 0.34, ROSE + (20,)),
    ):
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=col)

    # Faint gothic three-lancet window outlines in the top corners.
    lw = max(2, w // 560)
    for ox, scale in ((0.045, 0.20), (0.95, -0.20)):
        base_x = w * ox
        base_y = h * (0.028 if ox < 0.5 else 0.055)
        bw = w * abs(scale)
        bh = h * 0.14
        xa, xb = sorted((base_x, base_x + w * scale))
        d.rectangle([xa, base_y + bh * 0.30, xb, base_y + bh], outline=BRASS_LIGHT + (26,), width=lw)
        d.rectangle([xa, base_y + bh * 0.30, xb, base_y + bh], fill=BRASS + (10,))
        for i in range(1, 3):
            px = xa + (xb - xa) * i / 3.0
            d.line([(px, base_y + bh * 0.30), (px, base_y + bh)], fill=BRASS_LIGHT + (22,), width=lw)
        d.arc([xa, base_y, xb, base_y + bh * 0.62], 180, 360, fill=BRASS_LIGHT + (24,), width=lw)

    # Large subtle rose-window halo behind the phone.
    cx, cy, r = int(w * 0.5), int(h * 0.57), int(w * 0.40)
    for rr, a in ((r, 16), (r * 0.78, 18), (r * 0.56, 20)):
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=BRASS_LIGHT + (a,), width=max(2, w // 420))
    for i in range(24):
        a = i * math.tau / 24.0
        x1, y1 = cx + math.cos(a) * r * 0.60, cy + math.sin(a) * r * 0.60
        x2, y2 = cx + math.cos(a) * r * 0.88, cy + math.sin(a) * r * 0.88
        d.line([(x1, y1), (x2, y2)], fill=BRASS + (20,), width=max(1, w // 700))

    # Diagonal shafts of stained-glass light.
    for x0, col, alpha, width_frac in (
        (-0.15, VIOLET, 18, 0.18),
        (0.10, SAPPHIRE, 14, 0.12),
        (0.62, RUBY, 12, 0.10),
        (0.78, EMERALD, 14, 0.13),
    ):
        top_x = w * x0
        wd = w * width_frac
        pts = [(top_x, -20), (top_x + wd, -20),
               (top_x + wd + w * 0.36, h * 0.95), (top_x + w * 0.36, h * 0.95)]
        d.polygon(pts, fill=col + (alpha,))

    # Floating jewel specks and four-point glints.
    rng = random.Random(20261223)
    jewel_cols = [GOLD, RUBY, EMERALD, SAPPHIRE, VIOLET, BRASS_LIGHT, CREAM]
    for _ in range(74):
        x = rng.uniform(0.02, 0.98) * w
        y = rng.uniform(0.03, 0.94) * h
        r = rng.choice([2, 2, 3, 4, 5]) * max(1, w // 660)
        col = rng.choice(jewel_cols)
        d.ellipse([x - r, y - r, x + r, y + r], fill=col + (rng.randint(28, 88),))
    for _ in range(20):
        x = rng.uniform(0.05, 0.95) * w
        y = rng.uniform(0.05, 0.92) * h
        r = rng.uniform(w * 0.006, w * 0.015)
        col = rng.choice([GOLD, BRASS_LIGHT, CREAM])
        a = rng.randint(48, 110)
        diamond(d, x, y, r, r * 1.5, fill=col + (a,))
        d.line([(x - r * 1.8, y), (x + r * 1.8, y)], fill=col + (a // 2,), width=max(1, w // 1100))
        d.line([(x, y - r * 2.2), (x, y + r * 2.2)], fill=col + (a // 2,), width=max(1, w // 1100))

    # Bottom stained-glass horizon: low leaded arches and a brass rule.
    step = max(44, w // 34)
    base_y = h * 0.955
    for i in range(-1, w // step + 2):
        x0 = i * step
        x1 = x0 + step * 0.86
        apex = base_y - h * (0.030 + 0.010 * math.sin(i * 1.7))
        col = jewel_cols[i % 4]
        d.polygon([(x0 + step * 0.08, h), (x0 + step * 0.08, base_y - h * 0.012),
                   (x0 + step * 0.47, apex), (x1 - step * 0.08, base_y - h * 0.012),
                   (x1 - step * 0.08, h)], fill=col + (26,),
                  outline=BRASS + (55,))
    fb = int(h * 0.034)
    d.rectangle([0, h - fb, w, h], fill=DEEP + (255,))
    d.line([(int(w * 0.07), h - fb), (w - int(w * 0.07), h - fb)], fill=BRASS + (210,),
           width=max(2, w // 540))
    return img


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return mask


def fit_head(draw, text, size, max_w, gap, max_h):
    while size > 40:
        fnt = font(SERIF_BOLD, size)
        widest = max(draw.textlength(line, font=fnt) for line in text.split("\n"))
        bbox = draw.multiline_textbbox((0, 0), text, font=fnt, align="center", spacing=gap)
        if widest <= max_w and (bbox[3] - bbox[1]) <= max_h:
            return fnt, size
        size -= 2
    return font(SERIF_BOLD, size), size


def compose(shot_path, caption, accent, canvas_size, layout):
    w, h = canvas_size
    img = background((w, h))
    draw = ImageDraw.Draw(img, "RGBA")

    # Kicker with flanking brass rules.
    small_font = font(SANS_BOLD, layout["kicker"])
    sw = draw.textlength(KICKER, font=small_font)
    sx = (w - sw) / 2
    ky = layout["kicker_y"]
    draw.text((sx, ky), KICKER, font=small_font, fill=BRASS_LIGHT + (238,))
    line_y = ky + layout["kicker"] * 0.55
    width = max(1, layout["kicker"] // 13)
    gap = layout["kicker"] * 0.8
    for side in (-1, 1):
        x1 = sx - gap - layout["kicker"] * 2.5 if side < 0 else sx + sw + gap
        x2 = sx - gap if side < 0 else sx + sw + gap + layout["kicker"] * 2.5
        draw.line([(x1, line_y), (x2, line_y)], fill=BRASS + (175,), width=width)

    # Headline: cream first line(s), accent final line.
    head_font, used_size = fit_head(draw, caption, layout["head"], w - 140, layout["head_gap"], layout["head_max_h"])
    lines = caption.split("\n")
    heights = []
    for ln in lines:
        bbox = draw.textbbox((0, 0), ln, font=head_font)
        heights.append(bbox[3] - bbox[1])
    total_h = sum(heights) + layout["head_gap"] * (len(lines) - 1)
    cur_y = layout["head_y"] + max(0, (layout["head_max_h"] - total_h) / 2.0)
    for idx, ln in enumerate(lines):
        lw = draw.textlength(ln, font=head_font)
        tx = (w - lw) / 2
        colour = accent if idx == len(lines) - 1 else CREAM
        sh = max(4, used_size // 26)
        draw.text((tx + sh, cur_y + sh), ln, font=head_font, fill=(0, 0, 0, 145))
        draw.text((tx, cur_y), ln, font=head_font, fill=colour + (255,))
        cur_y += heights[idx] + layout["head_gap"]

    # Rule with three jewel studs.
    rule_y = layout["head_y"] + layout["head_max_h"] + layout["rule_gap"]
    half = layout["rule_half"]
    cx = w // 2
    bw = max(2, layout["border"] - 2)
    for side in (-1, 1):
        x1 = cx + side * layout["border"] * 9
        x2 = cx + side * half
        draw.line([(min(x1, x2), rule_y), (max(x1, x2), rule_y)], fill=BRASS + (140,), width=bw)
    for i, col in enumerate((RUBY, GOLD, EMERALD)):
        px = cx + (i - 1) * layout["border"] * 5.0
        rr = layout["border"] * 2.0
        diamond(draw, px, rule_y, rr, rr * 1.25, fill=col + (255,))

    # Screenshot in a double brass frame.
    shot = Image.open(shot_path).convert("RGB")
    sh = layout["shot_h"]
    sw2 = round(shot.width * sh / shot.height)
    if sw2 > layout["shot_max_w"]:
        sw2 = layout["shot_max_w"]
        sh = round(shot.height * sw2 / shot.width)
    shot = shot.resize((sw2, sh), Image.LANCZOS)
    x = (w - sw2) // 2
    y = layout["shot_y"]
    radius = layout["radius"]

    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([x - 20, y + 30, x + sw2 + 20, y + sh + 48], radius=radius + 18,
                         fill=(0, 0, 0, 170))
    shadow = shadow.filter(ImageFilter.GaussianBlur(max(24, layout["head"] // 3)))
    img = Image.alpha_composite(img.convert("RGBA"), shadow).convert("RGB")
    img.paste(shot, (x, y), rounded_mask((sw2, sh), radius))
    draw = ImageDraw.Draw(img, "RGBA")
    # Outer brass frame, inner light bevel, dark hairline.
    draw.rounded_rectangle([x - 12, y - 12, x + sw2 + 11, y + sh + 11], radius=radius + 12,
                           outline=BRASS + (245,), width=max(6, layout["border"]))
    draw.rounded_rectangle([x - 7, y - 7, x + sw2 + 6, y + sh + 6], radius=radius + 7,
                           outline=BRASS_LIGHT + (230,), width=max(3, layout["border"] // 2))
    draw.rounded_rectangle([x - 1, y - 1, x + sw2, y + sh], radius=radius, outline=(4, 8, 20, 220),
                           width=max(2, layout["border"] // 3))
    # Jewel corner studs.
    stud_r = layout["border"] * 2.1
    for cxx, cyy, col in ((x, y, RUBY), (x + sw2, y, GOLD), (x, y + sh, EMERALD), (x + sw2, y + sh, SAPPHIRE)):
        draw.ellipse([cxx - stud_r - 2, cyy - stud_r - 2, cxx + stud_r + 2, cyy + stud_r + 2],
                     fill=DEEP + (255,), outline=BRASS + (240,), width=max(2, layout["border"] // 2))
        diamond(draw, cxx, cyy, stud_r * 0.62, stud_r * 0.78, fill=col + (255,))

    # Footer caption and tiny brass diamonds at each end.
    foot_font = font(SANS_SEMI, layout["foot"])
    fw = draw.textlength(FOOTER, font=foot_font)
    draw.text(((w - fw) / 2, layout["foot_y"]), FOOTER, font=foot_font, fill=MUTED + (255,))
    for side in (-1, 1):
        px = w / 2 + side * (fw / 2 + layout["foot"] * 1.6)
        diamond(draw, px, layout["foot_y"] + layout["foot"] * 0.58,
                layout["foot"] * 0.30, layout["foot"] * 0.42, fill=BRASS + (220,))
    return img


def main():
    if len(sys.argv) < 4:
        print("usage: make_store_shots.py <shots-tall> <shots-wide> <out>")
        sys.exit(2)
    src, src_ipad, out = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(out, exist_ok=True)
    iphone_layout = dict(kicker=20, kicker_y=54, head=86, head_y=112, head_gap=12,
                         head_max_h=236, rule_gap=26, rule_half=390, shot_y=448, shot_h=2174,
                         shot_max_w=1110, radius=52, border=7, foot=18, foot_y=2808)
    ipad_layout = dict(kicker=27, kicker_y=58, head=100, head_y=120, head_gap=14,
                       head_max_h=244, rule_gap=30, rule_half=560, shot_y=474, shot_h=1964,
                       shot_max_w=1500, radius=54, border=9, foot=24, foot_y=2688)
    for i, (name, caption, accent) in enumerate(SHOTS, 1):
        ip = compose(os.path.join(src, name), caption, accent, (1320, 2868), iphone_layout)
        ip.save(os.path.join(out, "iphone-%02d.png" % i), optimize=True)
        pd = compose(os.path.join(src_ipad, name), caption, accent, (2064, 2752), ipad_layout)
        pd.save(os.path.join(out, "ipad-%02d.png" % i), optimize=True)
        print("wrote", i, name, "iphone", ip.size, "ipad", pd.size)


if __name__ == "__main__":
    main()