"""Draw kiln's bar icons as SVG in the mark's language (docs/design-language.md):
straight segments, round caps and joins, one stroke weight, on Tabler's
24x24 grid. Each file is named for the Tabler glyph it replaces in
Noctalia's icon font (patch-font.py), so the bar's state widgets draw it.

A font glyph has one colour, so the unlit parts of a level icon (Wi-Fi
strength, a quiet speaker's second wave) are drawn with a hairline stroke
instead of a fainter colour.

  draw.py OUTDIR
"""
import pathlib
import sys

OUT = pathlib.Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
W = 1.75     # stroke
THIN = 0.7   # stroke for unlit parts
INK = "#cba6f7"


def svg(body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">'
            f'<g fill="none" stroke="{INK}" stroke-width="{W}" stroke-linecap="round" stroke-linejoin="round">'
            f'{body}</g></svg>\n')


def attrs(lit):
    return "" if lit else f' stroke-width="{THIN}"'


def pl(pts, lit=True):
    return f'<polyline points="{pts}"{attrs(lit)}/>'


def pg(pts):
    return f'<polygon points="{pts}"/>'


def ln(x1, y1, x2, y2, lit=True):
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"{attrs(lit)}/>'


icons = {}

# Wi-Fi: three stacked peaks, lit from the bottom.
peaks = ["3,12.5 12,4.5 21,12.5", "6.5,16 12,11 17.5,16", "10,19.5 12,17.5 14,19.5"]
for lit, names in [(3, ["wifi", "wifi-3"]), (2, ["wifi-2"]), (1, ["wifi-1"]), (0, ["wifi-0"])]:
    for name in names:
        icons[name] = "".join(pl(p, i >= 3 - lit) for i, p in enumerate(peaks))
icons["wifi-off"] = "".join(pl(p, False) for p in peaks) + ln(4, 4, 20, 20)

# Speaker, with its waves as chevrons.
spk = pg("3,9.5 7,9.5 11.5,5.5 11.5,18.5 7,14.5 3,14.5")
near, far = "14.5,9.5 16,12 14.5,14.5", "17.5,7 20.5,12 17.5,17"
icons["volume"] = spk + pl(near) + pl(far)
icons["volume-2"] = spk + pl(near) + pl(far, False)
icons["volume-off"] = icons["volume-3"] = spk + ln(15, 9.5, 20, 14.5) + ln(20, 9.5, 15, 14.5)

# Bell, angular, with its clapper.
icons["bell"] = pg("5,17 7,14.5 7,10 12,4.5 17,10 17,14.5 19,17") + ln(10, 20, 14, 20)

# Battery: a body with a diagonal hatch for each quarter of charge.
body = '<rect x="2.5" y="7" width="17" height="10" rx="2.5"/>' + ln(22, 10.5, 22, 13.5)
hatches = [ln(x, 14.5, x + 2, 9.5) for x in (5, 8.5, 12, 15.5)]
for n, name in [(4, "battery-4"), (3, "battery-3"), (2, "battery-2"), (1, "battery-1"), (0, "battery")]:
    icons[name] = body + "".join(hatches[:n])
icons["battery-charging"] = icons["battery-charging-2"] = body + pl("12,9 9.5,12.5 13,11.5 10.5,15")

# Control center: three sliders, each knob a small peak.
icons["adjustments-horizontal"] = (ln(3, 6, 21, 6) + ln(3, 12, 21, 12) + ln(3, 18, 21, 18)
                                   + pl("13,7.5 15,4.5 17,7.5") + pl("6,13.5 8,10.5 10,13.5")
                                   + pl("15,19.5 17,16.5 19,19.5"))

# Power.
icons["power"] = '<path d="M7.5 6.5 A8 8 0 1 0 16.5 6.5"/>' + ln(12, 3, 12, 11)

for name, body in icons.items():
    (OUT / f"{name}.svg").write_text(svg(body))
print(" ".join(sorted(icons)))

# Tray icons for apps that hand the tray a picture of their own. Noctalia's tray
# (icon_type = "symbolic" in 50-kiln.toml) matches the item to its desktop entry
# and draws ICON-symbolic in the bar's colour, so each is named for the entry's
# Icon=. They go to tray/, which patch-font.py doesn't read, and into hicolor.
tray = {
    # 1Password: a keyhole in a ring.
    "1password-symbolic": '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="10" r="2"/>' + ln(12, 12, 12, 15.5),
    # Sunshine: a sun rising over the horizon.
    "dev.lizardbyte.app.Sunshine-symbolic": (ln(3, 18, 21, 18) + '<path d="M7 18 A5 5 0 0 1 17 18"/>'
                                             + ln(12, 10.5, 12, 8) + ln(16.6, 12.6, 18.4, 10.8)
                                             + ln(7.4, 12.6, 5.6, 10.8)),
}
(OUT / "tray").mkdir(exist_ok=True)
for name, body in tray.items():
    (OUT / "tray" / f"{name}.svg").write_text(svg(body))
print(" ".join(sorted(tray)))
