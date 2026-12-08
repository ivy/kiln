# Leaving Omarchy: what it still does in kiln, what replaces it, and in what order

A plan for kiln#143, under [ADR 0003](../adrs/0003-a-fedora-flavor-of-its-own.md): kiln grows into a Fedora flavor of its own, replacing Omarchy one responsibility at a time. Each replacement is trialled in a dev image that can be rolled back and lands only with VM tests. Where kiln's choice conflicts with an Omarchy piece, kiln takes the piece out and owns its replacement instead of layering an override, so each behaviour has one source.

Omarchy showed what an opinionated, cohesive Linux desktop can be, and most of what follows exists because it got those things right first. Anything kiln keeps from Omarchy keeps its licence notice (MIT, copyright David Heinemeier Hansson, `LICENSE` at v4.0.4).

This is a proposal for Ivy to review. Nothing here is filed yet; the steps at the end become skift nodes once the order and the freeze decision are agreed.

## Where things stand

kiln installs Omarchy v4.0.4 (`c668141e`) at image build: `files/scripts/omarchy.sh` translates the `omarchy` and `omarchy-settings` packages, `files/scripts/omarchy-system.sh` runs the root-side installer steps, and the `Containerfile` then edits Omarchy's installed files in place (12 guarded edits, listed in the reference section).

Already kiln's own: the shell (Noctalia), the launcher (Vicinae), the terminal (Ghostty), updates (`kiln-update`), boot, disk unlock and login. On this branch: the file manager (Luciole), the browser (Zen; Chromium stays for Omarchy's web apps) and default apps (kiln's `/usr/share/applications/mimeapps.list`). The keymap is audited separately in kiln#138; this plan depends on that audit and does not repeat it.

What remains, counted from the sources:

- Omarchy v4.0.4's `bin/` holds 444 entries: the `omarchy` dispatcher and 443 `omarchy-*` commands. The release image built on 2026-12-07 has 445 `omarchy-*` commands in `/usr/bin`: those 443 plus `omarchy-nvim-setup` and `omarchy-nvim-refresh` from kiln's `omarchy-nvim` package. This branch drops the two Nautilus launchers, leaving 443.
- `/usr/share/omarchy` is 125 MB in that image (`du -sh`), holding Omarchy's defaults, its 22 themes plus kiln's two, its Quickshell shell, 106 migrations and its install scripts.
- 101 of the 444 commands mention `pacman`, `yay`, `checkupdates`, `snapper`, `limine` or `omarchy-pkg-*` directly (some only in one branch, such as `omarchy-migrate`'s wait on pacman's lock).

## Omarchy's responsibilities, grouped

The command counts sort all 443 `omarchy-*` commands by name prefix into the groups below. The sort is this plan's own (`git ls-tree -r --name-only v4.0.4 bin/`, then pattern rules), so a few commands could reasonably sit in a neighbouring group. The full lists are in the reference section.

| Group | Commands | Effort | Risk to the daily driver |
|---|---|---|---|
| Session and environment | (files, not commands) | M | High |
| Hyprland configuration and bindings | 33 | L | High |
| Theming | 49 | L | Medium |
| Omarchy's shell, menus and notifications | 51 | M | Low |
| Launchers and default apps | 40 | S | Low |
| Web apps | 13 | M | Low |
| Capture | 14 | S | Low |
| First-login provisioning | 19 | M | Low |
| Migrations | 3 | M | Low |
| Updates and package management | 49 | S | Low |
| Optional installers | 66 | S | Low |
| Hardware and system helpers | 89 | L | High |
| System configuration under `/etc` | (files) | M | Medium |
| Developer helpers | 17 | S | Low |
| Omarchy's own apps (16 packages kiln builds) | (packages) | S each | Low |

Effort: **S** fits one node; **M** takes two to four; **L** needs its own spike first. Risk is to the XPS in daily use: High means a mistake can leave it unable to log in, lock, suspend or show a usable desktop until rollback.

### Session and environment

- **kiln uses today:** the session entry `/usr/share/wayland-sessions/omarchy.desktop` (uwsm starts Hyprland); `/usr/share/uwsm/env.d/10-omarchy`, which sources `default/bash/env-bootstrap` to set `OMARCHY_PATH` and `PATH` for every `omarchy-*` command; `/etc/profile.d/omarchy.sh`; `/usr/lib/environment.d/10-omarchy-fcitx.conf`; Omarchy's `default/bashrc` as `/etc/skel/.bashrc`; SDDM's `10-wayland.conf` and `/usr/share/sddm/hyprland.lua` for the greeter's compositor.
- **Depends on it:** both kickstarts write `Session=omarchy.desktop` for autologin (`install/kiln.ks`, `install/parallels.ks`), and `install/test-in-vm` checks for it. Every Omarchy command still in use needs `OMARCHY_PATH`.
- **Replacement:** a `kiln.desktop` session and kiln's own uwsm environment, and Fedora's bash defaults with a small kiln bashrc. Lands with or after the Hyprland configuration, since the session names the configuration it loads.
- **Stays Omarchy's for now:** all of it, until the Hyprland step.

### Hyprland configuration and bindings

- **kiln uses today:** Omarchy's 46 files under `default/hypr`, loaded by each user's `~/.config/hypr/hyprland.lua` (copied from `/etc/skel` at account creation), which runs `default/hypr/bootstrap.lua` and requires `default.hypr.omarchy`. kiln appends a `dofile` of `/usr/share/kiln/desktop/hyprland.lua` to Omarchy's `omarchy.lua` and rebinds over Omarchy's bindings there. Omarchy's Hyprland files mention 62 distinct `omarchy-*` names (a few are shell panel names or name prefixes rather than commands), `omarchy-shell` (20 times) and `omarchy-menu` (15) the most; kiln's file rebinds the ones that reached Omarchy's shell.
- **Depends on it:** kiln#138 (the keymap); `bin/kiln-desktop-check`'s binding scenarios; theming (Hyprland loads the current theme's `hyprland.lua` through `require_optional`); every existing account's `~/.config/hypr`, which names Omarchy's module.
- **Replacement:** kiln's own Hyprland defaults under `/usr/share/kiln/desktop`, starting from what kiln keeps of Omarchy's look, window rules and tiling bindings (with its licence notice), and a new user template that loads kiln's defaults. Existing accounts move by a kiln migration (below), so this step needs that first.
- **Stays Omarchy's for now:** the monitor, clamshell and window helpers (`omarchy-hyprland-*`) the bindings call, until kiln#138 says which bindings survive.

### Theming

- **kiln uses today:** `omarchy-theme-set` and its 48 siblings; theme state in `~/.local/state/omarchy/current/`; Omarchy's 19 templates in `default/themed/*.tpl`, which turn a theme's `colors.toml` into Ghostty, GTK, btop, Neovim, Chromium and other configurations. kiln's own Kiln and Kiln Light themes are written in Omarchy's format and installed into `/usr/share/omarchy/themes` by `kiln-branding` (`colors.toml`, `icons.theme`, `neovim.lua`, `vscode.json`).
- **Depends on it:** Noctalia's theme hook `/usr/libexec/kiln/noctalia-theme-mode` (calls `omarchy-theme-set`, reads `theme.name`); `kiln-theme-refresh.service` and `/usr/libexec/kiln/refresh-omarchy-theme` (call `omarchy-theme-refresh` once per image); the Containerfile's edit of `install/user/theme.sh` that makes a new account start on Kiln; `kiln-branding`'s gschema override; `omarchy-nvim`'s `omarchy-theme-hotreload` plugin; `bin/kiln-desktop-check`'s theme scenario, which reads Omarchy's theme state; the dock's icons (Kiln's icon theme, selected by the Omarchy themes).
- **Replacement:** Noctalia as the single source of colour, with light and dark as its own mode rather than a hook that switches Omarchy themes. Noctalia 5.6.0 in the image ships templates for Ghostty, GTK, Qt, Hyprland, btop, Helix, kitty, foot, Alacritty and Luciole (`/usr/share/noctalia/assets/templates`). kiln writes its own templates for what Noctalia lacks and kiln keeps (Neovim and Chromium are the likely ones; VS Code, Obsidian, keyboard RGB and the agent CLIs are Omarchy extras to decide on). The icon theme becomes a gschema default instead of a per-theme setting.
- **Effort and risk:** L, because the format of kiln's palette changes and every themed app needs checking; medium risk, since a wrong colour is ugly but recoverable.
- **Stays Omarchy's for now:** Omarchy's 22 themes. Whether kiln keeps a theme catalogue at all is a design-language question for Ivy; this plan assumes one look in two modes.

