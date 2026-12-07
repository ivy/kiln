"""Replace glyphs in Noctalia's Tabler icon font with kiln's icons.

  patch-font.py FONT.ttf TABLER.json SVGDIR OUT.ttf

Each SVGDIR/<name>.svg is a stroked icon on a 24x24 grid. It is rendered at
1000x1000 pixels, one pixel per font unit, traced with potrace into filled
outlines, and put in place of the glyph tabler.json gives <name>'s codepoint.
The font's icons fill the em: grid unit u lands at x = 5 + 1000u/24 (the
advance is 1010) and y = 900 - 1000u/24 (the ascent is 900).
"""
import json
import pathlib
import subprocess
import sys
import tempfile

import fontforge

font_path, map_path, svg_dir, out = sys.argv[1:5]
font = fontforge.open(font_path)
names = json.load(open(map_path))
work = pathlib.Path(tempfile.mkdtemp())
done = []
for svg in sorted(pathlib.Path(svg_dir).glob("*.svg")):
    entry = names.get(svg.stem)
    if not entry:
        sys.exit(f"{svg.stem} isn't in {map_path}")
    cp = int(entry["codepoint"].removeprefix("U+"), 16)
    png, pbm, traced = (work / f"{svg.stem}.{ext}" for ext in ("png", "pbm", "svg"))
    subprocess.run(["rsvg-convert", "-w", "1000", "-h", "1000", "-o", png, svg], check=True)
    # Ink is wherever the icon has alpha; potrace traces black.
    subprocess.run(["magick", png, "-alpha", "extract", "-negate", "-threshold", "50%", pbm], check=True)
    subprocess.run(["potrace", "-s", "--flat", "-a", "1.0", "-O", "0.5", "-o", traced, pbm], check=True)
    glyph = font[cp]
    width = glyph.width
    glyph.clear()
    glyph.importOutlines(str(traced))
    # importOutlines fits the SVG's height to the em; place its box on the grid.
    x0, y0, x1, y1 = glyph.boundingBox()
    ink = subprocess.run(["magick", png, "-alpha", "extract", "-format", "%@", "info:"],
                         check=True, capture_output=True, text=True).stdout
    w, h, ix, iy = (int(v) for v in ink.replace("x", "+").split("+"))
    sx, sy = w / (x1 - x0), h / (y1 - y0)
    glyph.transform((sx, 0, 0, sy, 0, 0))
    x0, y0, x1, y1 = glyph.boundingBox()
    glyph.transform((1, 0, 0, 1, (5 + ix) - x0, (900 - (iy + h)) - y0))
    glyph.width = width
    glyph.correctDirection()
    glyph.round()
    done.append(f"{svg.stem}=U+{cp:04X} {[round(v) for v in glyph.boundingBox()]}")
font.generate(out)
print("\n".join(done))
