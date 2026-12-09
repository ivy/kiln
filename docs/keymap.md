# Keymap: an audit and a proposal

This is the spike for kiln#138. The owner, Ivy, wants keyboard shortcuts closer to macOS where possible, while leaving room for Hyprland's tiling and kiln's other tools. It inventories every binding kiln ships, lists the collisions with macOS muscle memory, and proposes a keymap. It changes no binding.

Throughout, Cmd means Super and Opt means Alt, as kiln maps them today.

## Sources

- **Omarchy v4.0.4**: `default/hypr/bindings/{media,clipboard,tiling,utilities,voxtype,applications}.lua`, loaded in that order by `default/hypr/omarchy.lua`. No other file under `default/hypr/` calls `o.bind` or `hl.bind`; `helpers.lua` defines `o.bind`, which wraps `hl.bind`.
- **kiln**: `files/system/usr/share/kiln/desktop/hyprland.lua`. The Containerfile appends `dofile("/usr/share/kiln/desktop/hyprland.lua")` to Omarchy's `omarchy.lua`, so it runs after Omarchy's bindings. Its `rebind` unbinds a key and binds it again, and its bare `hl.unbind` calls drop a binding.
- **The owner's own** `~/.config/hypr/bindings.lua` loads after both. kiln ships Omarchy's template for it, which is all comments.
- **Noctalia** at its v5.6.0 tag, and **Vicinae** at v0.31.0, from local checkouts. kiln installs Noctalia from Fedora and Vicinae from a COPR (`image/packages.txt`). This spike didn't check which versions the image has.
- **Hyprland** 0.56.2, per [omarchy-shell-on-fedora.md](spikes/omarchy-shell-on-fedora.md). No Hyprland source was read for this spike.

Omarchy binds some keys by keycode, not keysym: `code:10`–`code:19` are the digits 1–0, `code:20`/`code:21` are `-`/`=`, `code:34`/`code:35` are `[`/`]`, and `code:201` is F23, which Copilot keys send with Super+Shift.

Omarchy's preinstalled-app bindings in `applications.lua` are active on kiln. They are gated by `o.preinstalled_bindings_enabled()`, which returns true unless `omarchy_preinstalled_bindings` is false or `~/.local/state/omarchy/preinstalls-removed` exists, and kiln sets neither.

## Findings

### Collisions and near-misses

Each row is a key a macOS hand reaches for, what kiln does with it today, and what the hand expected. They are ordered by how much damage a slip does.

| Keys | kiln does | macOS does | Effect of a slip |
|------|-----------|------------|------------------|
| Super+Shift+3, 4, 5 | Moves the window to workspace 3, 4 or 5 and follows it (`tiling.lua`) | Screenshot: screen, region, toolbar | The window leaves the screen and the view jumps workspaces |
| Super+/ | Steps the monitor's scale up (`omarchy-hyprland-monitor-scaling up`) | Nothing system-wide | Everything resizes; see below |
| Super+W | Closes the whole window (`hl.dsp.window.close()`) | Closes the tab or document | A browser loses every tab in the window |
| Ctrl+Alt+Delete | Closes all windows (`omarchy-hyprland-window-close-all`) | Nothing; a Windows reflex | Every window closes |
| Super+T | Toggles floating | New tab | The window detaches from the tiling |
| Super+F | Full screen | Find | The window goes full screen |
| Super+S | Toggles the scratchpad | Save | The scratchpad opens over the work |
| Super+Ctrl+Q | Calculator (`omacalc`) | Lock screen | The calculator opens and the screen stays unlocked |
| Super+Ctrl+Space | Noctalia's wallpaper panel | Emoji and symbols | The wallpaper panel opens; kiln's emoji picker is Super+Ctrl+E |
| Super+Tab | Next workspace | App switcher | The view changes workspace |
| Super+Left/Right/Up/Down | Moves focus between windows | Start or end of line or document | Focus leaves the text field |
| Super+Backspace | Toggles window transparency | Delete to line start; Move to Trash in a file manager | The window turns transparent |
| Super+, | Dismisses notifications | App settings | A notification goes away |
| Super+L, O, P, K, G, J | Layout toggle, pop out, pseudo-tile, cheat sheet, group, split | Address bar, open, print, (app-specific), find next, downloads | A tiling change |
| Super+1…9 | Switches workspace | Selects browser tab 1…9 | The view changes workspace |
| Super+Ctrl+C | Region screenshot (kiln) | Nothing | One finger away from Super+C, copy |