### Omarchy's shell, menus and notifications

- **kiln uses today:** Omarchy's Quickshell shell is installed (`/usr/share/omarchy/shell`, the `quickshell` package) but nothing starts it: the Containerfile points `omarchy-launch-shell`'s callers at `/usr/libexec/kiln/launch-shell`, which runs Noctalia, and no package requires `quickshell` (`rpm -q --whatrequires`). `omarchy-menu-select` is a symlink to kiln's Vicinae dmenu script, which keeps Omarchy's keybinding cheat sheets (Super+K and neighbours) working. `omarchy-notification-send` is patched to hand `--exec` notifications to `/usr/libexec/kiln/notify-exec`. Omarchy's main menu (`omarchy-menu`) and its other shell menus call a shell that isn't running and do nothing.
- **Depends on it:** `bin/kiln-desktop-check` (the cheat sheet, clicking a notification); `install/policy-checks` ("Omarchy installed" tests for `shell/shell.qml` and `omarchy-menu`); `kiln-stale-caches`' `quickshell/qmlcache` entry; `files/scripts/omarchy-patches/lock-owner-name.patch`, which patches the lock view of this unused shell.
- **Replacement:** Vicinae for the menus kiln wants (cheat sheet, session, setup) as Vicinae commands or extensions, `notify-send` directly for notifications, and Noctalia for OSD. Then Omarchy's shell, `quickshell`, `omarchy-menu*` and `omarchy-shell` leave the image.
- **Stays Omarchy's for now:** `omarchy-notification-send`, which many Omarchy commands call, until the groups that call it are gone.

### Launchers and default apps

- **kiln uses today:** `omarchy-launch-*`, `omarchy-default-*` and `omarchy-restart-*` for apps, through Omarchy's bindings; `/usr/share/xdg-terminal-exec/hyprland-xdg-terminals.list`. kiln's own files call `omarchy-cmd-terminal-cwd` (Luciole in the current directory, `hyprland.lua`) and `omarchy-launch-floating-terminal-with-presentation` (`/usr/libexec/kiln/recovery-key-reminder`).
- **Replacement:** `uwsm-app`, `xdg-terminal-exec` and `xdg-open` directly in kiln's bindings, with one small kiln helper for "terminal in the current directory" and "floating terminal". kiln's `mimeapps.list` already decides the browser and file manager.
- **Stays Omarchy's for now:** launchers for apps kiln#138 keeps bound but hasn't rebound.

### Web apps

