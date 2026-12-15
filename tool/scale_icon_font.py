"""Scale every glyph of an icon font about the centre of its em box.

Phosphor draws its glyphs with a margin, so at a given size they come out
about a fifth smaller than the Segoe glyphs these layouts were sized for.
Scaling the outlines once, here, keeps every `Icon(size: ...)` in the app
as it is.  Needs fontTools (`pip install fonttools`); development only.

    python tool/scale_icon_font.py <Phosphor.ttf from phosphor-icons> fonts/Phosphor.ttf
"""
import sys

from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

SCALE = 1.2


def main(source: str, target: str) -> None:
    font = TTFont(source)
    glyphs = font.getGlyphSet()
    hhea = font["hhea"]
    cx = font["head"].unitsPerEm / 2
    cy = (hhea.ascent + hhea.descent) / 2
    # x' = cx + SCALE * (x - cx), and the same for y.
    matrix = (SCALE, 0, 0, SCALE, cx * (1 - SCALE), cy * (1 - SCALE))
    glyf, hmtx = font["glyf"], font["hmtx"]
    for name in font.getGlyphOrder():
        pen = TTGlyphPen(None)
        glyphs[name].draw(TransformPen(pen, matrix))
        glyph = pen.glyph()
        glyf[name] = glyph
        glyph.recalcBounds(glyf)
        advance, _ = hmtx[name]
        hmtx[name] = (advance, getattr(glyph, "xMin", 0))
    font.save(target)


if __name__ == "__main__":
    main(*sys.argv[1:3])
