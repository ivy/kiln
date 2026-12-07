# Dock and application icon style guide

How kiln's dock and its application icons look and behave. It refines the iconography in [design-language.md](design-language.md).

![Five app icons in a floating dock: a green terminal, a blue globe with a running indicator beneath it, a mauve folder, a peach key and a pink picture, each on a dark tile tinted in its accent, with angular horizon shapes across its lower part.](../art/references/dock-style.jpg)

The reference image establishes the intended aesthetic, not a pixel-perfect implementation specification.

## Design intent

kiln's interface embodies quiet futurism: precise, atmospheric, understated, and deliberately crafted. The dock should feel like a natural extension of the desktop environment without competing with the wallpaper.

The visual language combines matte surfaces, layered vector geometry, restrained illumination, and the Catppuccin Mocha palette.

## Application icons

- Consistent rounded-square silhouettes with moderately rounded corners.
- Individually tinted, dark surfaces derived from each application's accent colour.
- Recognizable, geometrically precise symbols with consistent visual weight.
- Subtle, overlapping angular shapes across the lower portion of each icon, creating depth and a suggestion of the horizon.
- Thin, low-contrast borders with a slight directional highlight.
- Depth achieved through tonal variation and layered vector shapes rather than simulated physical materials.
- No texture, heavy bevels, pronounced reflections, or decorative star fields.

Icons should remain immediately recognizable at small sizes.

## Colour palette

Use Catppuccin Mocha as the foundation, with distinct application accents.

| Application | Accent | Colour |
|-------------|--------|--------|
| Terminal | Green | `#a6e3a1` |
| Browser | Blue | `#89b4fa` |
| Files | Mauve | `#cba6f7` |
| Passwords | Peach | `#fab387` |
| Gallery | Pink | `#f5c2e7` |
| Settings | Lavender | `#b4befe` |
| Notes | Yellow | `#f9e2af` |

Backgrounds should use darker, desaturated derivatives of their corresponding accent colours. Foreground symbols should provide clear contrast without appearing luminous.

In light mode the icons take Catppuccin Latte's accents on pale tiles, the accent lifted toward white, with the symbol in the deeper accent. They were drawn by giving the image model the dark icons as a reference ([art/boards/app-icons-light-1.png](../art/boards/app-icons-light-1.png)), so the two sets keep one geometry.

## Dock surface

- Floating, horizontally centred container.
- Dark, subtly translucent surface.
- Rounded outer silhouette with a fine, continuous border.
- Slight directional highlight along the upper edge.
- Consistent spacing and generous but compact internal padding.
- Minimal ambient shadow to establish separation from the wallpaper.

The dock should visually contain the applications without resembling a heavy physical enclosure.

## Interaction and motion

- **Idle:** matte, subdued, visually stable.
- **Hover:** slight elevation or brightening with a restrained highlight.
- **Running:** small accent-coloured indicator beneath the application.
- **Focused:** slightly stronger indicator and localized illumination.
- **Launching:** brief, subtle motion acknowledging activation.
- **Urgent:** a distinguishable, restrained notification state.

Illumination should communicate state rather than serve as permanent decoration. Transitions should feel smooth and responsive, with reduced-motion support.

## Implementation principles

- Author application artwork as scalable SVGs.
- Keep icon artwork, interaction states, and dock rendering independent.
- Derive colours from shared theme tokens.
- Validate visual consistency at 24, 32, 48, 64, and 128 pixels.
- Preserve the ability to introduce subtle environment-driven lighting in the future without redesigning the icon assets.

## Avoid

- Neon or RGB gaming aesthetics.
- Glossy, skeuomorphic materials.
- Thick borders, bevels, and excessive shadows.
- Generic monochromatic toolbar glyphs.
- Excessive animation or persistent pulsing.
- Literal miniature copies of the desktop wallpaper.

## Acceptance criteria

The dock should feel cohesive without making every application look identical. Each icon should have enough individual character to be recognizable at a glance, while sharing a consistent geometry, material treatment, and visual language.

The result should feel engineered, not decorated.