- **kiln uses today:** Omarchy's 13 `.desktop` entries (HEY, Basecamp, WhatsApp, Google apps, YouTube, Zoom and others) copied into `/etc/skel/.local/share/applications` with icons in `hicolor`; `omarchy-launch-webapp` and `omarchy-webapp-install`, which run Chromium in app mode; kiln's `/usr/bin/chromium` launcher (Arch's flags file), `/usr/lib/chromium/initial_preferences` and the managed-policy directory.
- **Depends on it:** kiln's `mimeapps.list` sends `mailto:` to `HEY.desktop`; `bin/kiln-desktop-check` checks that a web app opens in Chromium.
- **Replacement:** a kiln-owned web-app tool on Chromium, or browser-native web apps if Zen or GNOME Web fits (unverified; needs a short spike). Low urgency: it works today and touches nothing else.
- **Stays Omarchy's for now:** all of it.

### Capture

- **kiln uses today:** Alt+Print runs `omarchy-capture-screenrecording` (kept in kiln's `hyprland.lua`); Print, OCR (`omarchy-capture-text`) and the webcam overlay are Omarchy's bindings (`default/hypr/bindings/utilities.lua`); Super+Ctrl+C is already Noctalia's region screenshot. The tools are `grim`, `slurp`, `tensaku` and `gpu-screen-recorder`. kiln also installs Kooha and Gradia from Flathub.
- **Replacement:** Noctalia's screenshot, Gradia for annotation, and either Kooha or a small kiln script over `gpu-screen-recorder` for recording. Which capture keys exist is kiln#138's call.

### First-login provisioning

- **kiln uses today:** `kiln-omarchy-provision.service` runs `omarchy-provision-user --first-install` once per account, which runs `install/user/*.sh` (theme, Chromium extensions, git identity, XCompose, mise and its network installs of agent CLIs, the default keyring, hardware tweaks) and marks all 106 migrations applied. At the first Hyprland start, `omarchy-provision-first-run` enables Omarchy's user units, sets gsettings and sends the welcome and Wi-Fi notifications. The Containerfile removes its default-browser line and makes it pick Kiln instead of Tokyo Night.
- **Depends on it:** `install/policy-checks` ("Omarchy user setup" reads `~/.local/state/omarchy/done/finalize-user`); every new account, including the VM tests'.
- **Replacement:** declarative first where kiln already has the pattern: `/etc/skel`, `/usr/share/user-tmpfiles.d` (kiln's Vicinae setup), `systemctl --global enable` for user units, gschema overrides (`kiln-branding`). One small kiln unit for what can't be declared. Only new accounts are affected, so the XPS's existing account is untouched and the VM tests cover it fully.

### Migrations

- **kiln uses today:** `omarchy-migrate` and `omarchy-migrate-notify.service`; every v4.0.4 migration is pre-marked for new users (`/etc/skel/.local/state/omarchy/migrations`), so none runs. kiln has two once-per-image user jobs of its own, keyed on the booted composefs digest: `refresh-omarchy-theme` and `clear-stale-caches`.
- **Replacement:** a kiln per-user migration runner that grows out of those two jobs: ordered, idempotent scripts under `/usr/lib/kiln/migrations`, a marker per script in `~/.local/state/kiln`. This is the prerequisite for any step that changes an existing home (Hyprland configuration, theme state).

### Updates and package management, and the optional installers

- **kiln uses today:** `omarchy-update`, `omarchy-update-available` and `omarchy-update-requires-free-space` are symlinks to `kiln-update`. The other 46 update and package commands and the 66 install/remove commands for apps, games, services, editors and agents assume pacman, the AUR or Omarchy's channels and do not work on kiln (differences-from-omarchy.md).
- **Replacement:** none needed: they leave the image. kiln's software arrives with the image or from Flathub (`kiln-flatpaks.service`). The three update names stay as aliases of `kiln-update` for as long as anything calls them.

### Hardware and system helpers

- **kiln uses today:** volume, brightness and keyboard-light keys call `omarchy-audio-*` and `omarchy-brightness-*`; closing the lid runs `omarchy-system-lid-close` and the patched `omarchy-system-lock` (`loginctl lock-session`, answered by Noctalia's lock screen); Omarchy's user units `omarchy-sleep-lock`, `omarchy-recover-internal-monitor`, `bt-agent`, `omarchy-fcitx5` and `omarchy-crash-watch`, which first run enables (`omarchy-tailscale-receive` is installed too); the `omarchy-hw-*` detection helpers; power profiles, hibernation, fingerprint and FIDO2 setup.
- **Replacement:** logind and Noctalia for lid, lock and idle; Noctalia's own volume and brightness actions if they cover the keys (unverified); Fedora's `power-profiles-daemon` and `fprintd` tools; hardware specifics as kiln's `kargs.d`, udev and modprobe files, as already done for the XPS.
- **Effort and risk:** L and high: suspend, lock and the lid are where a mistake hurts most. Last in the order, one helper at a time.

### System configuration under `/etc`

- **kiln uses today:** Omarchy's `etc/` tree (40 files at v4.0.4, minus Limine and mkinitcpio): sudoers drop-ins (`omarchy-dns`, `omarchy-passwd-tries`, `omarchy-theme-browser`, `omarchy-tzupdate`), sysctl, logind, resolved, oomd, zram, systemd limits, `faillock.conf`, cups-browsed, Docker's `daemon.json`, NetworkManager's Wi-Fi power saving, mise, fastfetch and kitty. `omarchy-system.sh` adds the SSH keepalive, the `pam_env` PATH, the Yaru icon links, the Chromium policy directory, the SDDM PAM edit and `hid_apple`. `kiln-omarchy-firewall.service` applies Omarchy's ufw policy.
- **Replacement:** each file reviewed and either dropped or moved into kiln's `files/system`, under `/usr/lib` where Fedora reads a vendor default, with Omarchy's notice where the content is Omarchy's. The firewall (ufw or Fedora's firewalld) is its own decision.
- **Effort and risk:** M, mechanical, but sudo, PAM and the firewall need care. Whether ostree's `/etc` merge removes a file the new image no longer ships, on a device where it is unmodified, is to be confirmed in the VM rather than assumed.

### Developer helpers and Omarchy's own apps

- `omarchy-dev-*`, `omarchy-debug*`, `omarchy-hook*` and `omarchy-cmd-*` (17) serve Omarchy's development and its hook system. `omarchy-cmd-present` is used inside Omarchy's uwsm environment; the rest go when their callers go.
- kiln builds 16 packages from Omarchy's PKGBUILDs at omarchy-pkgs `5fe23673`: `aether`, `cliamp`, `herdr`, `hyprland-preview-share-picker`, `omacalc`, `omacut`, `omawrite`, `omarchy-nvim`, `tensaku`, `tobi-try`, `ttf-ia-writer`, `ttf-jetbrains-mono-nerd-basic`, `ttfx`, `tzupdate`, `ufw-docker`, `usage`. These are already kiln's RPMs; each is a keep-or-drop question, not a replacement. `tzupdate` (`kiln-timezone`), `ufw-docker` (the firewall) and `tensaku` (capture) have kiln callers; the rest are apps Ivy may or may not use.

### Tests

`bin/kiln-omarchy-tests` runs Omarchy's own `test/cli` and `test/shell` at v4.0.4 on a kiln VM, and `bin/kiln-acceptance` checks that no more files fail than before. As each group leaves, its Omarchy tests stop applying, and `bin/kiln-desktop-check` takes over. Each step below removes the Omarchy tests for what it replaced.

## Order and dependencies

```mermaid
graph TD
  freeze["1. Freeze at v4.0.4"] --> seams["2. Gather kiln's edits into patches"]
  seams --> prune["3. Remove pacman-only commands"]
  seams --> qs["4. Remove Omarchy's unused shell"]
  seams --> migrate["5. kiln's per-user migrations"]
  seams --> provision["6. kiln's first-login provisioning"]
  seams --> etc["7. Omarchy's /etc configuration"]
  k138["kiln 138: keymap audit"] --> launch["8. Launchers and capture"]
  migrate --> theme["9-10. Theming on Noctalia"]
  provision --> theme
  theme --> hypr["11. Hyprland defaults and session"]
  migrate --> hypr
  k138 --> hypr
  launch --> hypr
  hypr --> hw["12. Hardware and system helpers"]
  launch --> web["13. Web apps"]
  hw --> retire["14. Retire omarchy.sh"]
  web --> retire
  etc --> retire
```

The numbers in the graph are the proposed steps at the end. In phases:

- **Freeze, and make kiln's edits visible.** The freeze decision (below) and gathering the Containerfile's 12 in-place edits into `omarchy-patches/` come first: every later step then removes a named patch rather than hunting for a `sed`.
- **Remove what cannot work.** The pacman-only commands and Omarchy's unused shell leave the image. Low risk, and it shrinks what the later steps have to read.
- **Foundations that touch no existing home.** kiln's migration runner, kiln's first-login provisioning and the `/etc` review can run in parallel. Provisioning goes before theming because it decides which theme a new account starts on.
- **Launchers and capture**, once kiln#138 has said which bindings stay.
- **Theming**, which needs migrations (to move existing theme state) and underlies the Noctalia hook, `refresh-omarchy-theme`, `kiln-branding`'s theme format, `omarchy-nvim`'s hot reload and Hyprland's per-theme include.
- **Hyprland defaults and the session**, which need theming, migrations and the keymap. This is the step where an existing account's `~/.config/hypr` changes, so it is trialled longest on a dev image.
- **Hardware and system helpers**, one at a time, last.
- **Web apps** any time after launchers; nothing else waits on them.
- **Retire `omarchy.sh`.** What remains of Omarchy is installed as a named, licensed set of files (or an `omarchy` RPM, as differences-from-omarchy.md suggests), and `kiln-omarchy-tests` retires.

## Decision: freeze at v4.0.4 or keep taking Omarchy releases

**Proposed: freeze at v4.0.4, and take specific fixes as patches.**

Evidence from the local checkout of Omarchy's repository (tags through v4.6.0, 2026-12-04):

| Release | Date | Commits since v4.0.4 | New migrations | `bin/` entries |
|---|---|---|---|---|
| v4.0.4 | 2026-09-14 | 0 | 0 | 444 |
| v4.0.6 | 2026-10-18 | 49 | 14 | 449 |
| v4.5.0 | 2026-11-04 | 1,402 | 112 | 560 |
| v4.6.0 | 2026-12-04 | 2,738 | 317 | 687 |

Of the 317 migrations added by v4.6.0, 91 call pacman, yay or `omarchy-pkg-*` (by `grep`), and kiln would have to mark or neutralise each. v4.6.0 adds 262 commands and changes 308.

Following releases would mean, each time: re-checking the 12 Containerfile edits and the lock patch, re-translating the 16 package specs (renovate.json5 already says they move with the Omarchy pin), triaging new commands and migrations, and re-running Omarchy's suites. That is the "port that tracks Omarchy" ADR 0003 rejected, and the work lands on exactly the pieces kiln is about to replace.

Freezing costs fixes kiln would otherwise inherit for the pieces it still runs, some of them root-side (sudoers drop-ins, PAM lock files, the firewall policy). v4.0.5 and v4.0.6 are small (49 commits) and include fixes to lock-state handling and to browser launching from `mimeapps.list`, which are relevant to kiln. The mitigation is the mechanism kiln already has: a specific upstream fix becomes a patch in `files/scripts/omarchy-patches/`, citing the upstream commit.

Alternatives considered:

- **Take v4.0.6 once, then freeze.** Small and mostly fixes, but it still means re-verifying every edit and its 14 migrations, for fixes that can be cherry-picked individually.
- **Keep following, with Renovate proposing each release.** Rejected for the reasons above.

Effect on Renovate (kiln#61): `renovate.json5`'s "Omarchy" group (`matchPackageNames: ["basecamp/omarchy"]`) would get `"enabled": false`, with a comment naming this decision, and the header comment would move Omarchy from "Tracked" to "Not tracked, on purpose". The shared preset turns the dependency dashboard off (`:disableDependencyDashboard` in `ivy/renovate-config`), so "watch but don't propose" would need the dashboard turned back on for kiln; this plan doesn't propose that. Watching Omarchy's release notes for security fixes in pieces kiln still ships stays a person's job.

## Proposed steps

Each is sized to one claimable node, except where it says it's a spike. Every step that changes the image is trialled on a dev image and lands with VM tests, per ADR 0003.

1. **Freeze Omarchy at v4.0.4**
   - `renovate.json5` disables updates to `basecamp/omarchy`, with a comment citing this plan; the header's Tracked and Not tracked lists say so.
   - ADR 0003's consequence on Omarchy releases, and differences-from-omarchy.md, state the freeze and how a cherry-picked fix is recorded.
2. **Gather kiln's edits to Omarchy into `omarchy-patches/`**
   - The Containerfile no longer edits `/usr/share/omarchy`, `/usr/bin/omarchy-*` or `/etc/skel` with `sed` or `ln`; each edit is a patch or a skip in `omarchy.sh`, one per behaviour, with a comment naming the step that will remove it.
   - A listing with checksums of `/usr/share/omarchy`, `/usr/bin/omarchy-*`, `/etc/skel` and `/etc` is identical before and after.
3. **Remove Omarchy's pacman-only commands**
   - `omarchy.sh` skips the update, package and install/remove commands that need pacman, yay, Snapper, Limine or Omarchy's package channels, each checked by reading it; the three `kiln-update` aliases stay.
   - Nothing left in the image, kiln's tree or Omarchy's remaining files calls a removed command (grep over the built image).
   - `kiln-omarchy-tests`' expected failures are updated to match.
4. **Remove Omarchy's unused Quickshell shell**
   - First confirm which lock screen the XPS shows; `lock-owner-name.patch` targets Omarchy's shell, which kiln doesn't start.
   - The image has no `quickshell` package, `/usr/share/omarchy/shell` or `omarchy-shell`/`omarchy-menu` commands; `kiln-desktop-check` passes, and no process named `quickshell` runs during it.
   - `install/policy-checks` and `clear-stale-caches` no longer refer to it.
5. **kiln's per-user migrations**
   - A user unit runs ordered scripts from `/usr/lib/kiln/migrations` once each, recording a marker per script in `~/.local/state/kiln`; new accounts start with all of them marked.
   - `refresh-omarchy-theme` and `clear-stale-caches` keep working as they do, either unchanged or as migrations.
   - A VM test adds a migration in a dev image and shows it runs once for an existing account and not for a new one.
6. **kiln's first-login provisioning**
   - A new account gets what it gets today (theme, gsettings, user units, keyring, XCompose, git identity, applications) from kiln's files, without `omarchy-provision-user` or `omarchy-provision-first-run`.
   - Omarchy's network installs at first login (agent CLIs through mise) are either kept as kiln's choice or dropped, by Ivy's decision recorded in differences-from-omarchy.md.
   - `install/policy-checks` checks kiln's marker, not Omarchy's.
7. **Review Omarchy's `/etc` configuration**
   - Every file in the reference list below is dropped or owned by kiln under `files/system`, with Omarchy's notice where the content is Omarchy's.
   - A VM test upgrades from the previous image and shows each moved file's behaviour unchanged, and records what ostree's `/etc` merge did with the files kiln stopped shipping.
8. **Launchers and capture as kiln's own**
   - kiln's bindings (after kiln#138) call no `omarchy-launch-*`, `omarchy-cmd-terminal-cwd` or `omarchy-capture-*`; `recovery-key-reminder` calls a kiln helper.
   - Screenshot, region, OCR (if kept) and recording each have a `kiln-desktop-check` scenario.
9. **Spike: theming on Noctalia**
   - A written design: kiln's palette as Noctalia's source, which of Omarchy's 19 templates kiln keeps and who renders each, how existing theme state moves (a migration), and what happens to `noctalia-theme-mode`, `refresh-omarchy-theme` and the Omarchy themes in `kiln-branding`.
   - A dev image on the XPS switches light and dark with every kept app following, and rolls back cleanly.
10. **Theming on Noctalia** (filed from the spike, likely two or three nodes)
    - No kiln file calls `omarchy-theme-*` or reads `~/.local/state/omarchy`.
    - `kiln-desktop-check`'s theme scenario checks the kept apps' colours in both modes.
11. **Spike: kiln's Hyprland defaults and session**
    - A written design for kiln's defaults, the user template, the `kiln.desktop` session and the migration of existing `~/.config/hypr`, built on kiln#138's keymap.
    - A dev image on the XPS runs a full working day on it before the implementation nodes are filed.
12. **Hardware and system helpers, one node per helper family** (filed after step 11: lid and lock, volume and brightness keys, power profiles, monitors, fingerprint)
    - Each replaced helper's keys and events have a VM test, and the XPS is checked on a dev image, including suspend and resume.
13. **Spike: web apps**
    - Compare a kiln web-app tool on Chromium with browser-native web apps (Zen, GNOME Web), covering the `mailto:` handler and 1Password.
14. **Retire `omarchy.sh`**
    - What kiln still ships from Omarchy is a named list of files (or an `omarchy` RPM) carrying Omarchy's licence, and `bin/kiln-omarchy-tests` is removed or reduced to those files.
    - differences-from-omarchy.md becomes a short history and credit page.

## Open questions and what this plan didn't verify

- Which lock screen the XPS shows. Omarchy's lid command is patched to ask logind, which Noctalia answers, but `lock-owner-name.patch` (2026-12-06, "checked on the XPS by locking with a patched copy of the shell") changes Omarchy's lock view. Step 4 starts by settling this.
- Whether Noctalia's own actions cover the volume, brightness and keyboard-light keys well enough to replace `omarchy-audio-*` and `omarchy-brightness-*`.
- Whether Zen or GNOME Web can host web apps as Omarchy's Chromium app mode does.
- What ostree's `/etc` merge does on an upgraded device when kiln stops shipping a file Omarchy put in `/etc`.
- Runtime use was established from static references (kiln's tree, Omarchy's Hyprland files and units, and the built image's file list), not by tracing which commands the XPS actually runs over a day. A day of `execsnoop`-style logging on a dev image would sharpen the order but isn't required to start.
- Whether a theme catalogue stays (Omarchy's 22 themes) or kiln has one look in two modes is Ivy's call.

<details><summary>Reference: every Omarchy reference in kiln's tree</summary>

From `grep -rIn -i omarchy` over `files/`, `bin/`, `install/`, `packages/`, `image/`, `Containerfile` and `renovate.json5` on this branch. Comments that only credit Omarchy for a choice (for example the kargs.d files, `qtlogging.ini`, `image/packages.txt`) are not listed.

**Commands kiln's own files run**

| Command | Called from |
|---|---|
| `omarchy-theme-set` | `files/system/usr/libexec/kiln/noctalia-theme-mode`; `install/user/theme.sh` (edited by the Containerfile) |
| `omarchy-theme-refresh` | `files/system/usr/libexec/kiln/refresh-omarchy-theme` |
| `omarchy-provision-user` | `files/system/usr/lib/systemd/user/kiln-omarchy-provision.service` |
| `omarchy-cmd-terminal-cwd` | `files/system/usr/share/kiln/desktop/hyprland.lua` |
| `omarchy-capture-screenrecording` | `files/system/usr/share/kiln/desktop/hyprland.lua` |
| `omarchy-launch-floating-terminal-with-presentation` | `files/system/usr/libexec/kiln/recovery-key-reminder` |
| `omarchy-apply-lock` | `files/scripts/omarchy-system.sh` (build time) |
| `omarchy-notification-send` | `bin/kiln-desktop-check` |
| `omarchy-launch-webapp` | `bin/kiln-desktop-check` |
| `omarchy-menu` (exists) | `install/policy-checks` |

`notify-exec` is called by the patched `omarchy-notification-send` and sets the `omarchy-glyph` hint; `recovery-key-reminder` sends as app `omarchy-action`.

**Omarchy commands the Containerfile changes**

- `omarchy-launch-shell`: replaced by `/usr/libexec/kiln/launch-shell` in `default/hypr/autostart.lua` and `omarchy-restart-shell`.
- `omarchy-system-lock`: `omarchy-shell lock lock` becomes `loginctl lock-session`.
- `omarchy-notification-send`: hands `--exec` notifications to `notify-exec`.
- `omarchy-menu-select`: a symlink to `/usr/libexec/kiln/omarchy-menu-select`.
- `omarchy-provision-user`: its default-browser line is removed.
- `omarchy-update`, `omarchy-update-available`, `omarchy-update-requires-free-space`: symlinks to `kiln-update`.
- `omarchy-launch-nautilus`, `omarchy-launch-nautilus-cwd`: not installed (`omarchy.sh`).

**The Containerfile's 12 edits to Omarchy's installed files**

1. `/usr/share/omarchy/etc-overrides/plymouth-plymouthd.conf`: `Theme=kiln`.
2. `/etc/sddm.conf.d/10-theme.conf`: `Current=kiln`.
3. `/usr/share/omarchy/install/user/theme.sh`: Tokyo Night becomes Kiln.
4. JetBrains Mono becomes FiraCode Nerd Font Mono in 10 files (`50-omarchy.conf`, `foot/screensaver.ini`, and Alacritty, foot, Ghostty and kitty configs in both `/etc/skel/.config` and `/usr/share/omarchy/config`).
5. `/usr/bin/omarchy-provision-user`: the default-browser line removed.
6. `default/hypr/autostart.lua` and `/usr/bin/omarchy-restart-shell`: kiln's shell launcher.
7. `/usr/bin/omarchy-system-lock`: logind.
8. `/usr/bin/omarchy-notification-send`: `notify-exec`.
9. `/usr/share/omarchy/install/user/first-run/wifi.sh`: Noctalia's network panel.
10. `/usr/bin/omarchy-menu-select`: Vicinae.
11. `/usr/share/omarchy/default/hypr/omarchy.lua`: loads kiln's `hyprland.lua`.
12. The three update commands: `kiln-update`.

`omarchy.sh` also skips Omarchy's `mimeapps.list`, `nautilus-python`, Limine, libalpm, the Snapper and Limine templates, and applies `omarchy-patches/lock-owner-name.patch`.

**Omarchy files and paths kiln relies on**

- `/usr/share/omarchy/default/hypr/*` and `/etc/skel/.config/hypr/*`: the Hyprland configuration.
- `/usr/share/omarchy/themes/*` (with kiln's `kiln` and `kiln-light` from `kiln-branding`), `/usr/share/omarchy/default/themed/*.tpl`, `~/.local/state/omarchy/current/`: theming.
- `/usr/share/omarchy/install/user/*`, `/etc/skel/.local/state/omarchy/migrations/*`, `~/.local/state/omarchy/done/finalize-user`: provisioning and migrations.
- `/usr/share/wayland-sessions/omarchy.desktop`, `/usr/share/uwsm/env.d/10-omarchy`, `/usr/share/omarchy/default/bash/*`, `/etc/profile.d/omarchy.sh`, `/usr/lib/environment.d/10-omarchy-fcitx.conf`, `/etc/skel/.bashrc`: the session.
- `/etc/sddm.conf.d/10-wayland.conf`, `/usr/share/sddm/hyprland.lua`: the greeter's compositor.
- `/usr/lib/systemd/user/{bt-agent,omarchy-sleep-lock,omarchy-recover-internal-monitor,omarchy-migrate-notify,omarchy-tailscale-receive,omarchy-fcitx5,omarchy-crash-watch}.service`, `omarchy-update-user-notify.service`, `app.slice.d/10-oomd.conf`, `zram-generator.conf.d/90-omarchy.conf`, `system-sleep/unmount-fuse`.
- `/etc/skel/.config/*`: Alacritty, btop, Chromium flags and preferences, fcitx5, foot, Ghostty, git, herdr, Hyprland, the share picker, imv, kitty, lazygit, Obsidian, Omarchy's hooks and shell settings, opencode, starship, tmux, WirePlumber, Xournal++.
- `/etc/skel/.local/share/applications/*.desktop` and their `hicolor` icons: web apps and app overrides.
- `/usr/share/fontconfig/conf.avail/50-omarchy.conf`, `/usr/share/fonts/omarchy/omarchy.ttf`, `/usr/share/xdg-terminal-exec/hyprland-xdg-terminals.list`.
- `/usr/share/omarchy/etc-overrides/*`: `faillock.conf`, `cups-browsed.conf`, `plymouthd.conf`, `dot.bashrc`.
- Omarchy's `etc/` tree as installed: `NetworkManager/conf.d/omarchy-wifi-powersave.conf`, `cups/cups-browsed.conf`, `docker/daemon.json`, `fastfetch/config.jsonc`, `gnupg/dirmngr.conf`, `mise/conf.d/omarchy.toml`, `modprobe.d/omarchy-usb-autosuspend.conf` (x86_64), `plymouth/plymouthd.conf`, `profile.d/omarchy.sh`, `sddm.conf.d/10-theme.conf` and `10-wayland.conf`, `security/faillock.conf`, `sudoers.d/omarchy-{dns,passwd-tries,theme-browser,tzupdate}`, `sysctl.d/90-omarchy-file-watchers.conf` and `99-omarchy-sysctl.conf`, `systemd/logind.conf.d/{10-ignore-power-button,20-inhibit-delay}.conf`, `systemd/oomd.conf.d/10-omarchy.conf`, `systemd/resolved.conf.d/{10-disable-multicast,20-docker-dns}.conf`, `systemd/system.conf.d/{10-faster-shutdown,20-omarchy-nofile}.conf`, `systemd/system/{cups-browsed,docker,plocate-updatedb}.service.d/*`, `systemd/system/user@.service.d/10-faster-shutdown.conf`, `systemd/user.conf.d/20-omarchy-nofile.conf`, `sysusers.d/omarchy-cups-browsed.conf`, `tmpfiles.d/omarchy-nopasswd-sudo.conf` and `omarchy-zswap.conf`, `xdg/kitty/kitty.conf`.
- Written by `omarchy-system.sh`: `/etc/ssh/ssh_config.d/20-omarchy-keepalive.conf`, the `pam_env.conf` PATH line, `/etc/pam.d/system-local-login`, Omarchy's lock PAM files (`omarchy-apply-lock`), the Yaru icon links, `/usr/lib/chromium/initial_preferences`, `/etc/chromium/policies/managed`, `/etc/modprobe.d/hid_apple.conf`, ufw's `ENABLED=yes`.

**Other references**

- `install/kiln.ks`, `install/parallels.ks`: `Session=omarchy.desktop`; Parallels' `kiln-omarchy-firewall.service.d/vm-sshd.conf` adds Omarchy's `omarchy-sshd` ufw rule.
- `install/test-in-vm`: checks `Session=omarchy.desktop`.
- `install/policy-checks`: "Omarchy user setup" and "Omarchy installed".
- `bin/kiln-omarchy-tests`, `bin/kiln-acceptance`: Omarchy's `test/cli` and `test/shell` at `v4.0.4`, with omarchy-pkgs at `5fe23673`.
- `bin/kiln-desktop-check`: the cheat sheet (Super+K), notifications, web apps, and theme state under `~/.local/state/omarchy`.
- `files/system/usr/libexec/kiln/omarchy-firewall` and `kiln-omarchy-firewall.service`: Omarchy's ufw policy and its `ufw-docker` function; `kiln-sunshine-firewall.service` orders after it.
- `packages/kiln-branding`: the Kiln and Kiln Light Omarchy themes in `/usr/share/omarchy/themes`.
- `packages/omarchy-nvim`: `omarchy-nvim-setup`, `omarchy-nvim-refresh` and the `omarchy-theme-hotreload` plugin; with the other 15 Omarchy-derived specs, pinned to omarchy-pkgs `5fe23673`.
- `renovate.json5`: the "Omarchy" group, the commit pin in `files/scripts/omarchy.sh` and the tag pin in `bin/kiln-omarchy-tests`.

</details>

<details><summary>Reference: Omarchy v4.0.4's 443 commands by group</summary>

Sorted by name prefix; `omarchy-` is left off each name.

- **Hardware and system helpers (89):** audio-input-mute audio-input-set-default audio-output-set-default audio-output-sink audio-output-switch audio-output-volume audio-sink-availability audio-source-switch audio-tuning battery-low battery-present battery-status bluetooth-device bluetooth-power brightness-display brightness-display-apple brightness-display-ddc brightness-keyboard brightness-keyboard-mute disk-speedtest dns drive-info drive-password hibernation-available hibernation-remove hibernation-setup hw-asus-expertbook-b9406 hw-asus-rog hw-asus-zenbook-ux5406aa hw-clamshell hw-dell-xps-haptic-touchpad hw-dell-xps-oled hw-display hw-external-monitors hw-fingerprint hw-framework16 hw-hybrid-gpu hw-intel hw-intel-ptl hw-intel-sof hw-laptop hw-laptop-closed hw-match hw-nvidia hw-nvidia-gsp hw-nvidia-without-gsp hw-recover-internal-monitor hw-surface hw-touchpad hw-touchscreen hw-vulkan hw-webcam network-band network-password network-qr network-speedtest network-status power-present powerprofiles-init powerprofiles-list powerprofiles-set restart-audio restart-bluetooth restart-trackpad restart-wifi setup-security-fido2 setup-security-fingerprint setup-security-sshd setup-security-sudoless-docker sudo-docker sudo-keepalive sudo-passwordless system-lid-close system-lock system-logout system-reboot system-shutdown system-sleep-lock system-sleep-monitor system-stats system-wake tailscale-receive tailscale-send toggle-hybrid-gpu toggle-idle toggle-input-device toggle-suspend toggle-touchpad toggle-touchscreen
- **Optional installers (66):** agent agent-crash agent-prompt agent-usage-claude agent-usage-codex agent-usage-fireworks agent-usage-update games-retro-cores games-retro-install install-ai-chatgpt install-ai-hermes install-ai-openclaw install-ai-t3-code install-dev-env install-docker-dbs install-font install-gaming-battlenet install-gaming-geforce-now install-gaming-gpu-lib32 install-gaming-heroic install-gaming-lutris install-gaming-retroarch install-gaming-steam install-gaming-xbox-cloud install-gaming-xbox-controllers install-hermes-cli install-openclaw-cli install-service-1password install-service-dropbox install-service-nordvpn install-service-once install-service-signal install-service-spotify install-service-sunshine install-service-tailscale installed-service-dropbox installed-service-tailscale openclaw-onboard remove-ai-hermes remove-ai-openclaw remove-ai-perplexity remove-ai-t3-code remove-dev-env remove-gaming-battlenet remove-gaming-geforce-now remove-gaming-heroic remove-gaming-lutris remove-gaming-minecraft remove-gaming-retroarch remove-gaming-steam remove-gaming-xbox-cloud remove-gaming-xbox-controllers remove-security-fido2 remove-security-fingerprint remove-security-sshd remove-security-sudoless-docker remove-service-1password remove-service-dropbox remove-service-sunshine remove-service-tailscale voxtype-config voxtype-install voxtype-model voxtype-remove voxtype-status windows-vm
- **Omarchy's shell, menus and notifications (51):** bar done drive-select file-select launch-about launch-screensaver launch-shell menu menu-clipboard menu-emoji menu-emoji-insert menu-file menu-herdr-keybindings menu-images menu-input menu-keybindings menu-plugin menu-select menu-share menu-timezone menu-tmux-keybindings notification-battery notification-dismiss notification-send notification-time notification-wait notification-weather osd plugin-add plugin-catalog plugin-clone plugin-disable plugin-enable plugin-list plugin-remove plugin-update plugin-validate refresh-shell reminder restart-shell screensaver shell shell-config show-done show-logo toggle-bar toggle-notification-silencing toggle-screensaver weather-icon weather-location weather-status
- **Updates and package management (49):** channel-current channel-set install-and-launch install-app pkg-add pkg-aur-accessible pkg-aur-add pkg-aur-install pkg-drop pkg-install pkg-missing pkg-present pkg-remove refresh-limine refresh-pacman remove-launcher-entry setup-direct-boot snapshot system-factory-reset system-factory-reset-finish tui-install tui-remove tui-remove-all update update-analyze-logs update-aur-pkgs update-available update-confirm update-dev update-firmware update-keyring update-lock update-mise update-orphan-pkgs update-pacman-guard update-pkg-prune update-requires-free-space update-restart update-status update-stay-awake update-system-pkgs update-system-pkgs-when-conflicted update-time update-user-notify upgrade-to-quattro version version-branch version-channel version-pkgs
- **Theming (49):** bar-text-color branding-about branding-screensaver font-current font-list font-set plymouth-current plymouth-list plymouth-preview plymouth-reset plymouth-set plymouth-set-by-theme plymouth-switcher refresh-plymouth refresh-sddm theme-bg-cache theme-bg-current theme-bg-install theme-bg-next theme-bg-set theme-bg-switcher theme-color theme-colors-from-alacritty theme-current theme-dir theme-extras theme-install theme-list theme-osc theme-refresh theme-remove theme-set theme-set-browser theme-set-browser-policy theme-set-claude theme-set-foot theme-set-gnome theme-set-hermes theme-set-keyboard theme-set-keyboard-asus-rog theme-set-keyboard-f16 theme-set-obsidian theme-set-pi theme-set-t3code theme-set-templates theme-set-tmux theme-set-vscode theme-switcher theme-update
- **Launchers and default apps (40):** cmd-terminal-cwd default-agent default-browser default-editor default-terminal install-browser install-editor-emacs install-editor-helix install-editor-vscode install-editor-zed install-terminal launch-1password launch-battlenet launch-browser launch-config-editor launch-discord-community launch-docker-tui launch-editor launch-floating-terminal-with-presentation launch-nautilus launch-nautilus-cwd launch-openclaw launch-or-focus launch-or-focus-tui launch-signal launch-spotify launch-terminal launch-terminal-herdr launch-terminal-tmux launch-tui remove-browser restart-app restart-btop restart-gum restart-helix restart-herdr restart-opencode restart-terminal restart-tmux restart-xcompose
- **Hyprland (33):** display-text-size hyprland-focus-app hyprland-monitor-clamshell hyprland-monitor-external-active hyprland-monitor-focused hyprland-monitor-focused-apple hyprland-monitor-internal hyprland-monitor-internal-mirror hyprland-monitor-laptop hyprland-monitor-modeless hyprland-monitor-scaling hyprland-monitor-watch hyprland-reload-guard hyprland-session-locked hyprland-toggle hyprland-toggle-disabled hyprland-toggle-enabled hyprland-window-close-all hyprland-window-gaps-toggle hyprland-window-pop hyprland-window-single-square-aspect-toggle hyprland-window-tiled-fullscreen-toggle hyprland-window-transparency-toggle hyprland-window-width hyprland-workspace-layout-toggle monitor-state refresh-hyprland refresh-hyprsunset restart-hyprctl restart-hyprsunset toggle toggle-enabled toggle-nightlight
- **First-login provisioning (19):** apply-hardware apply-lock apply-system crash-watch install-preinstalls mise-install provision-first-run provision-owner provision-user refresh-applications refresh-config refresh-herdr refresh-tmux reinstall reinstall-configs reinstall-pkgs remove-preinstalls state toggle-crash-capture
- **Developer helpers (17):** cmd-missing cmd-present debug debug-idle dev-benchmark-cli dev-benchmark-theme-switcher dev-font dev-install-ydoo dev-link dev-pkg-test dev-status dev-theme-preview dev-ui-preview dev-unlink git-url-check hook hook-install
- **Capture (14):** capture-qr capture-region capture-screenrecording capture-screenrecording-with-webcam capture-screenshot capture-text capture-webcam-list capture-webcam-resize clipboard-open clipboard-paste-file clipboard-paste-text transcode transcode-ascii upload-log
- **Web apps (13):** chromium-copy-url-host chromium-ytdlp-host install-chromium-copy-url install-chromium-google-account install-chromium-ytdlp launch-or-focus-webapp launch-webapp refresh-chromium webapp-handler-hey webapp-handler-zoom webapp-install webapp-remove webapp-remove-all
- **Migrations (3):** dev-add-migration migrate migrate-notify

The 101 commands that mention pacman, yay, `checkupdates`, Snapper, Limine or `omarchy-pkg-*` directly were found with `grep -E` over each file at v4.0.4; step 3 reads each before removing it.

</details>
