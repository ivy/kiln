# How kiln differs from Omarchy

kiln started as Omarchy on Fedora Atomic: Omarchy's configuration and tools, with its own desktop shell, launcher and terminal, on an immutable Fedora image built from a Containerfile on `fedora-bootc` instead of Arch Linux. It is growing into a Fedora flavor of its own, replacing Omarchy one responsibility at a time ([ADR 0003](adrs/0003-a-fedora-flavor-of-its-own.md)); Omarchy showed what a cohesive Linux desktop can be, and kiln is grateful to its maintainers. This page lists every place kiln does something other than what Omarchy does, and why. Where kiln still ships Omarchy's piece, behaviour not listed here is meant to be Omarchy's own; if it is not, that is a bug.

The reference is Omarchy **v4.0.4**, commit `c668141e9c42b13c80c9ca4ea108e11708c5e8a5`, as packaged by [omacom/omarchy-pkgs](https://github.com/omacom/omarchy-pkgs) at its 4.0.4 release (`5fe23673`). The two inventories behind this page are [omarchy-install-inventory.md](omarchy-install-inventory.md) (every install step) and [omarchy-packages.md](omarchy-packages.md) (every package).

## How Omarchy gets onto the system

**Omarchy** is two Arch packages, `omarchy` and `omarchy-settings`, installed by its ISO, which then runs `omarchy-apply-system` as root and `omarchy-provision-user` as the new user in the target chroot.

**kiln** places the same files in the same paths at image build time (`files/scripts/omarchy.sh`, a translation of both packages' `package()` functions and the settings package's `post_install`) and runs the root-side setup there too (`files/scripts/omarchy-system.sh`). The user is created by the kickstart, so `omarchy-provision-user --first-install` runs once at that user's first graphical login (`kiln-omarchy-provision.service`) instead of in a chroot. Omarchy's files under `/usr` are therefore not owned by an RPM; packaging them as `omarchy` and `omarchy-settings` RPMs would close that, with the same build mechanism as kiln's other packages.

Within that translation:

- **The session entry** is `/usr/share/wayland-sessions/omarchy.desktop`, not `/usr/local/share/wayland-sessions/`: on Atomic `/usr/local` is `/var/usrlocal` and not part of the image.
- **`/etc/os-release` stays Fedora's.** Omarchy replaces it with `ID=omarchy ID_LIKE=arch`; rpm-ostree, dnf and bootc read `ID=fedora`. Tools that show the distribution name say Fedora.
- **`/etc/nsswitch.conf` stays authselect's**, with `with-mdns4` giving the mDNS resolution Omarchy's copy adds.
- **PAM** is an authselect `local` profile with `with-faillock`, reading Omarchy's own `/etc/security/faillock.conf`, instead of `sed` on `system-auth`. Fedora has no `system-local-login`, which Omarchy's lock-screen services include, so kiln adds one that delegates to `system-auth`; Omarchy's lock-screen PAM files themselves are unchanged.
- **`/etc/cups/cups-files.conf` stays Fedora's, with Omarchy's one change**: `cups-browsed` added to `SystemGroup`. Omarchy's copy hard-codes Arch's cups user and group IDs (`User 209`, `Group 209`), which do not exist on Fedora, where cups runs as `lp`.
- **Pacman hooks, the Snapper template and the Limine template** are not installed.
- **`/home` is a symlink to `/var/home`**, as on every Fedora Atomic system. Paths under it resolve to `/var/home/…`, so a checkout linked with `omarchy dev link` has to be named by its `/var/home` path for `omarchy-plymouth-set`'s canonical-path check, and anything that mounts over `/var` takes `/home` with it.

## The desktop shell

kiln runs Noctalia in place of Omarchy's Quickshell shell, Vicinae as the launcher and clipboard history, and Ghostty as the terminal ([desktop-stack.md](spikes/desktop-stack.md)). Omarchy's Hyprland autostart starts `/usr/libexec/kiln/launch-shell` where it would start `omarchy-launch-shell`, and Omarchy's Hyprland defaults load `/usr/share/kiln/desktop/hyprland.lua`, which rebinds every Omarchy binding that called Omarchy's shell:

- **To Vicinae**: Super+Space (launcher) and Super+Ctrl+V (clipboard).
- **To Noctalia**: Super+Alt+Space and Super+Ctrl+O (control center); Super+Ctrl+A, B, D, Alt+D, W, P and H (its audio, Bluetooth, display, calendar, network, power and system tabs); Super+Escape and the power key (session menu); Super+Ctrl+Space (wallpaper); Super+Ctrl+E (emoji); Super+Ctrl+C (region screenshot); Super+Shift+Space (bar); Super+Ctrl+I (keep awake); notifications and media keys.
- **Light and dark**: Noctalia turns light at sunrise and dark at sunset where the laptop is, and its hook (`/usr/libexec/kiln/noctalia-theme-mode`) sets the Kiln or Kiln Light Omarchy theme to match. Super+Shift+Ctrl+Space, or Vicinae's **Toggle Dark Mode**, picks the other one and stops following the sun; the pick holds across logins until Vicinae's **Follow the Sun** (`noctalia msg theme-mode-set auto`) turns the schedule back on. Omarchy's theme menu is gone; `omarchy-theme-set` still switches themes from a terminal.
- **Through Vicinae**: Omarchy's menu picker, `omarchy-menu-select`, is Vicinae's dmenu mode (`/usr/libexec/kiln/omarchy-menu-select`), so the keybinding cheat sheets (Super+K, Super+Alt+K, Super+Ctrl+K) and the commands that ask for a choice, such as `omarchy-theme-remove`, work as in Omarchy. Omarchy's main menu and its other shell menus don't.
- **The global menu**: the focused app's menus sit in the bar after the workspaces, as on macOS, from the community `amancode22/global-menu` plugin (GPL-3.0-or-later) and its Python daemon. kiln pins it in the image (`/usr/share/kiln/noctalia-plugins`), where Noctalia's own plugin sources would follow a branch.
- **Gone**, with no Noctalia counterpart: Share (Super+Ctrl+S), reminders (Super+Ctrl+R) and the numbered bar-panel keys (Super+Ctrl+1 to 9).

**Location** comes from the public IP address. Noctalia sends it to `api.noctalia.dev` for coordinates, which set the sunrise and sunset and the forecast it shows from Open-Meteo. Whenever a network reaches the internet, `kiln-timezone.service` sets the system timezone to the one `tzupdate` finds for the address. Omarchy's setup asks for the timezone once, with `tzupdate`'s answer as the suggestion, and keeps it.

Omarchy's `omarchy-system-lock`, which closing the lid runs, asks logind to lock (`loginctl lock-session`) instead of calling Omarchy's shell. A notification `omarchy-notification-send --exec` sends, such as first-run's "Update System" or a screenshot's "open in the editor", carries a freedesktop default action that runs the command when Noctalia's toast is clicked (`/usr/libexec/kiln/notify-exec`); Omarchy's shell reads the command from its own hint instead. First-run's "Setup Wi-Fi" opens Noctalia's network tab. Noctalia's first-run wizard is off, because kiln's `/etc/xdg/noctalia/50-kiln.toml` already sets what it asks, and every account starts past Vicinae's, which asks for a theme and a hotkey kiln sets (`/usr/share/user-tmpfiles.d/kiln-vicinae.conf`). Omarchy helpers that show an OSD or refresh the bar through its shell still run; the shell call does nothing, and Noctalia draws its own volume and brightness OSD.

## Updates and rollback

**Omarchy** updates with `omarchy-update`: a Snapper snapshot, `pacman -Syu`, the AUR via yay, `omarchy-migrate`, hooks, `mise up`. Rollback is booting a Snapper snapshot from Limine.

**kiln** updates as a whole image: `bootc upgrade` to the next build, rollback with `bootc rollback`. The image is the unit of change, so a kiln update is "rebuild the image from a newer kiln commit". kiln checks every six hours, downloads on unmetered links, and stages the release for the next restart without rebooting ([updates.md](reference/updates.md)). Omarchy's update commands are `kiln-update` at their own paths: `omarchy-update` checks, downloads at once and offers a restart; `omarchy-update-available` names the release on offer, or says kiln is up to date; `omarchy-update-requires-free-space` wants 10 GiB on `/sysroot`, where releases are stored, since `df /` shows nothing free on the composefs root. The Install/Remove menus assume pacman and do not work. `omarchy-migrate` still runs Omarchy's migrations per user, but every migration at v4.0.4 is marked applied for new users (as Omarchy's packages do), and a future migration that calls pacman would fail.

## Software

The full table is [omarchy-packages.md](omarchy-packages.md). In summary:

- **From Fedora, under Fedora's names** (141): mostly the same software; Arch's single packages are sometimes several in Fedora (`noto-fonts`, `bluez-utils`, `inetutils`).
- **From COPRs**: Hyprland and its tools, `uwsm`, `quickshell` 0.3.2 and `gpu-screen-recorder` (lionheartp/Hyprland), `vicinae` (quadratech188/vicinae), `ghostty` (scottames/ghostty), `mise`, `starship`, `lazygit`. `noctalia` is Fedora's. The `lazygit` build (0.47.2) is older than Omarchy's.
- **From RPM Fusion**: Intel's media driver and full `ffmpeg`, with the H.264 and HEVC codecs Fedora leaves out, like Arch's. Fedora's `noopenh264` replaces Cisco's OpenH264 ([ADR 0001](adrs/0001-proprietary-drivers-and-firmware.md)).
- **Fetched on the device**: firmware kiln may not redistribute, such as Dell's sensor-hub image for the XPS 13 DX13260, comes from its vendor and is checked against hashes in the image ([ADR 0001](adrs/0001-proprietary-drivers-and-firmware.md)).
- **Substituted**:
  - Docker is left out, with everything Omarchy adds for it: `docker-buildx`, `docker-compose`, `lazydocker`, `ufw-docker`, `docker.socket`, its `etc/` files (`docker/daemon.json`, the `docker.service` drop-in, resolved's listener on the Docker bridge), its firewall rules, its launcher and the Docker TUI on Super+Shift+D. Containers are Fedora's podman, rootless for the owner: `kiln-subids.service` gives people's accounts the subordinate UIDs and GIDs that `useradd` would have, which systemd-sysusers, making the owner's account at install, doesn't. Omarchy commands that drive Docker (`omarchy-install-docker-dbs`, `omarchy-windows-vm`, the sudoless-Docker setup) fail with no `docker` command.
  - GTK's Adwaita-dark comes from `adw-gtk3-theme` (Fedora has no `gnome-themes-extra`).
  - WebP image previews come from `glycin-loaders` (no `webp-pixbuf-loader`).
  - From Flathub: LocalSend, Obsidian, Pinta (Fedora's Pinta is 1.7).
  - Papers replaces evince.
- **Added by kiln**, from Fedora: Loupe, Papers, Decibels, Foliate, Baobab and Flatseal; from Flathub, through `/usr/share/flatpak/preinstall.d`: Kooha, Cine, Gradia, Mission Center and Junction, and the clients of a self-hosted media server: Moonfin for Jellyfin's video, Feishin for music from a Subsonic or Jellyfin server, and OpenComic for comics from an OPDS catalogue (Foliate reads an OPDS catalogue's books). Every account starts Moonfin with hardware decoding on (`/usr/share/user-tmpfiles.d/kiln-moonfin.conf`), which Moonfin leaves off on Linux. Loupe, Papers, Decibels, Foliate and Cine are the defaults for images, PDF, audio, ebooks and video; Junction is installed, but links open in the browser directly.
- **Luciole is the file manager** and the portal's file chooser (`/etc/xdg/xdg-desktop-portal/hyprland-portals.conf`), built by kiln from its release (`packages/luciole`), in place of Nautilus, its previewer and Omarchy's Nautilus extensions. kiln's bindings launch it on SUPER+SHIFT+F and SUPER+ALT+SHIFT+F, and Omarchy's `omarchy-launch-nautilus` commands aren't installed.
- **The dock** pins Zen and Luciole where Omarchy's choices would be Chromium and Nautilus.
- **Sunshine**, the game-stream host Moonlight connects to, for the desktop on the Vision Pro: LizardByte's RPM pinned by digest, a user service in every session, its stream ports open to private networks and the tailnet, and its web UI served to the machine itself (`https://localhost:47990`), where a client's PIN pairs it. Its Desktop app moves the desktop to a headless output at the client's resolution for the stream, and back ([stream-to-moonlight.md](how-to/stream-to-moonlight.md)).
- **Sidra**, an Apple Music client, comes from its author's signed RPM repository, pinned to a release, with the signing key in `keys/vendor/wimpysworld.asc`.
- **Zen is the browser**, packaged by kiln from Zen's release build (`packages/zen-browser`), for links, HTML and `omarchy-launch-browser`. Chromium stays installed and runs Omarchy's web apps. Omarchy's first login doesn't set a per-user browser, so `/usr/share/applications/mimeapps.list` decides. 1Password's browser integration allows Zen through `/etc/1password/custom_allowed_browsers`. `/usr/share/applications/mimeapps.list` is kiln's own, based on Omarchy's, which kiln doesn't install.
- **Built by kiln** from RPM specs under `packages/`, each translated from Omarchy's own PKGBUILD at the 4.0.4 release with its source pin kept, and built in its own stage of the `Containerfile`: `aether`, `cliamp`, `herdr`, `hyprland-preview-share-picker`, `omacalc`, `omacut`, `omawrite`, `omarchy-nvim`, `tensaku`, `tobi-try`, `ttf-ia-writer`, `ttf-jetbrains-mono-nerd-basic`, `ttfx`, `tzupdate`, `usage`. Omarchy's own repository builds `omacalc`, `omacut`, `omawrite` and `omarchy-nvim` for x86_64 only; kiln builds them for arm64 as well. `ttfx` is 0.5.0, the version Omarchy's stable channel serves today, where the 4.0.4 package snapshot pinned 0.3.2.
- **Omarchy's own tools that v4.0.4 does not use** (`owe`, `omasnap`, `gliff`, `disktree`, `hype`, `monologue`, `signed`, `omarchy-hyprland-titlebars`) are in the package lists of Omarchy's later development branch only; v4.0.4 references none of them, so kiln does not ship them. Omarchy v4.0.4 takes screenshots with `grim`, `slurp` and `tensaku` and draws the wallpaper with its shell's own background plugin.
- **Fonts**: `JetBrainsMono Nerd Font` and the iA Writer fonts are kiln-built packages under Omarchy's package names, with the same files at the same paths.
- **Arch base packages Omarchy relies on without listing them** are installed explicitly where Fedora splits or omits them: `xdg-user-dirs`, `util-linux-script` (`script`), `libxkbcommon-utils` (`xkbcli`).
- **Qt logging** matches Arch: Fedora's `qt6-qtbase` turns off all debug output in `/usr/share/qt6/qtlogging.ini`, which also hides QML `console.log`, so kiln's `/etc/xdg/QtProject/qtlogging.ini` turns QML and JavaScript debug output back on and leaves Qt's own debug categories off.

## System setup

- **Services** are Omarchy's, less docker.socket: cups, avahi, systemd-resolved, NetworkManager (wait-online masked), power-profiles-daemon, SDDM, systemd-oomd, ufw, bluetooth. Omarchy's `linux-modules-cleanup` is Arch's kernel-modules-hook and has no counterpart; Fedora Atomic's kernels live in the image. kiln adds `tailscaled`.
- **Firewall** is ufw with Omarchy's policy (deny incoming, LocalSend's port), less its Docker rules; Fedora Atomic's default firewalld is removed. ufw cannot run in an image build (it probes the running kernel's netfilter), so the policy is applied by `kiln-omarchy-firewall.service` at first boot, before `ufw.service`, with the same `ufw` commands Omarchy's installer runs. ufw drives nftables through `iptables-nft`. ufw denies routed traffic, which would cut podman's containers on a rootful bridge network off, DNS included, so `kiln-podman-firewall.service` lets traffic routed in from `podman+` out. A port a podman container publishes stays closed.
- **Logs and diagnostics** are kiln's addition: a persistent journal capped at 1 GiB (`/usr/lib/systemd/journald.conf.d/20-kiln.conf`), `systemd-pstore`, smartmontools, nvme-cli and fwupd. kdump is off ([kdump.md](spikes/kdump.md)).
- **Remote access** is kiln's addition: Tailscale, sshd and mosh. sshd takes keys only and refuses root (`/etc/ssh/sshd_config.d/10-kiln.conf`); its key exchange is OpenSSH's default. `kiln-omarchy-firewall.service` also opens SSH (22/tcp) and mosh (60000–61000/udp) on `tailscale0` and nowhere else. `bin/kiln-bootstrap` enrolls Tailscale with `--netfilter-mode=nodivert`, so those rules decide: tailscaled creates its chains but doesn't jump to them from `INPUT`. In Tailscale's default mode it puts its own chain first in `INPUT` and accepts everything arriving on `tailscale0` ([`addBase4`](https://github.com/tailscale/tailscale/blob/v1.106.4/util/linuxfw/iptables_runner.go)), leaving the tailnet's access policy as the only filter between tailnet devices and the laptop. A device enrolled in that mode moves to the other with `tailscale set --netfilter-mode=nodivert`.
- **Hardware**: Omarchy installs packages and writes kernel arguments on detection (NVIDIA, Intel media and power, ASUS, Framework, Dell, Surface, T2 Macs, Broadcom). A Fedora Atomic image cannot detect hardware at build time, so these belong in hardware-specific images; Limine kernel arguments become `/usr/lib/bootc/kargs.d` entries and mkinitcpio drop-ins become dracut configuration there. The always-safe pieces (Apple keyboard `fnmode`) are in the image.
- **Boot splash, greeter and default theme**: kiln boots, unlocks the disk and logs in under its own Plymouth and SDDM themes from `kiln-branding` ([design language](design-language.md)), and a new account starts on the Kiln desktop theme instead of Tokyo Night, with FiraCode Nerd Font Mono wherever Omarchy names JetBrains Mono as its monospace font. Omarchy's themes stay installed and selectable. The lock screen names the account above the password field (`files/scripts/omarchy-patches/lock-owner-name.patch`). Omarchy rewrites its Plymouth and SDDM themes at runtime with `omarchy-plymouth-set` and `omarchy-refresh-sddm`, but `/usr` is read-only on a running system, so those two commands cannot rebrand kiln; a Plymouth theme also only reaches the boot splash once it is in the image's initramfs.

## Architecture

Omarchy v4.0.4 supports x86_64 only; its aarch64 package lists exist only on the `quattro` development branch. kiln builds for arm64 as well, which is what runs in Parallels on Apple Silicon. Omarchy itself turns off animations and transparency when it detects a VM.

## The Parallels guest

These are policy for the virtual machine on an encrypted, locked Mac, set by the VM's kickstart (`install/parallels.ks`) and `bin/kiln-vm`, not by the image; a laptop install leaves them out:

- **No login prompt**: SDDM logs `ivy` in, with the `autologin.conf` Omarchy's own installer writes for an encrypted install.
- **No idle lock**: the account's `~/.config/noctalia/90-stay-awake.toml` turns off Noctalia's idle lock and screen-off.
- **SSH from the Mac**: sshd is enabled with the operator's key, and the firewall opens port 22 with the rule Omarchy's own "Setup → SSH server" adds (`ufw limit 22/tcp comment omarchy-sshd`).
- **No audio capture**: the virtual sound card's input is the Mac's microphone and Parallels cannot detach it, so WirePlumber never creates the input node ([upstream-issues.md](upstream-issues.md)).
- **No mDNS on the Parallels network**: avahi ignores the interface whose only peer is the Mac.

One guest-motivated change is image-wide: PipeWire's AirPlay (RAOP) discovery is off everywhere, since nothing kiln talks to uses it.

## The Secure Boot VM

The build host's test VM (`bin/kiln-vm-x86`, [test-an-image-in-the-vm.md](how-to/test-an-image-in-the-vm.md)) runs the image a device runs, installed the way a device is, so it differs only where its virtual hardware does:

- **No 3D acceleration by default.** Its display is `virtio-vga`, and Hyprland renders with Mesa's llvmpipe. `start --gl` gives it `virtio-vga-gl`, which Hyprland renders on with virgl. `bin/kiln-desktop-check` passes every scenario on both.
- **A serial console.** The firmware's console is a serial port, so systemd-stub adds a serial `console=` and the disk passphrase prompt shows there too, and the tests add a serial login with a systemd credential. A laptop has neither.
