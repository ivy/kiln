"""Draw kiln's app icons as SVG, to docs/dock-and-app-icons.md: a rounded tile
tinted from the app's Catppuccin accent, overlapping angular horizon shapes
across its lower part, a thin border lit from above, and one symbol in the
accent, in the mark's line (docs/design-language.md). Each file is named for
the icon an app's desktop entry asks for.

  draw-apps.py OUTDIR dark|light

dark draws on Mocha: the tile is the accent sunk into Mocha's darkest tones.
light draws on Latte, as the image model drew it from the dark icons
(art/boards/app-icons-light-1.png): a pale tile, the accent 84% toward white,
and the symbol in Latte's deeper accent.
"""
import pathlib
import sys

# Catppuccin Mocha and Latte (https://catppuccin.com/palette/).
CRUST, BASE, WHITE = "#11111b", "#1e1e2e", "#ffffff"
ACCENTS = {
    "dark": {
        "green": "#a6e3a1", "blue": "#89b4fa", "mauve": "#cba6f7", "peach": "#fab387",
        "pink": "#f5c2e7", "lavender": "#b4befe", "yellow": "#f9e2af",
    },
    "light": {
        "green": "#40a02b", "blue": "#1e66f5", "mauve": "#8839ef", "peach": "#fe640b",
        "pink": "#ea76cb", "lavender": "#7287fd", "yellow": "#df8e1d",
    },
}


def mix(a, b, t):
    """a blended toward b by t, as #rrggbb."""
    pa = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    pb = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(pa, pb))


def tile(variant, accent, symbol):
    ink = ACCENTS[variant][accent]
    if variant == "dark":
        # Dark, desaturated surfaces: the accent sunk into Mocha's darkest tones.
        top, bottom = mix(ink, BASE, 0.80), mix(ink, CRUST, 0.90)
        rim, horizon = (mix(ink, WHITE, 0.35), 0.45), (0.10, 0.16, 0.26)
    else:
        # Pale surfaces: the accent lifted toward white, lit white at the rim.
        top, bottom = mix(ink, WHITE, 0.86), mix(ink, WHITE, 0.82)
        rim, horizon = (WHITE, 0.85), (0.12, 0.20, 0.34)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="128" height="128">
<defs>
<linearGradient id="surface" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/>
</linearGradient>
<linearGradient id="edge" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{rim[0]}" stop-opacity="{rim[1]}"/>
<stop offset="0.5" stop-color="{ink}" stop-opacity="0.16"/>
<stop offset="1" stop-color="{ink}" stop-opacity="0.10"/>
</linearGradient>
<clipPath id="tile"><rect x="8" y="8" width="112" height="112" rx="26"/></clipPath>
</defs>
<g clip-path="url(#tile)">
<rect x="8" y="8" width="112" height="112" fill="url(#surface)"/>
<polygon points="8,96 34,84 52,92 80,76 104,88 120,82 120,120 8,120" fill="{ink}" opacity="{horizon[0]}"/>
<polygon points="8,104 28,96 50,106 76,90 98,100 120,92 120,120 8,120" fill="{ink}" opacity="{horizon[1]}"/>
<polygon points="8,114 40,104 62,112 92,98 120,110 120,120 8,120" fill="{ink}" opacity="{horizon[2]}"/>
</g>
<rect x="8.75" y="8.75" width="110.5" height="110.5" rx="25.25" fill="none" stroke="url(#edge)" stroke-width="1.5"/>
<g fill="none" stroke="{ink}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round">
{symbol}
</g>
</svg>
"""


# Symbols sit on the tile's upper part, centred on (64, 54), within 44 units.
ICONS = {
    # Terminal: a prompt and a cursor.
    "com.mitchellh.ghostty": ("green", '<polyline points="42,40 56,53 42,66"/><line x1="64" y1="68" x2="86" y2="68"/>'),
    # Browser: a globe.
    "zen-browser": ("blue", '<circle cx="64" cy="54" r="22"/><ellipse cx="64" cy="54" rx="9.5" ry="22"/>'
                            '<line x1="42" y1="54" x2="86" y2="54"/>'),
    "chromium-browser": ("blue", '<circle cx="64" cy="54" r="22"/><ellipse cx="64" cy="54" rx="9.5" ry="22"/>'
                                 '<line x1="42" y1="54" x2="86" y2="54"/>'),
    # Files: a folder, its tab cut at an angle.
    "dev.noctalia.luciole": ("mauve", '<polygon points="42,36 58,36 64,43 86,43 86,72 42,72"/>'),
    # Notes: a page with its corner turned and two lines of writing.
    "md.obsidian.Obsidian": ("yellow", '<polygon points="46,32 72,32 82,42 82,76 46,76"/><polyline points="72,32 72,42 82,42"/>'
                                       '<line x1="55" y1="55" x2="73" y2="55"/><line x1="55" y1="65" x2="68" y2="65"/>'),
    # Passwords: a key.
    "1password": ("peach", '<circle cx="49" cy="54" r="9"/><line x1="58" y1="54" x2="86" y2="54"/>'
                           '<line x1="78" y1="54" x2="78" y2="62"/><line x1="86" y1="54" x2="86" y2="62"/>'),
    # Gallery: a picture of peaks under a sun.
    "multimedia-photo-viewer": ("pink", '<rect x="40" y="34" width="48" height="40" rx="5"/>'
                                        '<polyline points="46,68 58,54 66,62 74,52 82,68"/><circle cx="76" cy="44" r="3"/>'),
}

if __name__ == "__main__":
    out, variant = pathlib.Path(sys.argv[1]), sys.argv[2]
    if variant not in ACCENTS:
        sys.exit(f"variant must be one of {', '.join(ACCENTS)}")
    out.mkdir(parents=True, exist_ok=True)
    for name, (accent, symbol) in ICONS.items():
        (out / f"{name}.svg").write_text(tile(variant, accent, symbol))
    print(" ".join(sorted(ICONS)))
