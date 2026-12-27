# kiln's design language

kiln's look is called **Beyond the Horizon**: expansive, quiet, precise and atmospheric. A night sky over layered mountains, in Catppuccin's colours, with one mauve accent. It runs unchanged from the boot splash through the disk unlock, the login screen, the desktop, the lock screen and privileged prompts.

## Principles

- **Content brings the colour.** Covers, photos and documents are the vivid things on screen. The interface around them is flat, with no gradients, blurs or washes taken from the content.
- **Dark mode rests your eyes.** Nothing glows until you look at it. Pictures you are browsing sit back at 80% opacity, and the one under the pointer or the keyboard focus comes up to full. What you have chosen, such as the open album or the playing track, stays at full. Light mode shows every picture at full.
- **Hover never looks like selected.** One fill means "you are here". A row that has nothing extra to show on hover doesn't change.
- **The arrow stays an arrow.** Controls don't turn the cursor into a hand; their shape and hover state say they can be clicked. Text fields, drag handles and disabled controls have their own cursors.
- **One accent, used sparingly.** Mauve marks what is active, focused or in progress, and the one main action in a view. Everything else is neutral.
- **One desktop, not a set of apps.** Text, rows, corners and gaps are the same size in the bar, the shell and every app kiln styles.
- **The window manager draws the frame.** A tiled app has no title bar or window buttons of its own.
- **Light and dark are equals.** Both are designed and checked, and an app follows the system from one to the other while it runs.

## Colour

