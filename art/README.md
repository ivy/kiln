# Art

The image model's work for kiln, kept so it can be remixed: the house style every prompt starts with, the references, and each generated image with a record of how it was made. The style itself is [docs/design-language.md](../docs/design-language.md); this folder serves it.

- `style.md`: the house style. `bin/kiln-art` puts it before every prompt, so a new image starts from the same palette and line rules as the rest. Change it with the design language, not for one image.
- `references/`: images given to the model with `--ref`, so its output takes their shape.
  - `app-icons-dark.png`: the dark app icons, the reference for their light versions. Remake it from `packages/kiln-branding/src/icons/draw-apps.py OUT dark`, each icon at 256 pixels on `#1e1e2e`, in a 3x2 grid with 32-pixel gaps.
  - `dock-style.jpg`: the reference for the dock and app icons, from [docs/dock-and-app-icons.md](../docs/dock-and-app-icons.md).
  - `mark.png`: the mark on crust, at 512 pixels. Remake it with `rsvg-convert -w 512 -h 512 -b '#11111b' packages/kiln-branding/src/svg/mark.svg`; the bytes match its hash in the records.
- `boards/`: generated boards, each with a JSON record beside it.
  - `bar-icons-1`: 16 status bar icons. Unusable as art (it glows), but it set the motifs the bar icons use: Wi-Fi as stacked peaks, battery levels as hatches, an angular bell.
  - `app-icons-light-1`: the light app icons, drawn from `app-icons-dark.png`. The Kiln-Light icon theme follows it.
  - `dock-icons-1`: five app icons on night-sky tiles with peaks along the foot. It led to the first Kiln icon theme, which [docs/dock-and-app-icons.md](../docs/dock-and-app-icons.md) has since replaced.

## Generated images are sketches

A board is for choosing a direction, not a picture to ship. What ships is drawn in SVG from code, so it is exact on the 24-unit and 128-unit grids and stays editable:

- App icons: [packages/kiln-branding/src/icons/draw-apps.py](../packages/kiln-branding/src/icons/draw-apps.py), installed as the Kiln icon theme.
- Bar icons, for the Noctalia trial: `image/noctalia-icons/draw.py` on the `spike/desktop-stack` branch, patched into Noctalia's icon font.
- The splash and wallpapers in [packages/kiln-branding/src/art](../packages/kiln-branding/src/art) were generated before these records were kept, and have none.

## Making one

`bin/kiln-art` reads `OPENAI_API_KEY` from the environment, or from `--env-file` (by default the repository's `.env`, which Git ignores). It never writes the key anywhere.

```bash
bin/kiln-art art/boards/dock-icons-2.png \
  "Five desktop application icons for a dock, in a single row on crust, evenly spaced. Each is a rounded-square tile of night sky with layered peaks along its foot, and one glyph on it: (1) a terminal prompt, (2) a globe, (3) a folder, (4) a note page, (5) a key." \
  --ref art/references/mark.png --size 1536x1024
```

The record beside it, `dock-icons-2.json`, holds the prompt given, the style file and its SHA-256, the model, the size and quality, each reference by path and SHA-256, the output's SHA-256 and the tokens it used. To remix an image, start from its record: reuse its prompt and references, change one thing, and keep the result as the next number beside it. Records made before `style.md` existed have `"style": null`, and their prompts carry the style inline.

Prompts must not name people, places or accounts: everything in them goes to OpenAI, and the records are public.
