"""Reconstruct the cat's four transparent accessory layers using Pillow.

Only the overlays are rendered. The cat illustration itself is a separate
asset. Pillow noise and the WebP encoder can vary with platform and version.
"""
import argparse
import math
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageChops

ART = Path(__file__).resolve().parents[1] / "game/themes/art"
NAME = "cafe_hours.webp"
FRAME_SIZE = (1440, 800)
S = 3


def render():
    def p(ps):
        return [tuple(round(v * S) for v in xy) for xy in ps]

    def ell(x, y, a, b, c):
        d.ellipse(p([(x - a, y - b), (x + a, y + b)]), fill=c)

    def rect(x, y, a, b, c, radius=3):
        d.rounded_rectangle(p([(x, y), (a, b)]), radius * S, fill=c)

    def poly(points, c):
        d.polygon(p(points), fill=c)

    def line(points, c, t):
        d.line(p(points), fill=c, width=max(1, round(t * S)), joint='curve')

    def bezier(a, b, c, e):
        points = []
        for i in range(33):
            t = i / 32
            points.append(tuple((1-t)**3 * u + 3*(1-t)**2*t * v + 3*(1-t)*t**2 * x + t**3 * y
                                for u, v, x, y in zip(a, b, c, e)))
        return points

    def blur(shape, c, radius):
        temp = Image.new('RGBA', im.size)
        ImageDraw.Draw(temp).ellipse(p(shape), fill=c)
        im.alpha_composite(temp.filter(ImageFilter.GaussianBlur(radius * S)))

    def spark(x, y, z, c):
        coords = []
        for i in range(8):
            r = z if i % 2 == 0 else z * 0.3
            angle = i * math.pi / 4
            coords.append((x + math.cos(angle)*r, y + math.sin(angle)*r))
        poly(coords, c)

    def textured():
        a = im.getchannel('A')
        noise = Image.effect_noise(im.size, 18)
        noise = Image.merge('RGBA', [noise] * 4)
        im2 = ImageChops.add(im, noise, 1, -128)
        im2.putalpha(a)
        return im2.resize(FRAME_SIZE, Image.Resampling.LANCZOS)

    def eyes(offset):
        for x, y in [(267, 157), (352, 161)]:
            ell(x, y, 20, 17, '#562f24')
            ell(x, y + 1, 17, 15, '#be7531')
            ell(x, y + 1, 14, 14, '#f0aa43')
            ell(x + offset, y, 10, 13, '#482519')
            ell(x + offset - 3, y - 5, 4, 4, '#fffef2')
            ell(x + offset + 4, y + 6, 2, 2, '#ffe6b1')
            line(bezier((x - 20, y - 2), (x - 16, y - 24), (x + 16, y - 24), (x + 20, y - 2)), '#672f1d', 2.5)

    def stretch():
        for sign, x in [(1, 174), (-1, 460)]:

            def a(dx, y):
                return (x + sign * dx, y)

            path = (bezier(a(22, 231), a(36, 222), a(64, 252), a(105, 244))
                    + bezier(a(105, 244), a(101, 273), a(61, 290), a(60, 307))
                    + bezier(a(60, 307), a(56, 332), a(-20, 328), a(-21, 296))
                    + bezier(a(-21, 296), a(-24, 274), a(21, 261), a(22, 231)))
            translated = [(xx + 3, yy + 6) for xx, yy in path]
            temp = Image.new('RGBA', im.size)
            ImageDraw.Draw(temp).polygon(p(translated), fill='#a04f23a1')
            im.alpha_composite(temp.filter(ImageFilter.GaussianBlur(6 * S)))
            poly(path, '#f4d3a0')
            line(path, '#c88649', 1.8)
            inner = (bezier(a(21, 228), a(41, 231), a(67, 252), a(101, 245))
                     + bezier(a(101, 245), a(96, 261), a(60, 276), a(44, 295))
                     + bezier(a(44, 295), a(12, 317), a(3, 273), a(-15, 285)))
            poly(inner, '#fff2d6')
            for i in range(3):
                cx = x + sign * (4 + i * 17)
                ell(cx, 294 + i % 2 * 2, 25, 25, '#ffefd5')
                ell(cx, 288 + i % 2 * 2, 18, 15, '#fff9e8')
            for cx in [x + sign * 11, x + sign * 31]:
                line(bezier((cx, 320), (cx - 6 * sign, 311), (cx - 4 * sign, 304), (cx + 3 * sign, 299)), '#c98751', 1.3)
            for u, v in [a(0, 272), a(9, 261), a(16, 251)]:
                stripe = bezier((u, v), (u + 12*sign, v - 1), (u + 21*sign, v + 1),
                                (u + 30*sign, v + 6))
                poly(stripe + [(u - 4*sign, v + 6)], '#f8be82')
        for x, y, z in [(153, 212, 8), (141, 234, 5), (478, 230, 7), (493, 252, 4)]:
            spark(x, y, z, '#fffaf0')
        ell(307, 208, 10, 12, '#a94b2c')
        ell(307, 213, 6, 6, '#ef8f75')

    def window():
        rect(21, 13, 184, 171, '#be7447', 17)
        rect(24, 15, 181, 166, '#f7ce8b', 16)
        rect(30, 22, 175, 159, '#fae5b2', 10)
        for i in range(130):
            a = i / 130
            col = tuple(round(v * (1 - a) + q * a) for v, q in zip([117, 132, 174], [255, 175, 96]))
            line([(33, 22 + i), (170, 22 + i)], col, 1.5)
        ell(67, 100, 24, 24, '#ffe9a4')
        for x, y in [(145, 60), (71, 41), (58, 48), (130, 77)]:
            spark(x, y, 4, '#fff3ce')
        for x, y in [(135, 101), (117, 92), (159, 120), (57, 108), (84, 116), (35, 126)]:
            rect(x - 12 if x > 45 else 33, y, min(170, x + 18), 153, '#986977')
            poly([(x - 12 if x > 45 else 33, y), (x, y - 15), (min(170, x + 18), y)], '#8b545c')
            for i in range(4):
                xc = x + i % 2 * 7
                if xc < 168:
                    rect(xc, y + 6 + i // 2 * 10, xc + 4, y + 11 + i // 2 * 10, '#ffe287', 0)
        rect(95, 19, 105, 158, '#efc381', 0)
        rect(31, 71, 173, 80, '#f2c685', 0)
        rect(22, 150, 183, 167, '#d88a55', 4)
        rect(12, 150, 190, 160, '#f6c587', 4)
        for x, y in [(129, 52), (139, 44), (142, 62)]:
            line([(x - 5, y), (x, y + 3), (x + 5, y - 1)], '#805367', 1.5)
        for x, y in [(341, 85), (198, 81), (545, 29), (600, 91)]:
            spark(x, y, 5, '#fff6da')

    def night():
        shade = Image.new('RGBA', im.size, '#342845')
        mask = Image.new('L', im.size, 190)
        md = ImageDraw.Draw(mask)
        for k in range(100):
            a = 460 - 3.8 * k
            md.ellipse(p([(280 - a, 215 - a * 0.58), (280 + a, 215 + a * 0.58)]), fill=int(180 * (1 - k / 100) ** 1.3))
        shade.putalpha(mask.filter(ImageFilter.GaussianBlur(6)))
        im.alpha_composite(shade)
        for x, y, z in [(35, 25, 4), (60, 127, 9), (167, 40, 6), (182, 82, 4), (581, 50, 6),
                        (638, 93, 8), (686, 157, 4), (648, 267, 7), (562, 317, 6)]:
            spark(x, y, z, '#ffdf91')
        ell(645, 43, 23, 23, '#ffe7a2')
        ell(657, 36, 20, 19, '#6c5267')
        blur([(17, 17), (212, 222)], '#ffbf5966', 20)
        ell(112, 172, 35, 10, '#603528')
        ell(112, 169, 34, 9, '#b96a3b')
        ell(112, 167, 28, 6, '#e7a349')
        rect(106, 61, 119, 168, '#883f28')
        rect(110, 73, 114, 164, '#e49750')
        ell(112, 38, 10, 10, '#915127')
        shape = [(71, 38), (153, 38), (176, 105), (47, 105)]
        poly(shape, '#f9aa51')
        poly([(85, 38), (140, 38), (152, 105), (69, 105)], '#ffe08a')
        poly([(101, 38), (125, 38), (132, 105), (91, 105)], '#fff4aa')
        ell(112, 104, 65, 10, '#be6237')
        ell(112, 103, 62, 8, '#fff5aa')
        ell(112, 38, 42, 5, '#ffdc81')
        line([(147, 109), (147, 133)], '#f8c063', 2)
        ell(147, 134, 4, 5, '#ed9948')
        blur([(45, 75), (183, 155)], '#ffec8644', 15)

    atlas = Image.new("RGBA", (FRAME_SIZE[0], FRAME_SIZE[1] * 4))
    for i in range(4):
        im = Image.new("RGBA", (720 * S, 400 * S))
        d = ImageDraw.Draw(im)
        if i == 0:
            stretch()
        elif i == 1:
            eyes(1)
        elif i == 2:
            window()
            eyes(-6)
        else:
            night()
        atlas.paste(textured(), (0, FRAME_SIZE[1] * i))
    return atlas.resize((1080, 2400), Image.Resampling.LANCZOS)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--out", type=Path, metavar="DIRECTORY")
    args = parser.parse_args()
    if args.out:
        target = args.out / NAME
        if target.resolve().is_relative_to(ART.parents[1]):
            parser.error("Choose a directory outside game/")
        args.out.mkdir(parents=True, exist_ok=True)
        render().save(target, quality=89, method=6)
        print(target)
        return
    data = BytesIO()
    render().save(data, "WEBP", quality=89, method=6)
    with Image.open(ART / NAME) as current, Image.open(data) as expected:
        if current.size != expected.size or current.convert("RGBA").tobytes() != expected.convert("RGBA").tobytes():
            parser.error(f"{NAME}: decoded pixels differ, check Pillow and WebP versions")
    print(f"PASS {NAME} RGBA")


if __name__ == "__main__":
    main()
