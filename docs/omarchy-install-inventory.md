# What Omarchy's installer does at v4.0.4

An inventory of every step Omarchy v4.0.4 (`c668141e9c42b13c80c9ca4ea108e11708c5e8a5`) takes to set up a system and a user, classified by where it belongs on an immutable Fedora image: `image` (build time), `user` (first login), `arch` (Arch-only; the Fedora Atomic counterpart is named where one exists), `install-env` (only meaningful in the live installer). Paths are in the Omarchy repo at that tag. This is the checklist for making Omarchy kiln's desktop source and for porting its system setup.

## How Omarchy v4 installs itself

Omarchy v4 is package-based: the `omarchy` and `omarchy-settings` Arch packages ship the repo's static files to the places listed in `docs/file-layout.md`, and the ISO (not in the repo) then runs, as root in the chroot, `bin/omarchy-apply-system --install-user U --first-install`, which sets `OMARCHY_PATH=/usr/share/omarchy` and sources `install/config/all.sh`, `bin/omarchy-apply-hardware` (`install/hardware/all.sh`), `install/login/all.sh` and `install/post-install/all.sh`; then, as the user, `bin/omarchy-provision-user --force --first-install` (`install/user/all.sh`). At the first Hyprland login `default/hypr/autostart.lua` runs `omarchy-launch-shell` and `omarchy-provision-first-run` (`install/user/first-run/*`). Deferred provisioning (`omarchy-provision-owner.service` on tty1, gated on `/var/lib/omarchy/provisioning/pending`) creates the user, sets passwords, sudoers, hostname, timezone, SDDM autologin and LUKS rekey, then runs `omarchy-provision-user`.

There is no `install.sh`, `boot.sh`, `install/preflight` or `install/packaging` at this tag; package lists are `install/omarchy-base.packages` and `install/omarchy-other.packages`.

