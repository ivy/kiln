"""Draw kiln's app icons as SVG: a night-sky tile with the mark's peaks along
its foot, and one glyph in the mark's line language (docs/design-language.md).
Each file is named for the icon an app's desktop entry asks for.

  draw-apps.py OUTDIR
"""
import pathlib
import sys

OUT = pathlib.Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)

ACCENT, CRUST, MANTLE, SURFACE0, SURFACE2 = "#cba6f7", "#11111b", "#181825", "#313244", "#585b70"
STARS = [(30, 22, 1.2), (52, 14, 0.9), (88, 20, 1.1), (104, 34, 0.8), (22, 40, 0.8), (76, 30, 0.7)]


def tile(glyph):
    stars = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#cdd6f4" opacity="0.55"/>' for x, y, r in STARS)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128">
<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{SURFACE0}"/><stop offset="1" stop-color="{MANTLE}"/>
</linearGradient>
<clipPath id="tile"><rect x="6" y="6" width="116" height="116" rx="30"/></clipPath>
</defs>
<g clip-path="url(#tile)">
<rect x="6" y="6" width="116" height="116" fill="url(#sky)"/>
{stars}
<polygon points="0,110 22,98 38,106 60,92 80,104 100,94 128,106 128,128 0,128" fill="{ACCENT}" opacity="0.16"/>
<polygon points="0,118 18,110 34,116 52,104 74,116 96,106 128,116 128,128 0,128" fill="{ACCENT}" opacity="0.28"/>
</g>
<rect x="6.5" y="6.5" width="115" height="115" rx="29.5" fill="none" stroke="{SURFACE2}" stroke-opacity="0.6"/>
<g fill="none" stroke="{ACCENT}" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round">
{glyph}
</g>
</svg>
"""


glyphs = {
    # Terminal: a prompt and a cursor.
    "com.mitchellh.ghostty": '<polyline points="38,42 54,56 38,70"/><line x1="62" y1="72" x2="90" y2="72"/>',
    # Browser: a globe.
    "chromium-browser": ('<circle cx="64" cy="56" r="26"/><ellipse cx="64" cy="56" rx="11" ry="26"/>'
                         '<line x1="38" y1="56" x2="90" y2="56"/>'),
    # Files: a folder, its tab cut at an angle.
    "org.gnome.Nautilus": '<polygon points="36,38 56,38 63,46 92,46 92,76 36,76"/>',
    # Notes: a page with the mark's peaks on it.
    "md.obsidian.Obsidian": ('<polygon points="42,30 74,30 86,42 86,82 42,82"/><polyline points="74,30 74,42 86,42"/>'
                             '<polyline points="50,70 59,59 65,66 72,56 79,66"/>'),
    # Passwords: a key.
    "1password": ('<circle cx="46" cy="56" r="10"/><line x1="56" y1="56" x2="90" y2="56"/>'
                  '<line x1="80" y1="56" x2="80" y2="65"/><line x1="89" y1="56" x2="89" y2="65"/>'),
}

for name, glyph in glyphs.items():
    (OUT / f"{name}.svg").write_text(tile(glyph))
print(" ".join(sorted(glyphs)))
