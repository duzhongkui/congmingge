"""Render the two hand-lettered title marks with Pillow.

The strokes and cubic samples follow the archived UI drawing procedure.
Use --check to compare decoded pixels or --out DIRECTORY to export copies.
"""
import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw


ART = Path(__file__).resolve().parents[1] / "game/themes/art"
SCALE = 4


def logo(ink):
    image = Image.new("RGB", (390 * SCALE, 144 * SCALE))
    draw = ImageDraw.Draw(image)

    def xy(point):
        return tuple(round(k * SCALE) for k in point)

    def point(i, a, b):
        return 195 + (i - 1.5) * 49 + (a - 50) * .445, 105 + (b - 50) * .445

    def stroke(points, width):
        width *= .445
        draw.line([xy(pt) for pt in points], ink, round(SCALE * width), joint="curve")
        for x, y in (points[0], points[-1]):
            draw.ellipse(xy((x - width/2, y - width/2, x + width/2, y + width/2)), ink)

    def line(*coords, w=8.8):
        stroke([point(i, a, b) for a, b in zip(coords[::2], coords[1::2])], w)

    def curve_stroke(*coords, w=8.8):
        points = [point(i, a, b) for a, b in zip(coords[::2], coords[1::2])]
        curve = [points[0]]
        for j in range(38):
            t = j / 37
            curve.append(tuple((1-t)**3*a + 3*(1-t)**2*t*b + 3*t*t*(1-t)*c + t**3*d
                               for a, b, c, d in zip(*points)))
        stroke(curve, w)

    def box(a, b, width, height, s=8.9):
        x, y = point(i, a, b)
        bounds = xy((x, y, x + .445*width, y + .445*height))
        draw.rounded_rectangle(bounds, 13, outline=ink, width=round(.445 * s * SCALE))

    i = 0  # 晴
    box(3, 14, 33, 68)
    line(10, 48, 31, 48, w=8)
    line(44, 16, 92, 16)
    line(47, 30, 90, 30, w=7.5)
    line(40, 44, 96, 44)
    line(68, 5, 68, 42)
    curve_stroke(45, 94, 49, 85, 48, 64, 48, 59)
    line(48, 59, 88, 59, 88, 89, 82, 94)
    line(50, 71, 86, 71, w=6.4)
    line(49, 83, 85, 83, w=6.4)

    i = 1  # 格
    line(22, 6, 22, 95)
    line(5, 29, 38, 29)
    curve_stroke(21, 33, 17, 46, 14, 58, 3, 71)
    line(26, 42, 36, 54, w=8)
    curve_stroke(64, 6, 60, 15, 52, 26, 43, 33)
    curve_stroke(62, 16, 72, 16, 84, 16, 90, 16)
    curve_stroke(90, 16, 80, 39, 57, 49, 40, 55)
    curve_stroke(53, 27, 63, 40, 79, 49, 97, 55)
    box(44, 60, 49, 36)

    i = 2  # 漫
    line(6, 13, 18, 21)
    line(4, 40, 15, 47)
    line(17, 65, 5, 90)
    box(35, 3, 49, 32, 7.7)
    line(41, 19, 79, 19, w=5.9)
    box(26, 40, 68, 20, 7.4)
    line(49, 43, 49, 55, w=6.5)
    line(71, 43, 71, 55, w=6.5)
    curve_stroke(32, 70, 48, 70, 70, 70, 84, 70, w=7.7)
    curve_stroke(84, 70, 71, 83, 46, 94, 27, 94, w=7.7)
    curve_stroke(41, 72, 51, 83, 70, 92, 94, 94, w=7.6)

    i = 3  # 游
    line(6, 14, 17, 21)
    line(3, 40, 15, 48)
    line(16, 66, 5, 90)
    line(25, 22, 54, 22)
    line(35, 7, 42, 19)
    curve_stroke(35, 23, 35, 52, 32, 75, 23, 90)
    curve_stroke(37, 43, 55, 43, 51, 43, 50, 59)
    curve_stroke(50, 59, 49, 92, 49, 94, 39, 91)
    curve_stroke(71, 6, 68, 17, 63, 24, 56, 31, w=8)
    line(68, 18, 94, 18)
    line(63, 39, 90, 39, 79, 52)
    line(57, 63, 97, 63)
    curve_stroke(79, 52, 79, 89, 83, 96, 69, 92)

    x, y = point(3, 107, -3)
    rays = []
    for j in range(8):
        angle = .1 + j * math.pi / 4
        length = 6.8 * (.35 if j % 2 else 1)
        rays.append(xy((x + math.sin(angle)*length, y - math.cos(angle)*length)))
    draw.polygon(rays, "#ffa625")
    image = image.crop(xy((79, 71, 311, 139)))
    image.putalpha(image.convert("L").point(lambda v: 255 if v else 0))
    return image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--out", type=Path, metavar="DIRECTORY")
    args = parser.parse_args()
    for name, ink in [("wordmark.webp", "#1a4675"), ("wordmark_white.webp", "#ffffff")]:
        image = logo(ink)
        if args.check:
            with Image.open(ART / name) as current:
                if current.size != image.size or current.convert("RGBA").tobytes() != image.tobytes():
                    parser.error(f"{name}: decoded image differs from the drawing")
            print(f"PASS {name} RGBA")
        else:
            target = args.out / name
            if target.resolve().is_relative_to(ART.parents[1]):
                parser.error("Choose a directory outside game/")
            args.out.mkdir(parents=True, exist_ok=True)
            image.save(target, lossless=True)
            print(target)


if __name__ == "__main__":
    main()
