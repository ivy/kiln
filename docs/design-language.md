# kiln's design language

kiln's look is called **Beyond the Horizon**: expansive, quiet, precise and atmospheric. A night sky over layered mountains, in Catppuccin Mocha's colours, with one mauve accent. It runs unchanged from the boot splash through the disk unlock, the login screen, the desktop, the lock screen and privileged prompts.

## Colour

The palette is [Catppuccin Mocha](https://catppuccin.com/palette/). Surfaces use semantic tokens, mapped to the palette in one place, so nothing hard-codes a colour.

| Token | Mocha colour | Hex | Use |
|---|---|---|---|
| `canvas` | Crust | `#11111b` | Boot, unlock and lock backgrounds; the deepest surface |
| `surface` | Base | `#1e1e2e` | Windows and panels |
| `surface-raised` | Surface 0 | `#313244` | Inactive controls, input fields |
| `border` | Surface 2 | `#585b70` | Dividers, field outlines |
| `text-muted` | Overlay 1 | `#7f849c` | Secondary text |
| `text` | Text | `#cdd6f4` | Primary text |
| `accent` | Mauve | `#cba6f7` | Focus, progress, the active workspace, the logo |
| `info` | Blue | `#89b4fa` | Links, informational state |
| `success` | Green | `#a6e3a1` | Success |
| `warning` | Yellow | `#f9e2af` | Warnings |
| `critical` | Red | `#f38ba8` | Errors, destructive actions |

A state is never shown by colour alone: an icon or a word goes with it.

## Type

- **Terminal and code:** FiraCode Nerd Font Mono, with ligatures.
- **Interface:** Inter.
- A fallback stack for scripts and emoji the two don't cover. Nerd Font glyphs never stand in for a labelled control.

## Brand

- The mark is two overlapping mountain peaks drawn as a single mauve line.
- The wordmark is `kiln` in lowercase, light weight and widely letter-spaced.
- The wallpapers are the same night sky and mountains, in dark and light variants.

## Iconography

- Icons are the mark's line: one weight, round caps and joins, straight segments and gentle angles, in `accent` on dark surfaces.
- Status icons sit on a 24-unit grid. A level (signal, volume, charge) is shown by how many parts are lit, and the unlit parts are drawn as hairlines rather than in a fainter colour, so they survive a one-colour icon font.
- Tray icons are status icons too. An app that hands the tray its own picture gets a symbolic icon in the mark's line, named for its desktop entry's icon, which the bar tints like the rest (`image/noctalia-icons/draw.py`).
- App icons and the dock follow [dock-and-app-icons.md](dock-and-app-icons.md): rounded tiles tinted from each app's accent, layered horizon shapes across the lower part, and one symbol. They are installed as the Kiln icon theme; apps without one keep Yaru's purple icons.
- Generated art starts from [art/style.md](../art/style.md) and is kept with a record of how it was made ([art/README.md](../art/README.md)).

## Interaction

- Tiling first and keyboard first, and everything is also reachable with a pointer.
- Minimal chrome and generous space. One icon family.
- Motion says what changed. It is short and subtle, and reduced motion turns it off.
- Notifications arrive at an edge without moving work around. Telemetry appears when it matters and leaves; there is no permanent dashboard.
- Named workspaces, predictable focus, a scratch workspace, and a way to discover shortcuts without leaving the keyboard.

## Authentication surfaces

Each prompt says what it unlocks, so they can't be mistaken for one another:

- **Disk unlock**, in the boot splash: the mark, the wordmark, a lock and **Unlock Disk**. It takes the disk passphrase or the recovery key.
- **Login:** the owner's name and a password field.
- **Lock screen:** an opaque `canvas` surface, never a blurred picture of the desktop, and the owner's name.
- **Privileged prompts** name the application and the action.

## Accessibility

- Text contrast of at least 4.5:1, and a visible focus indicator everywhere.
- Every kiln surface works from the keyboard alone.
- Reduced motion, text scaling and a high-contrast option.
- Authentication prompts show which method they want, why one failed, and how to recover.
