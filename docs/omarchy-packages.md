# Omarchy packages on Fedora

Every package Omarchy v4.0.4 installs, from `install/omarchy-base.packages` (147) and `install/omarchy-other.packages` (57), mapped to how kiln gets it on Fedora 44 Atomic. Omarchy is pinned at tag `v4.0.4`, commit `c668141e9c42b13c80c9ca4ea108e11708c5e8a5`. Package names and versions were checked on 2026-10-17 against Fedora 44 (release and updates), RPM Fusion, the COPRs named below and Flathub, separately for x86_64 and aarch64.

## Summary

| action | base | other | total |
|---|---|---|---|
| install | 104 | 24 | 128 |
| substitute | 6 | 18 | 24 |
| build | 13 | 0 | 13 |
| drop | 19 | 0 | 19 |
| skip-arch-only | 4 | 9 | 13 |
| skip-hardware | 1 | 6 | 7 |
| **all** | **147** | **57** | **204** |

- **install**: the same software is packaged for Fedora, under the name shown. Repositories beyond Fedora's own are COPR [lionheartp/Hyprland](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/), [jdxcode/mise](https://copr.fedorainfracloud.org/coprs/jdxcode/mise/), [atim/starship](https://copr.fedorainfracloud.org/coprs/atim/starship/), [atim/lazygit](https://copr.fedorainfracloud.org/coprs/atim/lazygit/), [atim/lazydocker](https://copr.fedorainfracloud.org/coprs/atim/lazydocker/), [lukenukem/asus-linux](https://copr.fedorainfracloud.org/coprs/lukenukem/asus-linux/), [sharpenedblade/t2linux](https://copr.fedorainfracloud.org/coprs/sharpenedblade/t2linux/), and [RPM Fusion](https://rpmfusion.org/) free and nonfree.
- **substitute**: different software, or a different delivery (Flatpak, akmod), does the same job.
- **drop**: kiln has no use for it, since what needed it was replaced or belongs to the owner's dotfiles.
- **build**: nothing usable exists; kiln has to package it. Each one has a node under kiln#6 "Package Omarchy's own tools for Fedora", named in the note.
- **skip-arch-only**: belongs to Arch's packaging, boot or snapshot machinery; the note names the Fedora Atomic mechanism that replaces it.
- **skip-hardware**: drives hardware kiln runs on none of; re-filed if kiln ever does (kiln#31, dropped 2026-12-07).

The Fedora column gives the package, the newest version found, where it comes from, and the architectures it was found for. Anything found for x86_64 only is hardware that only exists on x86_64 (Intel media, ASUS, T2 Macs, Broadcom Wi-Fi, 32-bit NVIDIA libraries for Steam).

v4.0.4 has no aarch64 package lists (they exist only on the `quattro` branch), but the source column notes where Omarchy's own repository builds a package for x86_64 only: `omacalc`, `omacut`, `omawrite` and `omarchy-nvim` (and `omasnap` below).

## Base packages

| package | source | Fedora equivalent | action | note |
|---|---|---|---|---|
| `aether` | omarchy repo | none | build | Omarchy's theme designer; kiln#15. |
| `alsa-utils` | arch extra | `alsa-utils` 1.2.16 (Fedora; x86_64, aarch64) | install |  |
| `asdcontrol` | omarchy repo | none | skip-hardware | Apple Studio Display brightness control (omakasui/asdcontrol); kiln#31. |
| `avahi` | arch extra | `avahi` 0.9~rc2 (Fedora; x86_64, aarch64) | install |  |
| `bash-completion` | arch extra | `bash-completion` 2.17 (Fedora; x86_64, aarch64) | install |  |
| `bat` | arch extra | `bat` 0.26.1 (Fedora; x86_64, aarch64) | install |  |
| `bluez` | arch extra | `bluez` 5.87+1.git8750129efca8 (Fedora; x86_64, aarch64) | install |  |
| `bluez-tools` | arch extra | `bluez-tools` 0.2.0 (Fedora; x86_64, aarch64) | install |  |
| `bluez-utils` | arch extra | `bluez` 5.87+1.git8750129efca8 (Fedora; x86_64, aarch64)<br>`bluez-deprecated` 5.87+1.git8750129efca8 (Fedora; x86_64, aarch64) | install | Fedora ships `bluetoothctl`/`btmon` in `bluez`; `hcitool` and friends are in `bluez-deprecated`. |
| `bolt` | arch extra | `bolt` 0.9.11 (Fedora; x86_64, aarch64) | install |  |
| `brightnessctl` | arch extra | `brightnessctl` 0.5.1 (Fedora; x86_64, aarch64) | install |  |
| `btop` | arch extra | `btop` 1.4.7 (Fedora; x86_64, aarch64) | install |  |
| `chromium` | arch extra | `chromium` 155.0.8059.79 (Fedora; x86_64, aarch64) | install |  |
| `clang` | arch extra | `clang` 22.1.8 (Fedora; x86_64, aarch64) | install |  |
| `cliamp` | omarchy repo | none | build | Terminal music player; kiln#19. |
| `cups` | arch extra | `cups` 2.4.19 (Fedora; x86_64, aarch64) | install |  |
| `cups-filters` | arch extra | `cups-filters` 2.0.1 (Fedora; x86_64, aarch64) | install |  |
| `cups-pk-helper` | arch extra | `cups-pk-helper` 0.2.7 (Fedora; x86_64, aarch64) | install |  |
| `ddcutil` | arch extra | `ddcutil` 2.2.1 (Fedora; x86_64, aarch64) | install |  |
| `docker` | arch extra | `moby-engine` 29.8.2 (Fedora; x86_64, aarch64) | drop | kiln has no Docker; containers are Fedora's podman. |
| `docker-buildx` | arch extra | `docker-buildx` 0.38.0 (Fedora; x86_64, aarch64) | drop | kiln has no Docker; containers are Fedora's podman. |
| `docker-compose` | arch extra | `docker-compose` 5.6.0 (Fedora; x86_64, aarch64) | drop | kiln has no Docker; containers are Fedora's podman. |
| `dosfstools` | arch core | `dosfstools` 4.2 (Fedora; x86_64, aarch64) | install |  |
| `dotnet-runtime` | arch extra | `dotnet-runtime-10.0` 10.0.4 (Fedora; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `dua-cli` | arch extra | `dua-cli` 2.38.1 (Fedora; x86_64, aarch64) | install |  |
| `evince` | arch extra | `papers` 51.1 (Fedora; x86_64, aarch64) | substitute | kiln's PDF viewer is Papers, GNOME's successor to evince (kiln#136). |
| `exfatprogs` | arch extra | `exfatprogs` 1.4.3 (Fedora; x86_64, aarch64) | install |  |
| `expac` | arch extra | none | skip-arch-only | pacman database query tool; `rpm -q --queryformat` / `dnf repoquery` replace it. |
| `eza` | arch extra | `eza` 0.23.5 (Fedora; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `fakeroot` | arch core | `fakeroot` 1.37.1 (Fedora; x86_64, aarch64) | install |  |
| `fastfetch` | arch extra | `fastfetch` 2.68.1 (Fedora; x86_64, aarch64) | install |  |
| `fcitx5` | arch extra | `fcitx5` 5.1.23 (Fedora; x86_64, aarch64) | install |  |
| `fcitx5-gtk` | arch extra | `fcitx5-gtk` 5.1.7 (Fedora; x86_64, aarch64) | install |  |
| `fcitx5-qt` | arch extra | `fcitx5-qt` 5.1.16 (Fedora; x86_64, aarch64) | install |  |
| `fd` | arch extra | `fd-find` 10.4.2 (Fedora; x86_64, aarch64) | install |  |
| `ffmpegthumbnailer` | arch extra | `ffmpegthumbnailer` 2.3.0 (Fedora; x86_64, aarch64) | install |  |
| `fontconfig` | arch extra | `fontconfig` 2.17.0 (Fedora; x86_64, aarch64) | install |  |
| `foot` | arch extra | `foot` 1.27.0 (Fedora; x86_64, aarch64) | install |  |
| `fzf` | arch extra | `fzf` 0.74.4 (Fedora; x86_64, aarch64) | install |  |
| `git` | arch extra | `git` 2.56.0 (Fedora; x86_64, aarch64) | install |  |
| `gnome-keyring` | arch extra | `gnome-keyring` 50.0 (Fedora; x86_64, aarch64) | install |  |
| `gnome-themes-extra` | arch extra | `adw-gtk3-theme` 6.4 (Fedora; x86_64, aarch64) | substitute | `gnome-themes-extra` (Adwaita-dark for GTK2/3) is not in Fedora 44; `adw-gtk3-theme` is the libadwaita-look GTK3 theme omadora uses. Check Omarchy's `gtk-theme` setting still resolves. |
| `grim` | arch extra | `grim` 1.5.0 (Fedora; x86_64, aarch64) | install |  |
| `gpu-screen-recorder` | arch extra (also omarchy repo) | `gpu-screen-recorder` 6.1.4 (COPR lionheartp/Hyprland; x86_64, aarch64) | install | From the lionheartp/Hyprland COPR (6.1.4, same as Arch extra). omadora uses the Flathub app instead. |
| `gum` | arch extra | `gum` 0.17.0 (Fedora; x86_64, aarch64) | install |  |
| `gvfs-mtp` | arch extra | `gvfs-mtp` 1.60.3 (Fedora; x86_64, aarch64) | install |  |
| `gvfs-nfs` | arch extra | `gvfs-nfs` 1.60.3 (Fedora; x86_64, aarch64) | install |  |
| `gvfs-smb` | arch extra | `gvfs-smb` 1.60.3 (Fedora; x86_64, aarch64) | install |  |
| `herdr` | omarchy repo | none | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `hyprland` | arch extra (also omarchy repo) | `hyprland` 0.56.2 (COPR lionheartp/Hyprland; x86_64, aarch64) | install | COPR lionheartp/Hyprland, 0.56.2. |
| `hyprland-guiutils` | arch extra | `hyprland-guiutils` 0.2.2 (COPR lionheartp/Hyprland; x86_64, aarch64) | install | COPR lionheartp/Hyprland. |
| `hyprland-preview-share-picker` | omarchy repo (x86_64 only) | none | build | kiln#23. |
| `hyprpicker` | arch extra | `hyprpicker` 0.4.7 (COPR lionheartp/Hyprland; x86_64, aarch64) | install | COPR lionheartp/Hyprland. |
| `hyprsunset` | arch extra | `hyprsunset` 0.4.0 (COPR lionheartp/Hyprland; x86_64, aarch64) | install | COPR lionheartp/Hyprland. |
| `imagemagick` | arch extra | `ImageMagick` 7.1.2.32 (Fedora; x86_64, aarch64) | install |  |
| `imv` | arch extra | `imv` 5.0.1 (Fedora; x86_64, aarch64) | install |  |
| `inetutils` | arch core | `hostname` 3.25 (Fedora; x86_64, aarch64)<br>`telnet` 0.17 (Fedora; x86_64, aarch64) | install | Arch's `inetutils` bundles `hostname`, `telnet`, `ftp` and more; Fedora splits them (`ftp` also exists). Omarchy needs `hostname`. |
| `inotify-tools` | arch extra | `inotify-tools` 4.23.9.0 (Fedora; x86_64, aarch64) | install |  |
| `inxi` | arch extra | `inxi` 3.3.41 (Fedora; x86_64, aarch64) | install |  |
| `networkmanager` | arch extra | `NetworkManager` 1.56.1 (Fedora; x86_64, aarch64) | install | omadora replaces it with iwd + systemd-networkd; Omarchy's shell needs NetworkManager (see docs/spikes/omarchy-shell-on-fedora.md). |
| `jq` | arch extra | `jq` 1.8.1 (Fedora; x86_64, aarch64) | install |  |
| `kdenlive` | arch extra | `kdenlive` 26.08.1 (Fedora; x86_64, aarch64) | install |  |
| `kernel-modules-hook` | arch extra | none | skip-arch-only | Keeps the running kernel's modules after a pacman kernel upgrade; ostree deployments never remove the booted kernel's modules. |
| `lazydocker` | arch extra | `lazydocker` 0.23.3 (COPR atim/lazydocker; x86_64, aarch64) | drop | kiln has no Docker; containers are Fedora's podman. |
| `lazygit` | arch extra | `lazygit` 0.47.2 (COPR atim/lazygit; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `less` | arch core | `less` 704 (Fedora; x86_64, aarch64) | install |  |
| `libsecret` | arch core | `libsecret` 0.21.8.2 (Fedora; x86_64, aarch64) | install |  |
| `libvips` | arch extra | `vips` 8.18.3 (Fedora; x86_64, aarch64) | install |  |
| `libyaml` | arch extra | `libyaml` 0.2.5 (Fedora; x86_64, aarch64) | install |  |
| `libreoffice-fresh` | arch extra | `libreoffice` 26.2.6.3 (Fedora; x86_64, aarch64) | install |  |
| `llvm` | arch extra | `llvm` 22.1.8 (Fedora; x86_64, aarch64) | install |  |
| `localsend` | omarchy repo | Flathub `org.localsend.localsend_app` 1.18.2 (x86_64, aarch64) | substitute | Not in Fedora; no maintained COPR for both arches. Flathub 1.18.2 (same as Omarchy). omadora does this, with a CLI wrapper. |
| `lua51` | arch extra | `compat-lua` 5.1.5 (Fedora; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `luarocks` | arch extra | `luarocks` 3.9.2 (Fedora; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `man-db` | arch core | `man-db` 2.13.1 (Fedora; x86_64, aarch64) | install |  |
| `mariadb-libs` | arch extra | `mariadb-connector-c` 3.4.9 (Fedora; x86_64, aarch64) | install |  |
| `mise-bin` | omarchy repo | `mise` 2026.9.18 (COPR jdxcode/mise; x86_64, aarch64) | install | COPR jdxcode/mise. |
| `moonlight-qt` | arch extra | `moonlight-qt` 6.2.0 and a later snapshot (Fedora 45; x86_64, aarch64) | install | Fedora 45 ships it (kiln#136). |
| `mpv` | arch extra | `mpv` 0.41.0 (Fedora; x86_64, aarch64) | install |  |
| `mpv-mpris` | arch extra | `mpv-mpris` 1.2 (Fedora; x86_64, aarch64) | install |  |
| `nautilus` | arch extra | `luciole` 1.0.0 (kiln-built, `packages/luciole`; x86_64, aarch64) | substitute | kiln's file manager and file chooser is Luciole (kiln#134). |
| `nautilus-python` | arch extra | none | drop | Only Nautilus loads its extensions (kiln#134). |
| `gnome-disk-utility` | arch extra | `gnome-disk-utility` 46.1 (Fedora; x86_64, aarch64) | install |  |
| `noto-fonts` | arch extra | `google-noto-sans-fonts` 20251201 (Fedora; x86_64, aarch64)<br>`google-noto-serif-fonts` 20251201 (Fedora; x86_64, aarch64) | install | Arch's one package is several in Fedora. |
| `noto-fonts-cjk` | arch extra | `google-noto-sans-cjk-fonts` 2.004 (Fedora; x86_64, aarch64)<br>`google-noto-serif-cjk-fonts` 2.003 (Fedora; x86_64, aarch64) | install |  |
| `noto-fonts-emoji` | arch extra | `google-noto-color-emoji-fonts` 20260921 (Fedora; x86_64, aarch64) | install | The colour font; Fedora's `google-noto-emoji-fonts` is the monochrome one. |
| `nss-mdns` | arch extra | `nss-mdns` 0.15.1 (Fedora; x86_64, aarch64) | install |  |
| `nvim` | arch extra (provided by `neovim`) | `neovim` 0.12.5 (Fedora; x86_64, aarch64) | install | Arch's `nvim` is the Omarchy-repo name for neovim. |
| `obs-studio` | arch extra | `obs-studio` 32.1.1 (Fedora; x86_64, aarch64) | install |  |
| `obsidian` | arch extra (also omarchy repo) | Flathub `md.obsidian.Obsidian` 1.14.4 (x86_64, aarch64) | substitute | Proprietary; not in Fedora. Flathub 1.14.4 (Omarchy's aarch64 repo has the same). |
| `omacalc` | omarchy repo (x86_64 only) | none | build | kiln#22. |
| `omacut` | omarchy repo (x86_64 only) | none | build | kiln#22. |
| `omawrite` | omarchy repo (x86_64 only) | none | build | kiln#22. |
| `omarchy-nvim` | omarchy repo (x86_64 only) | none | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `pacman-contrib` | arch extra | none | skip-arch-only | pacman helpers (`paccache`, `checkupdates`); rpm-ostree / bootc handle updates and cleanup. |
| `pamixer` | arch extra | `pamixer` 1.6 (Fedora; x86_64, aarch64) | install |  |
| `pinta` | arch extra (also omarchy repo) | Flathub `com.github.PintaProject.Pinta` 3.1.2 (x86_64, aarch64) | substitute | Fedora's `pinta` is 1.7.1 (GTK3, 2021); Omarchy ships 3.1.2. Flathub has 3.1.2. |
| `plocate` | arch extra | `plocate` 1.1.25 (Fedora; x86_64, aarch64) | install |  |
| `plymouth` | arch extra | `plymouth` 24.004.60 (Fedora; x86_64, aarch64) | install |  |
| `postgresql-libs` | arch extra | `libpq` 18.0 (Fedora; x86_64, aarch64) | install |  |
| `power-profiles-daemon` | arch extra | `power-profiles-daemon` 0.30 (Fedora; x86_64, aarch64) | install |  |
| `python-gobject` | arch extra | `python3-gobject` 3.56.3 (Fedora; x86_64, aarch64) | install |  |
| `python-poetry-core` | arch extra | `python3-poetry-core` 2.3.0 (Fedora; x86_64, aarch64) | install |  |
| `ttfx` | omarchy repo | none | build | kiln#17. |
| `qemu-user-static-binfmt` | arch extra | `qemu-user-static` 10.2.2 (Fedora; x86_64, aarch64)<br>`qemu-user-binfmt` 10.2.2 (Fedora; x86_64, aarch64) | install |  |
| `qrencode` | arch extra | `qrencode` 4.1.1 (Fedora; x86_64, aarch64) | install |  |
| `qt6-imageformats` | arch extra | `qt6-qtimageformats` 6.11.2 (Fedora; x86_64, aarch64) | install |  |
| `quickshell` | arch extra | `quickshell` 0.2.1^git20260209.dacfa9d (Fedora; x86_64, aarch64) | build | Fedora 44 has 0.2.1^git20260209, too old for Omarchy's shell (needs `updatesEnabled` and the IPC display fix); kiln builds 0.3.2 from Fedora's spec, see docs/spikes/omarchy-shell-on-fedora.md. The lionheartp/Hyprland COPR now carries a 0.3.2 git snapshot (0.3.2-3.git.20261017.2b4501a) for both arches, which may make the build unnecessary; kiln#24. |
| `ripgrep` | arch extra | `ripgrep` 15.2.0 (Fedora; x86_64, aarch64) | install |  |
| `ruby` | arch extra | `ruby` 4.0.7 (Fedora; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `tensaku` | omarchy repo | none | build | From Omarchy's repo (jondkinney/tensaku 0.29.0, both arches); kiln#26. |
| `sddm` | arch extra | `sddm` 0.21.0 (Fedora; x86_64, aarch64) | install |  |
| `slurp` | arch extra | `slurp` 1.5.0 (Fedora; x86_64, aarch64) | install |  |
| `socat` | arch extra | `socat` 1.8.1.1 (Fedora; x86_64, aarch64) | install |  |
| `starship` | arch extra | `starship` 1.24.2 (COPR atim/starship; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `sushi` | arch extra | none | drop | Nautilus's previewer; Luciole previews files itself (kiln#134). |
| `system-config-printer` | arch extra | `system-config-printer` 1.5.18 (Fedora; x86_64, aarch64) | install |  |
| `tesseract` | arch extra | `tesseract` 5.5.3 (Fedora; x86_64, aarch64) | install |  |
| `tesseract-data-eng` | arch extra | `tesseract-langpack-eng` 4.1.0 (Fedora; x86_64, aarch64) | install |  |
| `tldr` | arch extra | `tldr` 3.4.4 (Fedora; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `tree-sitter-cli` | arch extra | `tree-sitter-cli` 0.26.11 (Fedora; x86_64, aarch64) | install |  |
| `tmux` | arch extra | `tmux` 3.7c (Fedora; x86_64, aarch64) | install |  |
| `tobi-try` | omarchy repo | none | drop | The developer environment is the owner's dotfiles' (ADR 0004). |
| `ttf-ia-writer` | omarchy repo | none | build | iA Writer fonts (iaolo/iA-Fonts); kiln#30. |
| `ttf-jetbrains-mono-nerd-basic` | omarchy repo | none | build | Fedora has plain JetBrains Mono, but Omarchy's configs name the `JetBrainsMono Nerd Font` family; kiln#30. |
| `tzupdate` | omarchy repo | none | build | Sets the timezone from geolocation (cdown/tzupdate 3.1.0, in Omarchy's repo for both arches); kiln#27. |
| `udiskie` | arch extra | `udiskie` 2.7.0 (Fedora; x86_64, aarch64) | install |  |
| `ufw` | arch extra | `ufw` 0.35 (Fedora; x86_64, aarch64) | install | Fedora Atomic ships firewalld; kiln has to pick one. |
| `ufw-docker` | omarchy repo | none | drop | Shell script (chaifeng/ufw-docker) that lets ufw govern Docker's published ports; kiln has no Docker; containers are Fedora's podman. |
| `unzip` | arch extra | `unzip` 6.0 (Fedora; x86_64, aarch64) | install |  |
| `usage` | arch extra | none | build | jdx/usage (6.12.1 in Arch extra), the CLI-spec tool mise uses for completions; not in Fedora or the jdxcode/mise COPR; kiln#29. |
| `uwsm` | arch extra | `uwsm` 0.27.0 (COPR lionheartp/Hyprland; x86_64, aarch64) | install | COPR lionheartp/Hyprland. |
| `whois` | arch extra | `whois` 5.6.6 (Fedora; x86_64, aarch64) | install |  |
| `wireless-regdb` | arch core | `wireless-regdb` 2026.09.03 (Fedora; x86_64, aarch64) | install |  |
| `wireplumber` | arch extra | `wireplumber` 0.5.18 (Fedora; x86_64, aarch64) | install |  |
| `wl-clipboard` | arch extra | `wl-clipboard` 2.2.1^git20251124.e808203 (Fedora; x86_64, aarch64) | install |  |
| `wtype` | arch extra | `wtype` 0.4 (Fedora; x86_64, aarch64) | install |  |
| `woff2-font-awesome` | arch extra | `fontawesome-fonts-web` 6.7.2 (Fedora; x86_64, aarch64) | install | Font Awesome 6.7.2 web fonts; `fontawesome-6-free-fonts` is the OTF if a desktop font is what is wanted. |
| `xdg-desktop-portal-gtk` | arch extra | `xdg-desktop-portal-gtk` 1.15.3 (Fedora; x86_64, aarch64) | install |  |
| `xdg-desktop-portal-hyprland` | arch extra | `xdg-desktop-portal-hyprland` 1.4.1 (COPR lionheartp/Hyprland; x86_64, aarch64) | install | COPR lionheartp/Hyprland. |
| `xdg-terminal-exec` | arch extra (also omarchy repo) | `xdg-terminal-exec` 0.14.3 (Fedora; x86_64, aarch64) | install |  |
| `xournalpp` | arch extra | `xournalpp` 1.3.7 (Fedora; x86_64, aarch64) | install |  |
| `yaru-icon-theme` | omarchy repo | `yaru-icon-theme` 25.10.3 (Fedora; x86_64, aarch64) | install | Fedora 25.10.3 vs Omarchy 26.10.3; the spike saw `input-keyboard-symbolic` missing. |
| `yay` | omarchy repo (x86_64 only) | none | skip-arch-only | AUR helper; rpm-ostree / dnf in the image build replace it. |
| `yt-dlp` | arch extra | `yt-dlp` 2026.08.19 (Fedora; x86_64, aarch64) | install |  |
| `zbar` | arch extra | `zbar` 0.23.95 (Fedora; x86_64, aarch64) | install |  |
| `zoxide` | arch extra | `zoxide` 0.9.8 (Fedora; x86_64, aarch64) | drop | The developer environment is the owner's dotfiles' (ADR 0004). |

## Other packages

These are installed by `install/hardware/*.sh` on matching hardware, or by the ISO, rather than on every system.

| package | source | Fedora equivalent | action | note |
|---|---|---|---|---|
| `autoconf-archive` | arch extra | `autoconf-archive` 2024.10.16 (Fedora; x86_64, aarch64) | install |  |
| `asusctl` | arch extra (also omarchy repo) | `asusctl` 6.3.8 (COPR lukenukem/asus-linux; x86_64) | install | COPR lukenukem/asus-linux, x86_64 only (ASUS laptops are x86_64). |
| `base` | arch core | none | skip-arch-only | Arch meta package; the Fedora Atomic base image is the base. |
| `base-devel` | arch core | none | skip-arch-only | Arch build toolchain meta package; build in a toolbox, or the image build stage, instead. |
| `broadcom-wl-dkms` | arch extra | `akmod-wl` 6.30.223.271 (RPM Fusion nonfree; x86_64) | substitute | RPM Fusion nonfree akmod, x86_64 only. On Atomic the module is built at image-build time, not by DKMS. |
| `btrfs-progs` | arch core | `btrfs-progs` 7.1 (Fedora; x86_64, aarch64) | install |  |
| `dkms` | arch extra | `akmods` 0.6.2 (Fedora; x86_64, aarch64) | substitute | Fedora builds out-of-tree modules with akmods; on Atomic they are built into the image. |
| `egl-wayland` | arch extra | `egl-wayland` 1.1.23 (Fedora; x86_64, aarch64) | install |  |
| `gst-plugin-pipewire` | arch extra | `pipewire-gstreamer` 1.6.9 (Fedora; x86_64, aarch64) | install |  |
| `gtk4-layer-shell` | arch extra | `gtk4-layer-shell` 1.3.0 (Fedora; x86_64, aarch64) | install |  |
| `libpulse` | arch extra | `pulseaudio-libs` 17.0 and `pulseaudio-utils` (Fedora; x86_64, aarch64) | install | Arch's package also ships `pactl`, which Omarchy's audio scripts call; Fedora splits it into `pulseaudio-utils`. |
| `intel-ipu7-camera` | omarchy repo (x86_64 only) | none | skip-hardware | Omarchy-repo package for Lunar Lake/Panther Lake MIPI cameras; Fedora has libcamera but not the IPU7 HAL bundle. kiln#31. x86_64 only. |
| `intel-lpmd` | arch extra (also omarchy repo) | `intel-lpmd` 0.1.0^git20260608.40d18a6 (Fedora; x86_64) | install | x86_64 only. |
| `intel-media-driver` | arch extra | `intel-media-driver` 26.3.5 (RPM Fusion nonfree; x86_64) | install | RPM Fusion's build, with the codecs Fedora's `libva-intel-media-driver` turns off ([ADR 0001](adrs/0001-proprietary-drivers-and-firmware.md)). x86_64 only. |
| `libva-intel-driver` | arch extra | `libva-intel-driver` 2.4.1^20241027gitd30e013 (RPM Fusion free; x86_64) | install | RPM Fusion free, x86_64 only. |
| `libva-nvidia-driver` | arch extra | `libva-nvidia-driver` 0.0.18 (Fedora; x86_64, aarch64) | install |  |
| `limine` | arch extra | none | skip-arch-only | Omarchy's bootloader; Fedora Atomic boots with GRUB managed by bootupd. |
| `limine-mkinitcpio-hook` | omarchy repo (x86_64 only) | none | skip-arch-only | Initramfs/boot-entry hook; Atomic builds the initramfs into the image with dracut. |
| `limine-snapper-sync` | omarchy repo (x86_64 only) | none | skip-arch-only | Boots snapper snapshots; ostree deployments and `rpm-ostree rollback` / `bootc rollback` replace it. |
| `linux-firmware` | arch core | `linux-firmware` 20260916 (Fedora; x86_64, aarch64) | install |  |
| `linux-omarchy` | omarchy repo (x86_64 only) | none | skip-arch-only | Omarchy's kernel; the Fedora kernel comes with the base image. |
| `linux-omarchy-headers` | omarchy repo (x86_64 only) | none | skip-arch-only | Headers for Omarchy's kernel; `kernel-devel` is the Fedora counterpart when modules are built. |
| `macbook12-spi-driver-dkms` | omarchy repo (x86_64 only) | none | skip-hardware | MacBook 12" SPI keyboard/touchpad driver (marc-git); mainline `applespi` covers some models. kiln#31. |
| `nvidia-580xx-dkms` | omarchy repo (x86_64 only) | `akmod-nvidia-580xx` 580.178.04 (RPM Fusion nonfree; x86_64, aarch64) | substitute | RPM Fusion nonfree. |
| `nvidia-dkms` | arch extra (provided by `nvidia-open-dkms`) | `akmod-nvidia` 615.78.08 (RPM Fusion nonfree; x86_64, aarch64) | substitute | RPM Fusion nonfree. |
| `nvidia-open-dkms` | arch extra | `akmod-nvidia-open` 595.58.03 (RPM Fusion nonfree; x86_64, aarch64) | substitute | RPM Fusion nonfree. |
| `nvidia-580xx-utils` | omarchy repo (x86_64 only) | `xorg-x11-drv-nvidia-580xx` 580.178.04 (RPM Fusion nonfree; x86_64, aarch64) | substitute | RPM Fusion nonfree. |
| `nvidia-utils` | arch extra | `xorg-x11-drv-nvidia` 615.78.08 (RPM Fusion nonfree; x86_64, aarch64) | substitute | RPM Fusion nonfree. |
| `lib32-nvidia-580xx-utils` | omarchy repo (x86_64 only) | `xorg-x11-drv-nvidia-580xx-libs.i686` 580.178.04 (RPM Fusion nonfree; x86_64) | substitute | 32-bit libs for Steam/Wine; x86_64 only. |
| `lib32-nvidia-utils` | arch multilib | `xorg-x11-drv-nvidia-libs.i686` 615.78.08 (RPM Fusion nonfree; x86_64) | substitute | 32-bit libs for Steam/Wine; x86_64 only. |
| `pipewire` | arch extra | `pipewire` 1.6.9 (Fedora; x86_64, aarch64) | install |  |
| `pipewire-alsa` | arch extra | `pipewire-alsa` 1.6.9 (Fedora; x86_64, aarch64) | install |  |
| `pipewire-jack` | arch extra | `pipewire-jack-audio-connection-kit` 1.6.9 (Fedora; x86_64, aarch64) | install |  |
| `pipewire-pulse` | arch extra | `pipewire-pulseaudio` 1.6.9 (Fedora; x86_64, aarch64) | install |  |
| `qt6-wayland` | arch extra | `qt6-qtwayland` 6.11.2 (Fedora; x86_64, aarch64) | install |  |
| `snapper` | arch extra | none | skip-arch-only | Omarchy snapshots `/` with snapper; ostree deployments give the same rollback. Fedora has `snapper` 0.13.0 if `/home` snapshots are wanted. |
| `sof-firmware` | arch extra | `alsa-sof-firmware` 2025.12.2 (Fedora; x86_64, aarch64) | install |  |
| `thermald` | arch extra | `thermald` 2.5.9 (Fedora; x86_64, aarch64) | install |  |
| `webp-pixbuf-loader` | arch extra | `glycin-loaders` 2.1.5 (Fedora; x86_64, aarch64) | substitute | Fedora 44's gdk-pixbuf has no separate WebP loader package; `glycin-loaders` decodes WebP. Unverified that WebP thumbnails render; check on the VM. |
| `yay-debug` | omarchy repo (x86_64 only) | none | skip-arch-only | Debug symbols for yay. |
| `tuxedo-drivers-nocompatcheck-dkms` | omarchy repo (x86_64 only) | none | skip-hardware | TUXEDO laptop drivers; COPRs exist for x86_64 only. kiln#31. |
| `yt6801-dkms` | omarchy repo (x86_64 only) | none | skip-hardware | Motorcomm YT6801 Ethernet driver. kiln#31. |
| `zram-generator` | arch extra | `zram-generator` 1.2.1 (Fedora; x86_64, aarch64) | install | Already on in Fedora by default. |
| `libvpl` | arch extra | `libvpl` 2.17.0 (Fedora; x86_64) | install | x86_64 only. |
| `vpl-gpu-rt` | arch extra | `intel-vpl-gpu-rt` 26.3.4 (Fedora; x86_64) | install | x86_64 only. |
| `vulkan-intel` | arch extra | `mesa-vulkan-drivers` 26.2.4 (Fedora; x86_64, aarch64) | substitute | Fedora ships every Mesa Vulkan driver in one package. |
| `vulkan-radeon` | arch extra | `mesa-vulkan-drivers` 26.2.4 (Fedora; x86_64, aarch64) | substitute | As above. |
| `vulkan-asahi` | arch extra | `mesa-vulkan-drivers` 26.2.4 (Fedora; x86_64, aarch64) | substitute | As above; Asahi hardware needs Fedora Asahi Remix, which kiln does not target. |
| `linux-firmware-marvell` | arch core | `linux-firmware` 20260916 (Fedora; x86_64, aarch64) | substitute | Fedora's `linux-firmware` includes `mrvl/` (checked: `sd8897_uapsta.bin.xz`). |
| `dell-xps-touchpad-haptics` | omarchy repo (x86_64 only) | none | skip-hardware | Omarchy's own package (omacom-io/omarchy-pkgs). kiln#31. |
| `lsp-plugins-lv2` | arch extra | `lsp-plugins-lv2` 1.2.29 (Fedora; x86_64, aarch64) | install |  |
| `apple-bcm-firmware` | arch-mact2 repo | `t2linux-scripts` (COPR sharpenedblade/t2linux; x86_64) | substitute | COPR sharpenedblade/t2linux; firmware is fetched from macOS by `get-apple-firmware`. x86_64 only. |
| `apple-t2-audio-config` | arch-mact2 repo | `t2linux-audio` 2.2.0 (COPR sharpenedblade/t2linux; x86_64) | substitute | COPR sharpenedblade/t2linux, x86_64 only. |
| `linux-t2` | arch-mact2 repo | `kernel (t2linux)` (COPR sharpenedblade/t2linux; x86_64) | substitute | T2-patched Fedora kernel from COPR sharpenedblade/t2linux, x86_64 only; replacing the base image's kernel is a separate image variant. |
| `linux-t2-headers` | arch-mact2 repo | `kernel (t2linux)` (COPR sharpenedblade/t2linux; x86_64) | substitute | `kernel-devel` from the same COPR. |
| `t2fanrd` | arch-mact2 repo | `t2fanrd` 0.1.1 (COPR sharpenedblade/t2linux; x86_64) | install | COPR sharpenedblade/t2linux, x86_64 only. |
| `qmk-hid` | omarchy repo | none | skip-hardware | Framework 16 keyboard/macropad tool (FrameworkComputer/qmk_hid, Rust). kiln#31. |

## Omarchy's own packages outside v4.0.4's lists

These are in the base list on Omarchy's `quattro` branch (commit `4e059acff2f4e4c4e5a303ce9bc97223097e45eb`), not in v4.0.4's lists, and v4.0.4 never references them. They are recorded here because the Omarchy experience kiln targets will need them. Versions are from Omarchy's repository databases (`https://pkgs.omarchy.org/{stable,rc,edge}/{x86_64,aarch64}/omarchy.db`).

| package | source | Fedora equivalent | action | note |
|---|---|---|---|---|
| `owe` | omarchy repo | none | build | https://github.com/omacom/owe, 0.2.10-4, both arches; wallpaper engine. kiln#13. |
| `owe-lockfeed` | omarchy repo | none | build | Same upstream, 0.2.10-2, both arches. kiln#13. |
| `gliff` | omarchy repo | none | build | https://github.com/omacom/gliff, 0.4.0-1, both arches. kiln#16. |
| `omasnap` | omarchy repo (x86_64 only) | none | build | https://github.com/tobi/omasnap, 1.20.1-1. kiln#14. |
| `disktree-bin` | omarchy repo | none | build | https://github.com/tobi/disktree, 0.11.0-3, both arches. kiln#21. |
| `hype` | omarchy repo (rc, edge) | none | build | https://github.com/omacom/hype, 0.6.0-1, both arches; Markdown presentations. Not the AUR's unrelated `hype` (hype.lol). kiln#32. |
| `monologue` | omarchy repo (rc, edge) | none | build | https://github.com/omacom/monologue, 0.3.1-1, both arches; webcam recorder. kiln#33. |
| `signed` | omarchy repo (rc, edge) | none | build | https://github.com/omacom/signed, 0.3.1-1, both arches; PDF signing. kiln#34. |
| `omarchy-hyprland-titlebars` | omarchy repo (rc, edge) | none | build | https://github.com/omacom/omarchy-hyprland-titlebars, 0.2.2-2, both arches; a Hyprland plugin, so it must be built against the shipped Hyprland. kiln#35. |

## Arch base packages Omarchy relies on

Not in either of Omarchy's lists, because Arch's base system has them; found by running Omarchy's user setup and test suites on kiln.

| package | source | Fedora equivalent | action | note |
|---|---|---|---|---|
| `xdg-user-dirs` | arch extra | `xdg-user-dirs` (Fedora; x86_64, aarch64) | install | `omarchy-provision-user` runs `xdg-user-dirs-update`. |
| `util-linux` (`script`) | arch core | `util-linux-script` (Fedora; x86_64, aarch64) | install | Fedora splits `script` out of `util-linux`; `omarchy-update` and Omarchy's tty helpers run it. |
| `libxkbcommon` (`xkbcli`) | arch extra | `libxkbcommon-utils` (Fedora; x86_64, aarch64) | install | Fedora splits `xkbcli` out; the bar's keyboard-layout widget runs `xkbcli list`. |

## Findings

- **quickshell** is `build` because Fedora 44's 0.2.1 snapshot breaks Omarchy's shell ([spike](spikes/omarchy-shell-on-fedora.md)). The lionheartp/Hyprland COPR kiln already uses now ships `quickshell-0.3.2-3.git.20261017.2b4501a` for both arches, the same commit as Omarchy's rc/edge package (`0.3.2.r7.g2b4501a`). kiln#24 should decide whether that is good enough before building.
- **pinta** is in Fedora but at 1.7.1 (GTK3, 2021); Omarchy ships 3.1.2. That makes Flathub the substitute, along with `localsend` and `obsidian`. omadora already installs LocalSend from Flathub.
- **gnome-themes-extra** and **webp-pixbuf-loader** are not in Fedora 44. The substitutes (`adw-gtk3-theme`, `glycin-loaders`) are untested against Omarchy's theme settings and image previews.
- **Firewall and NetworkManager**: Omarchy uses `ufw` (plus `ufw-docker`) and NetworkManager; Fedora Atomic defaults to firewalld, and omadora swaps NetworkManager for iwd + systemd-networkd. Both packages are available, but kiln still has to choose.
- Arch resolves `nvim` and `nvidia-dkms` through `provides` (`neovim`, `nvidia-open-dkms`), and the T2 packages come from the `arch-mact2` repository that `install/hardware/pacman.sh` adds.

## Verification

Coverage: every non-comment line of both v4.0.4 lists appears exactly once in its table. Run from the kiln repo:

```bash
#!/usr/bin/env bash
# Every non-comment line of v4.0.4's two package lists appears exactly once in its section's table.
set -euo pipefail
omarchy="${1:?path to an Omarchy checkout}"
doc="${2:-docs/omarchy-packages.md}"

rows() { # first column of the table under the given heading
  awk -v h="$1" '$0 == h {on = 1; next} /^## / {on = 0} on && /^\| `/' "$doc" |
    cut -d'|' -f2 | tr -d ' `' | sort
}
list() {
  git -C "$omarchy" show "v4.0.4:install/$1" | grep -v '^#' | grep -v '^[[:space:]]*$' | sort
}

status=0
for pair in "omarchy-base.packages:## Base packages" "omarchy-other.packages:## Other packages"; do
  file="${pair%%:*}" heading="${pair#*:}"
  dupes=$(rows "$heading" | uniq -d)
  missing=$(comm -23 <(list "$file") <(rows "$heading" | sort -u))
  extra=$(comm -13 <(list "$file") <(rows "$heading" | sort -u))
  echo "$file: $(list "$file" | wc -l | tr -d ' ') listed, $(rows "$heading" | wc -l | tr -d ' ') rows"
  [[ -z $dupes && -z $missing && -z $extra ]] || { echo "  duplicates: $dupes"; echo "  missing: $missing"; echo "  extra: $extra"; status=1; }
done
exit "$status"
```

Availability: every Fedora name in the tables was resolved with `dnf repoquery` in a `fedora:44` container on the build host, once per architecture, against Fedora 44 plus the COPRs and RPM Fusion. `names.txt` holds one candidate name per line:

```bash
#!/usr/bin/env bash
# usage: podman run --rm -v ./names.txt:/names.txt:ro,z -v ./repoquery.sh:/repoquery.sh:ro,z fedora:44 /repoquery.sh aarch64
set -uo pipefail
arch="$1"
repos=()
for copr in lionheartp/Hyprland jdxcode/mise atim/starship atim/lazygit atim/lazydocker lukenukem/asus-linux sharpenedblade/t2linux; do
  repos+=("--repofrompath=copr-${copr//\//-},https://download.copr.fedorainfracloud.org/results/$copr/fedora-44-$arch/")
done
for kind in free nonfree; do
  repos+=("--repofrompath=rpmfusion-$kind,https://download1.rpmfusion.org/$kind/fedora/releases/44/Everything/$arch/os/")
  repos+=("--repofrompath=rpmfusion-$kind-updates,https://download1.rpmfusion.org/$kind/fedora/updates/44/$arch/")
done
mapfile -t names < /names.txt
dnf -q repoquery --forcearch="$arch" "${repos[@]}" \
  --qf '%{name}|%{evr}|%{arch}|%{reponame}\n' "${names[@]}" 2>/dev/null | sort -u
```

Names it cannot resolve are packages Fedora does not have under that name. Arch alternatives were then tried by provided file (`--whatprovides /usr/bin/lua-5.1`, `/usr/lib/firmware/mrvl/sd8897_uapsta.bin.xz`, `/usr/bin/bluetoothctl`) and by COPR search (`https://copr.fedorainfracloud.org/api_3/project/search?query=<name>`). Flathub apps were checked with `https://flathub.org/api/v2/summary/<app-id>` (`.arches`). Arch sources come from `https://archlinux.org/packages/search/json/?name=<name>`, the AUR RPC, and Omarchy's repository database.
