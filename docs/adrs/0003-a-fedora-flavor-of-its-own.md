---
status: accepted
date: 2026-12-07
---

# Grow kiln into a Fedora flavor of its own, with Omarchy as the starting point

## Context and Problem Statement

kiln began as Omarchy on Fedora Atomic. Omarchy v4.0.4 is installed into the image at build time ([differences-from-omarchy.md](../differences-from-omarchy.md)), and it still provides most of the desktop. In the image built on 2026-12-07:
- 445 `omarchy-*` commands in `/usr/bin`
- 125 MB under `/usr/share/omarchy`: 175 default configuration files, 41 user configuration templates, 259 theme files, 183 shell helpers, 106 migrations and 83 install scripts

Those cover Hyprland's configuration and key bindings, the menus, the themes, the web apps, capture, and first-login provisioning.

kiln has already replaced parts of it: the shell (Noctalia), the launcher (Vicinae), the terminal (Ghostty), updates (`kiln-update` instead of `omarchy-update`), and the boot and login chain.

Each replacement has been judged against Omarchy as the reference. `differences-from-omarchy.md` treats any undocumented departure from Omarchy as a bug, and the current work goes further: Luciole replacing Nautilus, Zen as the browser, a keymap closer to macOS. The owner wants kiln to go its own way, not to stay a port that tracks Omarchy. Omarchy showed what an opinionated, cohesive Linux desktop can be, and kiln is grateful to its maintainers for it. kiln's own direction, though, is set by [vision.md](../vision.md), not by Omarchy's releases.

## Decision Drivers

- **One owner's taste and threat model** ([vision.md](../vision.md)): choices answer to kiln's principles, not to parity with another distribution.
- **Cohesion:** one design language, one set of tools and one way to configure, rather than kiln's pieces layered over Omarchy's.
- **Fedora-native:** packages and policy that fit an atomic Fedora image. Omarchy's tools assume Arch, pacman and a mutable `/usr`.
- **Never break the daily driver:** the XPS 13 is in daily use, so a change can't leave it worse for a week.

## Considered Options

- Grow away from Omarchy one responsibility at a time
- Stay a Fedora port of Omarchy, tracking its releases
- Replace Omarchy all at once

## Decision Outcome

Chosen: **grow away from Omarchy one responsibility at a time**.
- kiln is its own Fedora flavor. Omarchy is the starting point, and it isn't the reference that kiln's behaviour is judged against.
- Omarchy's pieces stay in the image until kiln has a replacement for that responsibility.
- Each replacement is trialled in a dev image that can be rolled back, as the desktop stack was ([desktop-stack.md](../spikes/desktop-stack.md)), and lands only with tests in the VM.
- While a piece is still Omarchy's, it is used as Omarchy ships it, so `differences-from-omarchy.md` keeps listing where kiln departs from the release it started from.
- Where kiln's choice conflicts with an Omarchy piece, kiln considers taking that piece out and owning its replacement before layering an override on top of it. The aim is one source for each behaviour; how a conflict is weighed is below.
- Credit stays: the docs say where kiln came from, and anything kiln keeps from Omarchy keeps its licence notice.

### Weighing a conflict

Taking a piece out is the default, not a rule. These questions decide it:

- **Does the conflict resolve silently at runtime?** If two files compete and a precedence nobody sees decides, take the piece out. Overrides of this kind fail without a trace.
- **Is kiln replacing the whole responsibility?** If so, take out what it replaces, so nothing half-used is left behind.
- **What calls the piece?** Before taking a piece out, find its callers. Give each caller a replacement, and add a VM check that the piece stays out.
- **Is the change small and loud?** A one-line edit to Omarchy's file, guarded so the build fails if the line changes, can stay until the responsibility is replaced.
- **Would the override have to track Omarchy over time?** An override that must follow every Omarchy change to keep working is a reason to own the piece.

Examples from kiln today:

- **Taken out: Omarchy's default-apps list.** kiln's system `mimeapps.list` named Zen, but Omarchy's first login wrote Chromium into each user's own file, which wins. kiln ships its own list and drops that first-login line.
- **Taken out: Nautilus, its previewer, Omarchy's Nautilus extensions and its `omarchy-launch-nautilus` commands.** Luciole replaces the whole responsibility. The only callers were two bindings, which kiln rebinds, and the VM check asserts Nautilus isn't installed.
- **Kept, with a guarded edit: the theme name in Omarchy's first-login theme script and the lock command in `omarchy-system-lock`.** Each is one line, and the build fails if Omarchy changes it.
- **Kept as an override: kiln's rebinds in `/usr/share/kiln/desktop/hyprland.lua`.** Hyprland's own unbind-and-bind decides, visibly and in one file. The keymap audit (kiln#138) decides whether kiln owns the bindings outright.

### Consequences

- **Good:** kiln's decisions are judged against its own vision. Parity with Omarchy is no longer the bar.
- **Good:** each step is small and reversible, so the XPS stays usable throughout.
- **Good:** kiln can make Fedora-native choices (RPMs, systemd units, sysusers, `/usr` defaults) instead of translating Arch's.
- **Bad:** kiln takes on maintenance that Omarchy's maintainers carry today: configuration, menus, themes and their tools. Each replacement is code kiln owns from then on.
- **Bad:** until a responsibility is replaced, two ways of doing things coexist (kiln's overrides on top of Omarchy's defaults), which is the opposite of cohesion for a while.
- **Neutral:** Omarchy's later releases are no longer something kiln aims to follow. Whether kiln still takes Omarchy updates for the pieces it hasn't replaced is decided release by release.

## Rejected Options

### Stay a Fedora port of Omarchy, tracking its releases

This would keep kiln's maintenance low and inherit Omarchy's improvements. But every kiln-specific choice would then be a divergence to defend and to carry across each Omarchy release, and the owner's direction (the browser, the file manager, the keymap, the shell) already departs from Omarchy's.

### Replace Omarchy all at once

This would give the cleanest result. But it means weeks without a working daily driver, and losing what Omarchy gets right before kiln has its own answer for each piece.

## More Information

- [differences-from-omarchy.md](../differences-from-omarchy.md): where kiln departs from Omarchy v4.0.4 today.
- [omarchy-install-inventory.md](../omarchy-install-inventory.md) and [omarchy-packages.md](../omarchy-packages.md): what Omarchy installs, which is the starting list for planning the replacements.
- Omarchy: <https://omarchy.org>, source at <https://github.com/basecamp/omarchy>.