The packages themselves are built from PKGBUILDs in [omacom/omarchy-pkgs](https://github.com/omacom/omarchy-pkgs) (checkout: `~/src/github.com/omacom/omarchy-pkgs`): `pkgbuilds/omarchy-settings/PKGBUILD` is the exact file-placement recipe (57 `install`/`cp` lines at the 4.0.4 release, commit `5fe23673`, `_tag='v4.0.4'`), `pkgbuilds/omarchy/PKGBUILD` the runtime half, and the same repo carries a PKGBUILD for every Omarchy-only tool kiln has to build (aether, cliamp, disktree-bin, gliff, herdr, hype, monologue, omacalc, omacut, omasnap, omawrite, owe, owe-lockfeed, signed, tobi-try, ttfx, quickshell, hyprland-preview-share-picker, omarchy-hyprland-titlebars) with build tooling that already supports `--arch aarch64`. [omarchy-mac/omarchy-pkgs-aarch64](https://github.com/omarchy-mac/omarchy-pkgs-aarch64) is the Asahi community's aarch64 build of the same set, with arm64 patches where needed. `docs/file-layout.md` in the Omarchy repo (dated 2026-09-07) names `omarchy-finalize-user`; at v4.0.4 the command is `bin/omarchy-provision-user`, and `default/package-defaults.tsv` does not exist yet.

## System steps (`install/config`, `install/login`, `install/post-install`)

| Script | What it does | Class |
|---|---|---|
| `config/theme-system.sh` | symlinks Adwaita `go-{previous,next}-symbolic.svg` into `/usr/share/icons/Yaru/scalable/actions/`; `gtk-update-icon-cache /usr/share/icons/Yaru`; writes `/usr/lib/chromium/initial_preferences` | image |
| `config/browser-policy.sh` | creates `/etc/chromium/policies/managed` (root 0755) and purges entries not owned by root | image |
| `config/increase-lockout-limit.sh` | `sed` on `/etc/pam.d/system-auth` (faillock `deny=10 unlock_time=120`) and `/etc/pam.d/sddm-autologin` | image, but Fedora's PAM is authselect-managed: ship a custom authselect profile instead |
| `config/lockscreen-pam.sh` | `omarchy-apply-lock` writes `/etc/pam.d/omarchy-lock-password` (faillock, `pam_systemd_home`, `pam_unix`, `account include system-local-login`); the fingerprint file only when fprintd has enrolled fingers | image for the password file; `system-local-login` does not exist on Fedora, use `system-auth` |
| `config/fix-powerprofilesctl-shebang.sh` | `sed` the `/usr/bin/powerprofilesctl` shebang to `#!/bin/python3` | image, or drop |
| `config/ssh-command-path.sh` | appends `PATH DEFAULT=…:@{HOME}/.local/share/mise/shims:@{HOME}/.local/bin` to `/etc/security/pam_env.conf` | image |
| `config/ssh-keepalive.sh` | writes `/etc/ssh/ssh_config.d/20-omarchy-keepalive.conf` | image |
| `config/docker.sh` | no-op; users are not added to the docker group | none |
| `config/snapper.sh` | snapper config, timers, `limine-snapper-sync` | arch: bootc deployments and `bootc rollback` |
| `config/enable-services.sh` | enables cups, avahi-daemon, linux-modules-cleanup, docker.socket, systemd-resolved, NetworkManager, power-profiles-daemon, sddm, systemd-oomd; masks NetworkManager-wait-online | image (`linux-modules-cleanup` is Arch's kernel-modules-hook: drop; `docker.socket` dropped, as kiln has no Docker) |
| `config/firewall.sh` | `ufw default deny incoming`, allow 53317 tcp/udp (LocalSend), docker DNS rules, `ufw-docker install`, `ENABLED=yes`, enables ufw | image: pre-generate the ufw config, or firewalld zone XML; the Docker rules dropped, as kiln has no Docker |
| `login/sddm.sh` | deletes the `pam_gnome_keyring.so` auth and password lines from `/etc/pam.d/sddm` | image |
| `post-install/pacman.sh` | restores `/etc/pacman.conf` and mirrorlist; installs `etc-overrides/cups-cups-files.conf` to `/etc/cups/cups-files.conf` (0640 root:cups) | arch, except the cups file (image) |
| `post-install/udev.sh`, `post-install/localdb.sh` | `udevadm` reload and trigger; `updatedb` | install-env |

## Hardware steps (`install/hardware`, all root, gated on detection)

Package installs through `omarchy-pkg-add` (pacman) for asusctl, qmk-hid, Dell haptics, Marvell firmware, broadcom-wl, yt6801, intel-ipu7-camera, sof-firmware, Intel media drivers, vulkan-*, lsp-plugins, nvidia, tuxedo, macbook12-spi, linux-t2: all `arch`; on Fedora they become image variants, since detection cannot run at image build. Files written: `/etc/modprobe.d/{hid_apple,nvidia,brcmfmac,iwlwifi-disable-eht,lenovo-yoga-pro7-bass,blacklist-clevo-xsm-wmi}.conf` (image or first boot; `/etc` is writable), `/etc/mkinitcpio.conf.d/*` (arch: dracut.conf.d at build), `/etc/limine-entry-tool.d/*.conf` kernel arguments (arch: `/usr/lib/bootc/kargs.d/*.toml` or `rpm-ostree kargs`), udev rules and a libinput quirk (image, under `/usr/lib`), `/etc/conf.d/wireless-regdom` (arch: `cfg80211 ieee80211_regdom=` in modprobe.d), `omarchy-nvme-suspend-fix.service` (image, with a DMI condition). `hardware/network.sh` disables iwd and every systemd-networkd unit and masks `systemd-networkd-wait-online` (Fedora already runs NetworkManager). `hardware/bluetooth.sh` enables bluetooth (image). `intel/lpmd.sh` and `intel/thermald.sh` enable `intel_lpmd` and `thermald` when detected (image packages, hardware-conditioned units).

## User steps (`install/user`, run as the user)

`bin/omarchy-provision-user` itself: symlinks `$OMARCHY_PATH/default/agents/skills/*` into `~/.agents`, `~/.claude`, `~/.codex`, `~/.pi/agent` and `~/.hermes`; `xdg-user-dirs-update --set TEMPLATES|PUBLICSHARE|DESKTOP $HOME` and `~/.config/gtk-3.0/bookmarks`; `omarchy-refresh-applications` (copies `applications/*.desktop` to `~/.local/share/applications`); `xdg-settings set default-web-browser chromium.desktop`; `xdg-mime default HEY.desktop x-scheme-handler/mailto`; touches a migration marker for every shipped migration (`--first-install`).

| Script | What it does |
|---|---|
| `theme.sh` | `omarchy-theme-set "Tokyo Night"` (state in `~/.local/state/omarchy/current/`), `omarchy-theme-set-pi --activate`, btop theme symlink |
| `chromium.sh` | `omarchy-install-chromium-copy-url`, `omarchy-install-chromium-ytdlp` |
| `git.sh` | `git config --global user.name/email` from `$OMARCHY_USER_NAME`/`$OMARCHY_USER_EMAIL` |
| `xcompose.sh` | `~/.XCompose` including `/usr/share/omarchy/default/xcompose` |
| `mise-work.sh` | `~/Work/.mise.toml`, `mise trust`; node from a bundled tarball (`/opt/packages` or `/var/lib/omarchy/provisioning/packages`) else `mise use -g node@latest` |
| `mise.sh` | `mise settings set upgrade.auto_prune false`; `omarchy-mise-install` for codex, claude, crush, gemini, gh, copilot, opencode, playwright, pi, omp, grok, cursor-agent, ghui, hunk, muse; `omarchy-install-hermes-cli` (network) |
| `default-keyring.sh` | `~/.local/share/keyrings/Default_keyring.keyring` (unlocked) and `default` |
| `hardware/*` | ASUS audio mixer and mic (`alsactl store` as root), Framework F13 audio, Dell XPS13 text scaling, nouveau cursor |

First run (`bin/omarchy-provision-first-run`, marker `~/.local/state/omarchy/done/first-run-user`): installs the voxtype, fingerprint and agent hooks into `~/.config/omarchy/hooks/post-update.d/`; `systemctl --user enable --now bt-agent omarchy-recover-internal-monitor omarchy-sleep-lock omarchy-migrate-notify omarchy-fcitx5 omarchy-crash-watch`; gsettings `gtk-theme Adwaita-dark`, `color-scheme prefer-dark`, `icon-theme Yaru-blue`, `gtk-enable-primary-paste true`; `omarchy-audio-tuning on`; welcome and Wi-Fi toasts.

## Services

| Action | Units | Source |
|---|---|---|
| enable | cups, avahi-daemon, docker.socket, systemd-resolved, NetworkManager, power-profiles-daemon, sddm, systemd-oomd, ufw, bluetooth | `config/enable-services.sh`, `config/firewall.sh`, `hardware/bluetooth.sh` |
| mask | NetworkManager-wait-online, systemd-networkd-wait-online | `config/enable-services.sh`, `hardware/network.sh` |
| disable | iwd, systemd-networkd and its sockets | `hardware/network.sh` |
| arch only | linux-modules-cleanup, snapper-cleanup.timer, limine-snapper-sync | drop |
| hardware-gated | t2fanrd, intel_lpmd, thermald, omarchy-nvme-suspend-fix | condition on DMI |
| user, first run | bt-agent, omarchy-recover-internal-monitor, omarchy-sleep-lock, omarchy-migrate-notify, omarchy-fcitx5, omarchy-crash-watch | `user/first-run/enable-user-units.sh` |

## SDDM and the session

`install/login/` only strips gnome-keyring from `/etc/pam.d/sddm`. The rest is packaged: `etc/sddm.conf.d/10-theme.conf` (`Current=omarchy`, assets from `default/sddm/omarchy/` at `/usr/share/sddm/themes/omarchy/`) and `etc/sddm.conf.d/10-wayland.conf` (`DisplayServer=wayland`, `CompositorCommand=start-hyprland -- --config /usr/share/sddm/hyprland.lua`). Autologin is written by the ISO or `omarchy-provision-owner` (`/etc/sddm.conf.d/autologin.conf`). The session entry `default/wayland-sessions/omarchy.desktop` (`Exec=uwsm start -g -1 -e -D Hyprland hyprland.desktop`) is installed to `/usr/local/share/wayland-sessions/`, which on Atomic is `/var/usrlocal`: ship it under `/usr/share/wayland-sessions`. uwsm's environment is `default/uwsm/env.d/10-omarchy` at `/usr/share/uwsm/env.d/` (sources `default/bash/env-bootstrap`, `default/uwsm/default`, `~/.config/uwsm/default`, `mise activate bash --shims`), `default/environment.d/10-omarchy-fcitx.conf` at `/usr/lib/environment.d/`, and `etc/profile.d/omarchy.sh`. `omarchy-plymouth-set` and `omarchy-refresh-sddm` rewrite theme directories under `/usr/share` at runtime, which a read-only `/usr` refuses.

## Migrations and updates

Each migration under `$OMARCHY_PATH/migrations/*.sh` (106 at this tag) is marked applied by `~/.local/state/omarchy/migrations/<name>.sh`; `omarchy-migrate` runs the unmarked ones. A fresh install marks all of them (`omarchy-provision-user --first-install`), and the package seeds `/etc/skel/.local/state/omarchy/migrations/*`. `omarchy-migrate-notify.service` prompts users who miss markers. `omarchy-update-available` runs `git fetch` only in dev-link mode (`/etc/omarchy.conf` pointing elsewhere than `/usr/share/omarchy`) and otherwise `checkupdates` for the `omarchy` pacman package; `omarchy-update` runs pkg-prune, a snapper snapshot, `pacman -Syu`, `omarchy-migrate`, post-update hooks, yay, `mise up`, orphans, restart. `omarchy-migrate` also waits on `/var/lib/pacman/db.lck`.

## `$OMARCHY_PATH`

`/usr/share/omarchy`, forced by `default/bash/env-bootstrap` unless `/etc/omarchy.conf` exists. Nothing writes under it in production mode: migration state and theme state live in `$HOME`, user themes clone into `~/.config/omarchy/themes`. Writes elsewhere under `/usr`: `theme-system.sh` (Yaru icons, chromium prefs), the powerprofilesctl shebang, plymouth and SDDM theme rewrites, and the tuxedo module deletion.

## Porting checklist

1. Do `theme-system.sh` at image build: Yaru symlinks, icon cache, `/usr/lib/chromium/initial_preferences`; patch or drop the powerprofilesctl shebang there too.
2. Plymouth and SDDM branding: point SDDM at a theme directory under `/etc` or `/var`, or make the runtime rebrand a no-op; Plymouth needs dracut and `rpm-ostree initramfs`, not mkinitcpio.
3. Replace every pacman call: `omarchy-pkg-add` in hardware scripts and migrations, `checkupdates` in `omarchy-update-available`, the pacman, yay, snapper and keyring steps of `omarchy-update`; map to `bootc upgrade --check`, `bootc upgrade`, `bootc rollback`; replace the `db.lck` wait in `omarchy-migrate`.
4. Kernel arguments from `limine-entry-tool.d` become `/usr/lib/bootc/kargs.d/*.toml`; mkinitcpio `.conf.d` files become `/usr/lib/dracut/dracut.conf.d/` at build.
5. Prefer always-shipped, DMI-matched files in `/usr/lib/{modprobe.d,udev/rules.d}` over detection at install.
6. PAM: a custom authselect profile instead of `sed` on `system-auth`; `omarchy-lock-*` files include `system-auth`, not `system-local-login`.
7. Ship `omarchy.desktop` in `/usr/share/wayland-sessions`, plus `/usr/share/uwsm/env.d/10-omarchy` and `/usr/lib/environment.d/10-omarchy-fcitx.conf`.
8. Seed `/etc/skel/.local/state/omarchy/migrations/*` in step with each image's migrations, or every new user is told to run 106 migrations that call pacman.
9. `mise-work.sh` and `mise.sh` need the network at first login unless the node tarball is bundled; tolerate offline.
10. Drop snapper, limine-snapper-sync, linux-modules-cleanup, pacman.conf, libalpm hooks, `/etc/conf.d/*`, the arch-mact2 repo.
11. Firewall: ufw (Omarchy) or firewalld (Fedora); pre-generate either, since `firewall.sh` mutates live rules.
12. Keep `OMARCHY_PATH=/usr/share/omarchy`; dev-link mode still works for hacking on a writable checkout.
13. Provisioning assumes LUKS rekey, limine ESP edits and mkinitcpio `FILES+=`; kiln's kickstart already creates the user, so `omarchy-provision-owner` is replaced by the kickstart plus `omarchy-provision-user --first-install` at first login.