The palette is [Catppuccin](https://catppuccin.com/palette/): Mocha in the dark, Latte in the light. Surfaces use semantic tokens, mapped to the palette in one place, so nothing hard-codes a colour.

| Token | Dark (Mocha) | Light (Latte) | Use |
|---|---|---|---|
| `canvas` | Crust `#11111b` | Crust `#dce0e8` | Boot, unlock and lock backgrounds; the backdrop of a full-screen picture |
| `surface-sunken` | Mantle `#181825` | Mantle `#e6e9ef` | Sidebars, toolbars and status strips |
| `surface` | Base `#1e1e2e` | Base `#eff1f5` | Windows, panels, menus, input fields |
| `surface-raised` | Surface 0 `#313244` | Surface 0 `#ccd0da` | Quiet buttons, chips, the selected row, dividers |
| `border` | Surface 2 `#585b70` | Surface 2 `#acb0be` | Outlines that have to stand out |
| `text-muted` | Subtext 0 `#a6adc8` | Subtext 1 `#5c5f77` | Secondary text |
| `text` | Text `#cdd6f4` | Text `#4c4f69` | Primary text |
| `accent` | Mauve `#cba6f7` | Mauve `#8839ef` | Focus, progress, the active item, the main action, the logo |
| `on-accent` | Crust `#11111b` | Base `#eff1f5` | Text and icons on `accent` |
| `info` | Blue `#89b4fa` | Blue `#1e66f5` | Links, informational state |
| `success` | Green `#a6e3a1` | Green `#40a02b` | Success |
| `warning` | Yellow `#f9e2af` | Yellow `#df8e1d` | Warnings |
| `critical` | Red `#f38ba8` | Red `#d20f39` | Errors, destructive actions |

Some pairs fall below 4.5:1 in the light:

- `accent` as text goes on `surface` only. A selected row on `surface-raised` keeps its text in `text` and tints its icon.
- `text-muted` goes on `surface` and `surface-sunken`, not on `surface-raised`.
- `info`, `success` and `warning` colour an icon or a mark. The words beside it are in `text`.

A state is never shown by colour alone: an icon or a word goes with it.

## Type

- **Interface:** Inter.
- **Terminal and code:** FiraCode Nerd Font Mono, with ligatures.
- A fallback stack for scripts and emoji the two don't cover. Nerd Font glyphs never stand in for a labelled control.

Sizes are logical pixels, before the display's scale:

| Role | Size / line | Weight | Use |
|---|---|---|---|
| Label | 11 / 14 | 500 | Section labels, badges |
| Body | 12 / 16 | 400, or 500 for controls | Almost everything, including the bar |
| Heading | 14 / 20 | 600 | A section in a page |
| Title | 18 / 24 | 600 | The featured item, a dialog |
| Page | 24 / 32 | 600 | One per page |

Hierarchy comes from weight and `text-muted` before size. Nothing is heavier than 600. Numbers that change or line up use tabular figures.

## Space and shape

- **Spacing** is 4, 8, 12, 16, 24 or 32 px: 8 between related controls, 12 inside a panel, 24 around a page.
- **Controls and list rows** are 28 px high. The bar is 24 px. A toolbar or player strip is 48 px.
- **Corners** are 6 px on windows, controls, covers and menus. Pills and circles are for switches and dots.
- **Windows** sit 8 px from each other and from the screen edge, with a 1 px border that takes `accent` on the focused window.
- **Progress and level lines** are 4 px thick with a round end.
- **Dividers** are 1 px of `surface-raised`. A change of surface does the job where it can.

## Depth

Interface surfaces are flat. Pictures and things that float get a shadow, tinted with the theme's text colour in the light and black in the dark:

| Level | Light | Dark | Use |
|---|---|---|---|
| Near | `0 1px 2px` at 22%, `0 6px 14px -4px` at 34% | the same at 40% and 50% | Covers in a grid, menus |
| Far | `0 2px 6px` at 18%, `0 28px 56px -20px` at 50% | the same at 35% and 65% | One large picture on `canvas` |

A cover also has a 1 px inner hairline of `text`, at 14% in the light and 8% in the dark, so a white one keeps its edge on a light page.

Controls that appear over a picture carry their own background, or shade only the edge they sit on. They never darken the whole picture.

## Motion

Movement takes 0.3 s and eases out (`cubic-bezier(0.22, 1, 0.36, 1)`); hover and focus take 0.2 s. It says what changed, and reduced motion turns it off.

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
- Notifications arrive at an edge without moving work around. Telemetry appears when it matters and leaves; there is no permanent dashboard.
- Named workspaces, predictable focus, a scratch workspace, and a way to discover shortcuts without leaving the keyboard.

## Small windows

Windows are tiled, so half and quarter size are everyday sizes, not edge cases. Content comes first at every size: a quarter-size album page shows tracks without scrolling.

- Don't name what the page already shows. No "Album" above an album, and no page title that repeats the sidebar.
- Below 768 px wide the sidebar becomes a menu button in the bottom strip. Pinned side panels close, and floating titles and column headings go away.
- Pictures and padding shrink before content does: a 96 px cover, 12 px edges, and titles at 18 px. Type below that keeps its size.
- Details such as genres, links and notes go after the main list. In a wide window they sit in a column beside it.
- One left edge per page. Everything in a column starts on it, including the first icon of a row.
- A control keeps its place at every size. In a player the track is on the left, playback in the centre, volume and extras on the right.
- As space runs out, extras go first, then the track's details. Playback goes last.
- A window under 240 px high shows one thing. For a music player that is the player.

## Skinning an app

1. Use the app's own theme support, so an update doesn't undo it. Avoid patching the app.
2. Map its colours to the tokens above, in a light and a dark theme that share one layout.
3. Set its text to 12 px and its rows to 28 px through its own type and spacing settings. Interface zoom is the last resort, since it scales pictures too.
4. Remove its title bar, and any gradient, blur or glow behind content.
5. Leave one filled `accent` button in a view.
6. Turn on its follow-the-system setting, then change the system's mode while the app runs and see it follow.
7. Look at every kind of page in both modes: a list, a grid, a detail page, a menu, settings, and whatever goes full screen. White pictures on the light theme show missing edges first.

A theme for an app the image includes belongs in kiln. A theme for an app the owner chose belongs in their dotfiles ([ADR 0004](adrs/0004-dotfiles-own-the-developer-environment.md)).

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