Three findings stand out.

**Super+Shift+digit is the worst collision.** Cmd+Shift+4 is among the most-used macOS shortcuts, and on kiln it moves the focused window to workspace 4 and follows it there. The silent variant, Super+Shift+Alt+digit, moves the window without following.

**Super+/ and Super+Shift+/ are the same physical key.** Super+/ steps the scale up and Super+Alt+/ steps it down. Super+Shift+/ opens 1Password (`applications.lua`, `omarchy-launch-1password`; kiln installs 1Password from its repository). A missed Shift changes the scale. The script steps through `1 1.25 1.6 2 3 4`, rounding each step to a scale the mode divides into evenly, so one press goes from 2 to 3 (or the next clean scale) and two presses go from 2 to 4. The script also writes the new scale into `~/.config/hypr/monitors.lua` when that file still has Omarchy's catch-all monitor line, so an accidental change survives a reboot. Every change is logged with its parent process to `~/.local/state/omarchy/monitor-scaling.log`, which can show what happened when the scale jumped from 2 to 4.

**Cmd+C, V and X work, but Cmd+A, Z, Q, N do not.** Omarchy's `clipboard.lua` binds Super+C, Super+V and Super+X to send Ctrl+C, Ctrl+V and Ctrl+X to the focused surface, including layer-shell surfaces such as Vicinae and Noctalia's panels. In a window tagged `terminal` it sends Ctrl+Insert and Shift+Insert instead, which Omarchy's Ghostty config binds to copy and paste. Nothing does the same for Super+A, Super+Z, Super+Q or Super+N: they're unbound and do nothing. Hands that trust Cmd+C get no feedback when Cmd+Z silently fails.

### Free combinations

These are unbound after kiln's overrides:

- Super+Ctrl+1…0 and Super+Ctrl+Shift+1…0. Omarchy binds Super+Ctrl+1…9 to its bar's panels, which kiln unbinds, and never binds Super+Ctrl+0 or Super+Ctrl+Shift+digits.
- Super+Alt+6…0. Super+Alt+1…5 switch to a window in a group.
- Super plus A, B, D, E, H, I, M, N, Q, R, U, Y or Z.
- Super+Shift plus H, I, J, K, L, Q, R, T, U, V or Z.
- Super+Ctrl plus G, J, M, R, S, U or Y. kiln unbinds Super+Ctrl+S (Omarchy's share menu) and Super+Ctrl+R (reminders).
- Super+Alt plus most letters; A, B, C, D, E, H, I, J, L, M, N, O, P, Q, R, T, U, V, W, X, Y and Z are free.
- Super+Ctrl+Alt+F, Super+Ctrl+Alt+= and Super+Ctrl+Alt+-.

### Other things the inventory turned up

- **Vicinae may take Alt+Space.** At v0.31.0, Vicinae's `global_shortcuts.toggle` defaults to `alt+space` (`src/server/src/config/config.hpp`). It registers it through the `xx-hotkey` or `vicinae-hotkey` Wayland protocol when the compositor offers one. kiln's Vicinae config sets neither the shortcut nor its absence. Whether Alt+Space opens Vicinae on kiln wasn't tested. Vicinae's sample `config.jsonc` says the Linux default is `super+control+space`, which would collide with kiln's wallpaper key, but the code says `alt+space`.
- **Super+X inside Vicinae is untested.** Super+X sends Ctrl+X to the focused surface, and Vicinae's default `action.remove` is Ctrl+X. In clipboard history, a Cmd+X reflex could remove the selected entry.
- **Bindings for apps kiln doesn't ship.** Super+Shift+G (Signal) and Super+Shift+M (Spotify) launch apps that aren't in `image/packages.txt`. What their launchers do when the app is missing wasn't checked. The web-app bindings (ChatGPT, Grok, HEY, Google, WhatsApp, X, YouTube) open in the browser.
- **Two screenshot paths.** Print runs Omarchy's `omarchy-capture-screenshot` (grim, slurp and the Tensaku editor), while kiln's Super+Ctrl+C runs `noctalia msg screenshot-region`.
- **Where Cmd sits.** On a Mac keyboard, Cmd is the key next to the space bar. On a PC laptop that key is Alt, with Super one further out. xkeyboard-config has `altwin:swap_lalt_lwin`, which swaps the left Alt and Super keys and can be set through Hyprland's `kb_options`, which Omarchy's `input.lua` already sets to `compose:caps,shift:both_capslock_cancel`.

## Proposal

### Approach to app shortcuts

There are three ways to make Cmd+letter do what it does on a Mac.

**Extend Omarchy's universal shortcuts (recommended).** Bind Super+letter to send Ctrl+letter to the focused surface, or a terminal's own chord when the window is tagged `terminal`. Omarchy's `clipboard.lua` already does this for C, V and X with `hl.dsp.send_key_state`, which kiln loads today, so the mechanism runs on kiln's Hyprland. Its comment says it uses a 50 ms down/up pair because Hyprland's `send_shortcut` sometimes leaves synthetic keys stuck.

- Good: opt-in per letter. Everything not on the list stays free for tiling.
- Good: Ctrl keeps its meaning, so Ctrl+C still interrupts a shell and Ctrl+R still searches history.
- Good: it reaches layer-shell surfaces (Vicinae, Noctalia) as Super+C does now.
- Bad: one binding per shortcut to maintain, including Shift variants such as Cmd+Shift+T and Cmd+Shift+Z.
- Bad: a synthetic chord doesn't repeat while held, and apps' menus still show Ctrl.
- Bad: terminals need per-letter care. Ctrl+Z would suspend the foreground job and Ctrl+W deletes a word, so the terminal branch must send Ghostty's own chords (to confirm with `ghostty +list-keybinds --default` on the device) or nothing.

**Swap Super and Ctrl at the input layer** (`ctrl:swap_lwin_lctl`, which xkeyboard-config 2.47 has). Every app gets Cmd-as-Ctrl with no list to maintain, but the physical Ctrl key becomes Super for the window manager, and in a terminal Cmd+C becomes Ctrl+C, an interrupt, as on stock Linux. Omarchy's Super+C universal copy would then sit on the physical Ctrl key. Not recommended.

**A remapping daemon such as keyd.** keyd isn't in kiln's image (`image/packages.txt`), so this spike didn't evaluate it.

### Recommendation

1. **kiln owns its keymap.** ADR 0003 leaves this decision to this audit. kiln's file already rebinds 34 of Omarchy's keys and unbinds 11, and the first wave below changes about 40 more, most of them the 30 digit rows. A kiln keymap file that replaces Omarchy's binding files, with Omarchy's universal-shortcut helper carried over under its licence notice, avoids an override that has to follow every Omarchy change. A guarded edit to `default/hypr/omarchy.lua`, next to the `dofile` kiln already appends there, would drop the `require`s of Omarchy's binding files. Omarchy's `omarchy-menu-keybindings` reads bindings by evaluating `~/.config/hypr/hyprland.lua`, so the Super+K cheat sheet would list kiln's file.
2. **Cmd for apps, Super+Ctrl for moving things.** Super+letter follows macOS for the letters that fire most often. Window-manager actions that collide move to Super+Ctrl or Super+Alt. Workspace switching stays on Super+1…0.
3. **Land it in two waves.** The first wave fixes the collisions that cost work. The second wave (L, O, P, K, G, J, R, comma, Tab) waits until the first has been lived with.

### First wave

| Keys | Proposed | Today |
|------|----------|-------|
| Super+C, V, X | Copy, paste, cut (unchanged) | Same |
| Super+A | Select all (Ctrl+A; terminal: Ghostty's select-all chord) | Unbound |
| Super+Z / Super+Shift+Z | Undo / redo (Ctrl+Z / Ctrl+Shift+Z; terminal: nothing) | Unbound |
| Super+F | Find (Ctrl+F; terminal: Ghostty's search chord, if any) | Full screen |
| Super+T / Super+Shift+T | New tab / reopen closed tab (Ctrl+T / Ctrl+Shift+T; terminal: Ghostty's new-tab chord) | Toggle floating / unbound |
| Super+N | New window (Ctrl+N; terminal: Ghostty's new-window chord) | Unbound |
| Super+S | Save (Ctrl+S; terminal: nothing) | Toggle scratchpad |
| Super+W | Close tab (Ctrl+W; terminal: Ghostty's close-surface chord) | Close window |
| Super+Q | Close window (`hl.dsp.window.close()`) | Unbound |
| Super+M | Move window to the scratchpad, as a minimize | Unbound |
| Super+Ctrl+F | Full screen | Tiled full screen |
| Super+Ctrl+Alt+F | Tiled full screen | Unbound |
| Super+Alt+T | Toggle floating | Unbound |
| Super+Ctrl+S | Toggle scratchpad | Unbound |
| Super+Ctrl+1…0 | Move window to workspace and follow | Unbound |
| Super+Ctrl+Shift+1…0 | Move window to workspace silently | Unbound |
| Super+Shift+3 | `noctalia msg screenshot-fullscreen` | Move window to workspace 3 |
| Super+Shift+4 | `noctalia msg screenshot-region` | Move window to workspace 4 |
| Super+Shift+5 | `noctalia msg screenshot-window` | Move window to workspace 5 |
| Super+Shift+Alt+4 | `noctalia msg screenshot-region --annotate` | Move window silently to workspace 4 |
| Print | `noctalia msg screenshot-region` | Omarchy's grim/slurp capture |
| Super+Ctrl+Q | Lock (as Super+Ctrl+L) | Calculator |
| Super+Ctrl+Space | Emoji picker (as Super+Ctrl+E) | Wallpaper panel |
| Super+/, Super+Alt+/ | Unbound | Monitor scale up / down |
| Super+Ctrl+Alt+= / - | Monitor scale up / down | Unbound |
| Super+Shift+/ | 1Password (unchanged) | Same |

Super+Shift+digit and Super+Shift+Alt+digit are no longer used for moving windows, so the rest of those rows are free. The calculator stays on the calculator key, and Vicinae's root search already evaluates arithmetic. The wallpaper panel moves to a free chord such as Super+Ctrl+Alt+Space.

### Screenshots

Noctalia's `screenshot-region`, `screenshot-window` and `screenshot-fullscreen` (with an optional `pick`, `all` or monitor argument) all exist at v5.6.0, along with `screenshot-annotate`. By default each saves a PNG to the Pictures directory and copies it to the clipboard (`save_to_file` and `copy_to_clipboard` default to true), so the macOS Ctrl variants (copy only) aren't needed. `screenshot-window` captures the focused window through `ext-foreign-toplevel`. Its code has an error path for compositors that don't offer this, so it needs a test on kiln's Hyprland. In the region overlay, Escape cancels, Ctrl+C copies, Ctrl+S saves and Ctrl+A selects the whole desktop (`[keybinds]`, configurable).

For an editor, Noctalia has its own annotation overlay (`--annotate` or `screenshot-annotate`), which needs nothing else installed. Gradia (`be.alexandervanhee.gradia`, preinstalled from Flathub) could take the image through Noctalia's `--pipe-to-command`, which sends a PNG to the command set as `[shell.screenshot] pipe_command`. Gradia's GitHub README documents only `--screenshot=INTERACTIVE` and `--screenshot=FULL`, not opening a file or reading stdin, so that has to be confirmed before it's wired up. Window shots must come from Noctalia, not from Gradia's own capture: the task brief says xdg-desktop-portal-hyprland offers no window shots (not checked against its source here). The recommendation is Noctalia's annotation first, and Gradia as the pipe target once its stdin is confirmed.

### Scaling

Take scaling off Super+/ entirely, because the step it takes is large, it persists across reboots and it sits under 1Password's key. A three-modifier chord (Super+Ctrl+Alt+= and -) keeps it reachable without being a slip away from anything. Alternatively, drop the keys and leave scaling to the display settings and `omarchy-hyprland-monitor-scaling` from a terminal or the launcher.

### Left as they are, and why

- **Super+1…0 for workspaces.** These are the most-used tiling keys, and Cmd+digit for browser tabs is the cost. Ctrl+1…9 still selects tabs.
- **Super+arrows for focus.** Moving focus is frequent. The cost is Cmd+arrow text navigation, which Home/End still cover.
- **Super+Space for the launcher.** It already matches Spotlight.
- **The media and hardware keys.** They match macOS's function row.

## Open questions for Ivy

1. Should kiln own its keymap outright, taking Omarchy's binding files out, or keep layering rebinds?
2. Super+W closes a tab and Super+Q closes the window: is that the split you want?
3. Should Super stay where it is, or swap the left Alt and Super keys (`altwin:swap_lalt_lwin`) so Cmd sits beside the space bar as on a Mac?
4. Should the scaling keys move to Super+Ctrl+Alt+= and -, or go away?
5. Which screenshot editor: Noctalia's annotation, Gradia, or Omarchy's Tensaku on Print?
6. Should Super+Tab switch workspaces (today) or open Noctalia's window switcher (`noctalia msg window-switcher`) like Cmd+Tab?
7. Should Omarchy's preinstalled app and web-app bindings be kept, pruned, or disabled?
8. Does Alt+Space open Vicinae on the laptop today? If so, keep it or turn it off?

## Inventory

This is every binding in effect on kiln. Source is the Omarchy v4.0.4 file (`tiling`, `apps` for `applications`, `clip` for `clipboard`, `media`, `util` for `utilities`, `vox` for `voxtype`) or `kiln` where kiln's file rebinds the key. The macOS column is filled only where macOS has a default with the same purpose.

### Windows and tiling

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Super+W | Close window | tiling | Cmd+W (closes a window or tab) |
| Ctrl+Alt+Delete | Close all windows | tiling | — |
| Super+J | Toggle split direction | tiling | — |
| Super+P | Pseudo-tile | tiling | — |
| Super+T | Toggle floating | tiling | — |
| Super+F | Full screen | tiling | Cmd+Ctrl+F |
| Super+Ctrl+F | Tiled full screen | tiling | — |
| Super+Alt+F | Full width (maximize) | tiling | — |
| Super+O | Pop out (float and pin) | tiling | — |
| Super+Alt+Home / Super+Home | Save / restore window width | tiling | — |
| Super+L | Toggle workspace layout | tiling | — |
| Super+arrows | Move focus | tiling | — |
| Super+Shift+arrows | Swap window | tiling | — |
| Alt+Tab / Alt+Shift+Tab | Cycle windows, raising the active one | tiling | Cmd+` (windows of one app) |
| Super+- / Super+= | Resize width by 100 px | tiling | — |
| Super+Shift+- / Super+Shift+= | Resize height by 100 px | tiling | — |
| Super+Alt+(Shift+)- / = | Resize by 25 px | tiling | — |
| Super+Ctrl+(Shift+)- / = | Resize by 300 px | tiling | — |
| Super+left drag / right drag | Move / resize window | tiling | — |
| Super+Backspace | Toggle transparency | util | — |
| Super+Shift+Backspace | Toggle gaps | util | — |
| Super+Ctrl+Backspace | Toggle single-window square aspect | util | — |
| Super+/ / Super+Alt+/ | Monitor scale up / down | tiling | — |

### Groups

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Super+G | Toggle group | tiling | — |
| Super+Alt+G | Move window out of group | tiling | — |
| Super+Alt+arrows | Move window into group in that direction | tiling | — |
| Super+Alt+Tab / Super+Alt+Shift+Tab | Next / previous window in group | tiling | — |
| Super+Ctrl+Left / Right | Previous / next window in group | tiling | — |
| Super+Alt+scroll | Next / previous window in group | tiling | — |
| Super+Alt+1…5 | Switch to group window 1…5 | tiling | — |

### Workspaces and monitors

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Super+1…0 | Switch to workspace 1…10 | tiling | Ctrl+1…9, when enabled in Keyboard Shortcuts |
| Super+Shift+1…0 | Move window to workspace and follow | tiling | — |
| Super+Shift+Alt+1…0 | Move window to workspace silently | tiling | — |
| Super+S | Toggle scratchpad | tiling | — |
| Super+Alt+S | Move window to scratchpad | tiling | — |
| Super+Tab / Super+Shift+Tab | Next / previous workspace | tiling | Ctrl+Right / Ctrl+Left |
| Super+Ctrl+Tab | Previous workspace used | tiling | — |
| Super+scroll | Next / previous workspace | tiling | — |
| Super+Shift+Alt+arrows | Move workspace to monitor | tiling | — |
| Ctrl+Alt+Tab / Ctrl+Alt+Shift+Tab | Focus next / previous monitor | tiling | — |
| Super+Ctrl+Delete | Toggle laptop display | util | — |
| Super+Ctrl+Alt+Delete | Toggle laptop display mirroring | util | — |

### Apps

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Super+Return | Terminal (Ghostty) | kiln | — |
| Super+Shift+Return, Super+Shift+B | Browser | apps | — |
| Super+Shift+Alt+B | Private browser window | apps | — |
| Super+Shift+F | File manager (Luciole) | kiln | — |
| Super+Alt+Shift+F | File manager in the terminal's directory | kiln | — |
| Super+Shift+N | Editor | apps | — |
| Super+Alt+Return | Terminal with tmux | apps | — |
| Super+Ctrl+Return | Herdr | apps | — |
| Super+Shift+M / Super+Shift+Alt+M | Spotify / cliamp | apps | — |
| Super+Shift+D | Nothing: kiln unbinds Omarchy's Docker TUI, as it has no Docker | kiln | — |
| Super+Shift+G | Signal | apps | — |
| Super+Shift+O | Obsidian | apps | — |
| Super+Shift+W | Omawrite | apps | — |
| Super+Shift+/ | 1Password | apps | — |
| Super+Shift+A / Super+Shift+Alt+A | ChatGPT / Grok (web apps) | apps | — |
| Super+Shift+C | HEY Calendar | apps | — |
| Super+Shift+E / Super+Shift+Alt+E | HEY / new email | apps | — |
| Super+Shift+Y | YouTube | apps | — |
| Super+Shift+Alt+G / Super+Shift+Ctrl+G | WhatsApp / Google Messages | apps | — |
| Super+Shift+P / Super+Shift+S | Google Photos / Google Maps | apps | — |
| Super+Shift+X / Super+Shift+Alt+X | X / new post | apps | — |
| Super+Shift+Ctrl+A | Agent picker (`omarchy-agent --pick`) | util | — |
| Super+Ctrl+T | btop | util | — |
| Super+Ctrl+Q, Calculator key | Calculator (`omacalc`) | util | — |
| Super+Ctrl+X, F9 (hold) | Dictation, only if `voxtype` is installed (it isn't in the image) | vox | — |

### Launcher, shell and menus

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Super+Space | Vicinae launcher | kiln | Cmd+Space |
| Super+Shift+F23 (Copilot key) | Vicinae launcher | kiln | — |
| Super+Alt+Space | Noctalia control center | kiln | — |
| Super+Ctrl+V | Vicinae clipboard history | kiln | — |
| Super+C / V / X | Universal copy / paste / cut | clip | Cmd+C / V / X |
| Super+Ctrl+E | Emoji (Noctalia launcher, `/emo`) | kiln | Cmd+Ctrl+Space |
| Super+K | Keybinding cheat sheet | util | — |
| Super+Alt+K / Super+Ctrl+K | Tmux / Herdr cheat sheet | util | — |
| Super+Ctrl+O | Control center, home | kiln | — |
| Super+Ctrl+H / A / B / D / W / P | Control center: system, audio, Bluetooth, display, network, power | kiln | — |
| Super+Ctrl+Alt+D | Control center, calendar | kiln | — |
| Super+Shift+Space | Toggle the bar | kiln | — |
| Super+Ctrl+Space | Wallpaper panel | kiln | — |
| Super+Shift+Ctrl+Space | Light or dark | kiln | — |
| Super+Ctrl+Alt+T / B / W | Notify the time / battery / weather | util | — |
| Super+Ctrl+Alt+R / Super+Shift+Ctrl+R | Show / clear reminders | util | — |
| Super+Ctrl+Period | Transcode | util | — |
| Super+Ctrl+Z / Super+Ctrl+Alt+Z | Cursor zoom in / reset | util | Cmd+Opt+= / Cmd+Opt+8 (toggle), when Zoom's shortcuts are on |

### Notifications

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Super+, | Dismiss notifications | kiln | — |
| Super+Shift+, | Dismiss all notifications (the same command as Super+,) | kiln | — |
| Super+Alt+, | Invoke the latest notification | kiln | — |
| Super+Shift+Alt+, | Control center (notification history) | kiln | — |
| Super+Ctrl+, | Do not disturb | kiln | — |

### Capture

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Print | Screenshot (Omarchy's grim, slurp and Tensaku) | util | Cmd+Shift+3 / 4 |
| Super+Ctrl+C | Region screenshot (Noctalia) | kiln | Cmd+Shift+4 |
| Alt+Print | Start or stop screen recording | kiln | Cmd+Shift+5 |
| Super+Print | Color picker (`hyprpicker`) | util | — |
| Super+Ctrl+Print | Text from a screenshot (OCR) | util | — |
| Super+Alt+[ / ] | Webcam overlay smaller / larger | util | — |
| Return, Ctrl+Return, Tab, Ctrl+Tab, arrows | While slurp's picker is up: take the highlighted window, the whole screen, or select another window | util | Space in Cmd+Shift+4 |

### Media and hardware keys

All are bound with `locked = true`, so they work on the lock screen; volume and brightness repeat when held.

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Volume up / down / mute | Volume | media | Same keys |
| Alt+Volume up / down | Volume by 1% | media | Opt+Shift+Volume (quarter steps) |
| Shift+Mute | Switch audio output | media | — |
| Mic mute | Mute microphone | media | — |
| Brightness up / down | Brightness by 5% | media | Same keys |
| Alt+Brightness up / down | Brightness by 1% | media | Opt+Shift+Brightness (quarter steps) |
| Shift+Brightness up / down | Brightness 100% / 1% | media | — |
| Keyboard backlight up / down / toggle | Keyboard backlight | media | Same keys |
| Touchpad toggle / on / off | Touchpad | media | — |
| Play, Pause | Play or pause (Noctalia) | kiln | Same key |
| Next, Previous | Next / previous track (Noctalia) | kiln | Same keys |
| Alt+Play / Alt+Shift+Play | Next / previous track (Omarchy's shell, which kiln doesn't run) | media | — |
| Shift+Play, Shift+Pause | Switch media source | media | — |
| Eject | Eject | media | Same key |

### System

| Keys | Action | Source | macOS |
|------|--------|--------|-------|
| Super+Escape, Power key | Noctalia session menu | kiln | — |
| Super+Ctrl+L | Lock (`loginctl lock-session`) | kiln | Cmd+Ctrl+Q |
| Super+Ctrl+I | Keep awake (Noctalia caffeine) | kiln | — |
| Super+Ctrl+N | Night light | util | — |
| Lid closed / opened | `omarchy-system-lid-close` / clamshell monitor setup | util | — |

kiln unbinds Super+Ctrl+S (Omarchy's share menu), Super+Ctrl+R (set a reminder) and Super+Ctrl+1…9 (Omarchy's bar panels), which have no Noctalia counterpart.

Alt+Play and Alt+Shift+Play still call `omarchy-shell media`, which kiln doesn't rebind. Whether that does anything with Noctalia in place of Omarchy's shell wasn't checked.

### Noctalia and Vicinae

Noctalia v5.6.0 registers no global shortcuts. Every global key reaches it through `noctalia msg` from Hyprland. Inside its surfaces, `[keybinds]` sets the navigation keys: Return, keypad Enter or Space to confirm, Escape to cancel, arrows, Tab and Shift+Tab between tabs, Ctrl+Tab between categories, Delete, and Ctrl+C, Ctrl+S and Ctrl+A for copy, save and select-all in the screenshot overlay and editor.

In the launcher, Vicinae v0.31.0's Linux defaults are Ctrl+B for the action panel (Ctrl+K on macOS, as in Raycast), Ctrl+P for the search filter and Ctrl+, for settings. Generic actions are Ctrl+Shift+C copy, Ctrl+O open, Ctrl+E edit, Ctrl+N new, Ctrl+D duplicate, Ctrl+R refresh, Ctrl+S save, Ctrl+X remove and Ctrl+Shift+X remove dangerously. Its `keybinding` setting also offers `vim` and `emacs` navigation. Its global toggle is covered under [Other things the inventory turned up](#other-things-the-inventory-turned-up).
