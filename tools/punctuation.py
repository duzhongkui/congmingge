"""Regenerate the two compact Chinese punctuation glyphs with fontTools."""
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen


def comma():
    pen = TTGlyphPen(None)
    pen.moveTo((95, 145))
    pen.qCurveTo((119, 176), (153, 154))
    pen.qCurveTo((252, 103), (340, 6))
    pen.qCurveTo((365, -22), (335, -55))
    pen.qCurveTo((301, -88), (272, -53))
    pen.qCurveTo((186, 43), (105, 101))
    pen.qCurveTo((77, 121), (95, 145))
    pen.closePath()
    return pen.glyph()


def stop():
    pen = TTGlyphPen(None)
    for radius, sign in ((156, 1), (88, -1)):
        x, y = 240, 60
        r = sign * radius
        pen.moveTo((x, y + radius))
        pen.qCurveTo((x + r, y + radius), (x + r, y))
        pen.qCurveTo((x + r, y - radius), (x, y - radius))
        pen.qCurveTo((x - r, y - radius), (x - r, y))
        pen.qCurveTo((x - r, y + radius), (x, y + radius))
        pen.closePath()
    return pen.glyph()


def build():
    glyphs = {".notdef": TTGlyphPen(None).glyph(), "uni3001": comma(), "uni3002": stop()}
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(list(glyphs))
    fb.setupCharacterMap({0x3001: "uni3001", 0x3002: "uni3002"})
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({k: (560, getattr(g, "xMin", 0)) for k, g in glyphs.items()})
    fb.setupHorizontalHeader(ascent=850, descent=-150)
    fb.setupNameTable({"familyName": "SumSkies Marks", "styleName": "Regular",
                       "fullName": "SumSkies Marks Regular", "psName": "SumSkiesMarks-Regular"})
    fb.setupOS2(sTypoAscender=850, sTypoDescender=-150, usWinAscent=850, usWinDescent=150)
    fb.setupPost()
    fb.font.recalcTimestamp = False
    fb.font["head"].created = fb.font["head"].modified = 3850070400
    fb.save(Path(__file__).resolve().parents[1] / "game/themes/fonts/punctuation.ttf")


if __name__ == "__main__":
    build()
