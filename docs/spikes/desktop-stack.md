# Desktop stack research: Noctalia, Noctalia Greeter, Vicinae, Ghostty, Luciole, quickshell on Fedora 45

> [!NOTE]
> The owner kept Noctalia, Vicinae and Ghostty after the trial on the XPS (2026-12-07). They are kiln's desktop; [differences-from-omarchy.md](../differences-from-omarchy.md#the-desktop-shell) describes what they replace. The research below is as written before the trial.

Researched 2026-12-06 for kiln (Fedora 45 bootc, sealed composefs, SELinux enforcing, x86_64). Sources are linked per claim. "Unverified" marks anything not confirmed from source, packaging metadata, or upstream docs.

This is desk research for kiln#120: nothing here has run on kiln yet. It decides what a trial dev image would contain, and the trial on the XPS decides whether any of it replaces Omarchy's own shell. Today kiln's desktop is Omarchy 4's Quickshell shell, which already provides the bar, notifications, the polkit agent and an `ext-session-lock` lock screen that locks before sleep through a sleep-delay inhibitor ([architecture](../architecture.md#authentication)).

## The finding that changes the plan

**Noctalia v5 is no longer a quickshell/Qt program.** v5 is a native C++23 rewrite on Wayland + OpenGL ES, built with Meson, with "no Qt or GTK dependency" ([README](https://github.com/noctalia-dev/noctalia#readme), [PACKAGING.md](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#dependencies)). The quickshell-based shell is v4, now "legacy" (last tag v4.7.7, 2026-05-13), and it needs Noctalia's quickshell fork `noctalia-qs`, not upstream quickshell ([installation docs, "Already using v4?"](https://docs.noctalia.dev/noctalia/getting-started/installation/), [Terra noctalia-legacy.spec](https://github.com/terrapkg/packages/blob/frawhide/anda/desktops/noctalia/legacy/noctalia-legacy.spec)). The repo moved from `noctalia-dev/noctalia-shell` to `noctalia-dev/noctalia`. kiln needs quickshell only for Omarchy's shell (`bin/kiln-reproduce` checks `quickshell -n -p /usr/share/omarchy/shell`), so moving to Noctalia v5 lets kiln **drop quickshell**.

## Summary

| Component | Upstream version (date) | Licence | Fedora 45 source | Build system / key deps |
|---|---|---|---|---|
| Noctalia (shell) | 5.6.0 (2026-11-20) | MIT (+ vendored Apache-2.0/BSD/etc.) | **Official Fedora package** `noctalia` 5.6.0-1.fc45, stable in F45 updates. `noctalia-git` in COPR `lionheartp/Hyprland` | Meson, C++23, no Qt; sdbus-c++, wireplumber-0.5, polkit-agent-1, pam, libsecret, libsodium |
| Noctalia Greeter | 1.7.2 (2026-12-02) | MIT (+ Wuffs Apache-2.0 OR MIT) | Not in Fedora. **Terra** `noctalia-greeter` 1.7.2; `noctalia-greeter-git` in `lionheartp/Hyprland` | Meson, C++20 + C; **wlroots 0.20** (F45 has 0.20.2), greetd (F45 has 0.10.3) |
| Vicinae | 0.31.0 (2026-11-30) | GPL-3.0 | Not in Fedora. COPR **`quadratech188/vicinae`** 0.31.0 (f45/rawhide x86_64, 2026-11-30); Terra 0.31.0 | CMake, Qt ≥ 6.9 (F45: 6.11.2), qtkeychain, LayerShellQt, glaze + numen (COPR ships both) |
| Ghostty | 1.4.0 (2026-10-27) | MIT | Not in Fedora. COPR **`scottames/ghostty`** (named by Ghostty's docs) 1.4.0-2 for f44/f45 (rawhide chroot exists but the latest build skipped it); `pgdev/ghostty` 1.4.0 f45 x86_64 | Zig **0.17** required (F45 ships zig 0.16.0); GTK ≥ 4.18, libadwaita ≥ 1.7 |
| Luciole | 1.0.0 (2026-12-03) | MIT | Not in Fedora. Terra `luciole` 1.0.0 and `luciole-nightly`; `luciole-git` in `lionheartp/Hyprland` and `lemmy/favorites` | Meson, C++23, no Qt/GTK; gdk-pixbuf (Glycin recommended), libarchive, GVfs at runtime |
| quickshell | 0.3.2 (2026-10-08) | LGPL-3.0 | Fedora: stale `0.2.1^git20260209.dacfa9d`. `lionheartp/Hyprland`: `0.3.2-6.git.20261022` | CMake, Qt ≥ 6.6, uses private Qt APIs (rebuild per Qt release). **Not needed by Noctalia v5** |
| Hyprland (context) | 0.57.2 (2026-11-09) | BSD-3-Clause | **Retired from Fedora** (dist-git last branch f43). `lionheartp/Hyprland` 0.57.2-3 (2026-12-05) for f44/f45/rawhide | Lua config since 0.55 |

## Noctalia (shell)

**Version and repository.** v5.6.0, released 2026-11-20 ([releases](https://github.com/noctalia-dev/noctalia/releases)). Repo: <https://github.com/noctalia-dev/noctalia>. Licence MIT ([LICENSE](https://github.com/noctalia-dev/noctalia/blob/main/LICENSE)). Fedora's spec lists the full licence as `Apache-2.0 AND MIT AND BSD-3-Clause AND HPND-sell-variant AND LGPL-2.1-or-later` for vendored code and protocols ([Fedora noctalia.spec](https://src.fedoraproject.org/rpms/noctalia/blob/f45/f/noctalia.spec)). Upstream maintains only the latest version ([PACKAGING.md, Maintenance Policy](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#maintenance-policy)).

**Getting it on Fedora 45.**
- **Official Fedora package**: "Noctalia is available from the default repos for Fedora 44 and up" ([installation docs](https://docs.noctalia.dev/noctalia/getting-started/installation/#fedora)). Bodhi shows `noctalia-5.6.0-1.fc45` stable, submitted 2026-11-20 ([Bodhi](https://bodhi.fedoraproject.org/updates/?packages=noctalia)). The base F45 repo holds 5.2.1, so `updates` must be enabled to get 5.6.0 ([mdapi f45](https://mdapi.fedoraproject.org/f45/srcpkg/noctalia)).
- **Git snapshots**: `noctalia-git` 5.6.0^29.6025fe6 in COPR `lionheartp/Hyprland`, built 2026-12-06 for fedora-44/45/rawhide x86_64 and aarch64 ([COPR](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/)). kiln already enables this COPR (`Containerfile:152`).
- **Fedora's spec**: builds bundled `fzy`, `luau` 0.742, `material-color-utilities`, `wuffs`. It requires `pipewire` ("will segfault at startup if it cannot connect to the pipewire daemon"), `git-core`, and `sound-theme-freedesktop`. It recommends `upower`, `power-profiles-daemon`, `ddcutil`, `(oo7-daemon or gnome-keyring or kf6-kwallet)`, and libheif. It `Provides: PolicyKit-authentication-agent`. It uses the default PAM service `login` ([Fedora noctalia.spec](https://src.fedoraproject.org/rpms/noctalia/blob/f45/f/noctalia.spec)).

**From-source build needs.** Meson + Ninja, C++23 (GCC 13+). Fedora BuildRequires are listed in [BUILDING.md](https://github.com/noctalia-dev/noctalia/blob/main/BUILDING.md#fedora). Two gotchas: stb must provide `stb_image_resize2.h`, and WirePlumber must be 0.5. Don't enable `-Dnative_optimizations` ([PACKAGING.md](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#build)). The installed layout is `/usr/bin/noctalia`, `/usr/libexec/noctalia/noctalia-pam-helper` and `/usr/share/noctalia/assets/`. Both the assets tree and the helper are required at runtime ([PACKAGING.md](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#installed-layout)).

**Runtime dependencies that matter.** These are the PipeWire daemon with WirePlumber 0.5, PAM, fonts, and `git` (for plugins). A Secret Service provider is optional but needed to persist encrypted state such as clipboard history. upower, power-profiles-daemon, ddcutil and libheif are optional (HEIC also needs RPM Fusion's `libheif-freeworld`) ([PACKAGING.md, Runtime](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#runtime)). There is no quickshell or Qt dependency.

**Lock screen.**
- It uses **`ext-session-lock-v1`**: `ext_session_lock_manager_v1_lock(...)` in [`src/shell/lockscreen/lock_screen.cpp`](https://github.com/noctalia-dev/noctalia/blob/main/src/shell/lockscreen/lock_screen.cpp).
- PAM runs in a separate `noctalia-pam-helper` that links only libpam. It authenticates against service `login` by default; change it with `-Dpam_service=` and ship a matching `/etc/pam.d/<service>` ([PACKAGING.md](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#build)).
- Config lives under `[lockscreen]`: `enabled`, `lock_before_suspend = true`, `grace_period_seconds = 0`, `fingerprint = true`, `allow_empty_password = false`, and others ([lockscreen docs](https://docs.noctalia.dev/noctalia/lockscreen/)).
- **Lock before sleep**: `lock_before_suspend = true` (the default) locks on logind `PrepareForSleep`. "you don't need a separate idle daemon to lock before sleep". External sleep waits for the lock, bounded by logind `InhibitDelayMaxSec` (5 s by default) ([lockscreen docs](https://docs.noctalia.dev/noctalia/lockscreen/#suspend-and-sleep)). The source also handles the logind session `Lock`/`Unlock` signals (so `loginctl lock-session` works), takes a sleep-delay inhibitor, and calls `SetLockedHint` ([`src/dbus/logind/logind_service.cpp`](https://github.com/noctalia-dev/noctalia/blob/main/src/dbus/logind/logind_service.cpp)).
- **Fingerprint caveat**: with `pam_fprintd` in the `login` stack, password unlock can take about 30 s. The upstream advice is to remove fprintd from the PAM stack and enable Noctalia's own fingerprint option ([issue #2902](https://github.com/noctalia-dev/noctalia/issues/2902)).

**Idle (replaces hypridle).** There are native behaviors under `[idle.behavior.*]`, with actions `lock`, `screen_off`, `suspend`, `lock_and_suspend` and `command`. They are built on `ext_idle_notifier_v1`, respect idle inhibitors and `org.freedesktop.ScreenSaver` D-Bus inhibits, and the built-in lock and screen-off behaviors are **disabled by default** ([idle docs](https://docs.noctalia.dev/noctalia/services/idle/)).

**Polkit agent.** It is **off by default**. Enable it with `[shell] polkit_agent = true`, which registers on `org.freedesktop.PolicyKit1`. Keep it off if another agent such as hyprpolkitagent runs ([general settings](https://docs.noctalia.dev/noctalia/configuration/general/)). Daemon mode starts the agent asynchronously after the UI is up ([running the shell](https://docs.noctalia.dev/noctalia/getting-started/running-the-shell/)).

**Notification daemon.** It is **on by default**: `[notification] enable_daemon = true` claims `org.freedesktop.Notifications` ([notifications docs](https://docs.noctalia.dev/noctalia/services/notifications/)). On non-Plasma sessions it also registers `org.kde.StatusNotifierWatcher`. "Do not run it alongside another notification daemon or StatusNotifier host (mako, dunst, swaync, waybar-as-host, ...)" ([PACKAGING.md, Session conflicts](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#session-conflicts)). Unverified inference: if mako stays installed, its D-Bus activation file could race Noctalia for the name at login, so remove mako from the image rather than just not starting it.

**Configuration.**
- TOML with hot reload. Every `*.toml` in `~/.config/noctalia/` is merged alphabetically; `[include]` is supported.
- GUI changes are written to `~/.local/state/noctalia/settings.toml`, which overrides the hand-written files.
- **System defaults** go in `/etc/xdg/noctalia/*.toml` (each `$XDG_CONFIG_DIRS/noctalia/`), load before the user's config, and use the same format ([configuration docs](https://docs.noctalia.dev/noctalia/configuration/), [PACKAGING.md, Distribution defaults](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md#distribution-defaults)). This is the hook for kiln's image-level defaults. On bootc `/etc` is mutable and merged, so `/usr/share`-only shipping would need `XDG_CONFIG_DIRS` to include a `/usr` path (unverified that Noctalia reads anything beyond `$XDG_CONFIG_DIRS`).
- The full default config is [`example.toml`](https://github.com/noctalia-dev/noctalia/blob/main/example.toml).

**Launching on Hyprland.** The upstream docs use Hyprland Lua: `hl.on("hyprland.start", function() hl.exec_cmd("noctalia") end)`. They also give binds via `noctalia msg ...` (for example `panel-toggle launcher`, `panel-toggle control-center`, `volume-up`, `brightness-up`), a layer rule that disables Hyprland layer animations for `^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$`, and `hl.permission("^/usr/bin/noctalia$", "screencopy", "allow")` when `ecosystem.enforce_permissions` is on ([Hyprland docs](https://docs.noctalia.dev/noctalia/compositor-settings/hyprland/)). `noctalia --daemon` returns after init. An experimental `Type=notify` user unit ships in `share/noctalia/assets/noctalia.service`. For Hyprland it is supported **only under uwsm** ([systemd service docs](https://docs.noctalia.dev/noctalia/compositor-settings/systemd-service/)).

**Overlap with Vicinae.** Noctalia ships its own launcher (with a libqalculate calculator), clipboard history encrypted at rest through a Secret Service key, a window switcher, wallpaper and OSD ([README](https://github.com/noctalia-dev/noctalia#what-it-includes), [clipboard docs](https://docs.noctalia.dev/noctalia/desktop/clipboard/)). If Vicinae is the launcher, decide which clipboard history wins. Only one should own the clipboard keybind, and both watch the clipboard.

**Known issues.**
- Hyprland Lua: workspace clicks sometimes failed when `j/status` timed out at startup; the issue is closed ([#4890](https://github.com/noctalia-dev/noctalia/issues/4890)).
- No open SELinux issues found ([search](https://github.com/noctalia-dev/noctalia/issues?q=selinux)).
- The Nix-built lock screen fails on non-Nix PAM, which is irrelevant for an RPM ([#4133](https://github.com/noctalia-dev/noctalia/issues/4133)).

## Noctalia Greeter

**Version and repository.** v1.7.2, released 2026-12-02 ([releases](https://github.com/noctalia-dev/noctalia-greeter/releases)). Repo: <https://github.com/noctalia-dev/noctalia-greeter>. Licence MIT; with the bundled Wuffs it is `MIT AND (Apache-2.0 OR MIT)` ([PACKAGING.md](https://github.com/noctalia-dev/noctalia-greeter/blob/main/PACKAGING.md#identity)).

**Getting it on Fedora 45.**
- **Not in Fedora**: "Fedora's default repositories do not currently carry Noctalia Greeter" ([installation guide](https://github.com/noctalia-dev/noctalia-greeter/blob/main/docs/user/installation.md#fedora)).
- **Terra** (Fyra Labs, community): `noctalia-greeter` 1.7.2 ([Terra spec](https://github.com/terrapkg/packages/blob/frawhide/anda/desktops/noctalia/greeter/noctalia-greeter.spec)). The spec `Requires: greetd, wlroots >= 0.20`, rewrites the tmpfiles line to `greetd greetd` because "Fedora uses the greetd user", and runs `GREETER_USER=greetd noctalia-greeter-apply-appearance --setup-system` in `%post`. Terra's bootstrap command uses `--nogpgcheck` for `terra-release`; that matters for kiln's RPM-signature stance.
- **COPR** `lionheartp/Hyprland`: `noctalia-greeter-git` 1.7.2^3.0561e79, built 2026-12-06 for f44/f45/rawhide ([COPR](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/)).
- **From source**: Meson, C++20 (greeter) and C (compositor). It requires **wlroots 0.20** and wayland-server, plus libinput, stb resize2, libxml2, libwebp, libjxl (+threads), tomlplusplus and nlohmann_json ([PACKAGING.md, Build](https://github.com/noctalia-dev/noctalia-greeter/blob/main/PACKAGING.md#build)). Fedora 45 ships `wlroots-0.20.2` ([Bodhi](https://bodhi.fedoraproject.org/updates/?packages=wlroots&releases=F45)) and `greetd-0.10.3-12.fc45` ([Bodhi](https://bodhi.fedoraproject.org/updates/?packages=greetd)).

**How it integrates with greetd.**
- greetd runs the wrapper **`noctalia-greeter-session`**, not the greeter binary: `[default_session] command = "/usr/bin/noctalia-greeter-session"`.
- The wrapper starts the **bundled wlroots compositor `noctalia-greeter-compositor`** inside `dbus-run-session` and runs the greeter in it. It does not use Hyprland or cage ([README](https://github.com/noctalia-dev/noctalia-greeter#readme), [PACKAGING.md, greetd integration](https://github.com/noctalia-dev/noctalia-greeter/blob/main/PACKAGING.md#greetd-integration)).
- The wrapper sets `XDG_RUNTIME_DIR=/tmp/noctalia-runtime-$(id -u)` for the greeter session ([`scripts/noctalia-greeter-session`](https://github.com/noctalia-dev/noctalia-greeter/blob/main/scripts/noctalia-greeter-session)).
- State lives in `/var/lib/noctalia-greeter`: `greeter.toml` holds admin settings and `sync.toml` holds mutable state. The upstream tmpfiles line hardcodes `greeter:greeter`.
- The greeter user is resolved in this order: `GREETER_USER`, then the state-dir owner, then `/etc/greetd/config.toml`, then an account named `greeter` or `greetd` ([PACKAGING.md](https://github.com/noctalia-dev/noctalia-greeter/blob/main/PACKAGING.md#greeter-session-user-resolution)). **Fedora's greetd runs as user `greetd`**: its spec patches `config.toml` and ships `u greetd - "greetd daemon" /var/lib/greetd` ([Fedora greetd.spec](https://src.fedoraproject.org/rpms/greetd/blob/f45/f/greetd.spec), [greetd.sysusers](https://src.fedoraproject.org/rpms/greetd/blob/f45/f/greetd.sysusers)).
- Optional appearance sync from Noctalia uses `noctalia-greeter-apply-appearance` with a polkit action. Passwordless sync needs greeter ≥ 1.5.0 and is enabled with `sudo noctalia-greeter passwordless-sync enable "$USER"` ([lockscreen docs, Greeter sync](https://docs.noctalia.dev/noctalia/lockscreen/#greeter-sync)).

**PAM file.**
- The greeter authenticates through `/etc/pam.d/greetd` ([PACKAGING.md, Runtime](https://github.com/noctalia-dev/noctalia-greeter/blob/main/PACKAGING.md#runtime)).
- Fedora's greetd ships `/usr/lib/pam.d/greetd`. It uses `system-auth` and `postlogin`, `pam_selinux` close/open, and optional `pam_gnome_keyring`, `pam_kwallet5`, `pam_kwallet` and `pam_oo7`, with `auto_start` in the session phase. It also ships `/usr/lib/pam.d/greetd-greeter` (`pam_permit`, plus `pam_systemd` for the greeter session) ([greetd.pam](https://src.fedoraproject.org/rpms/greetd/blob/f45/f/greetd.pam), [greetd-greeter.pam](https://src.fedoraproject.org/rpms/greetd/blob/f45/f/greetd-greeter.pam)).
- Upstream's `setup_greetd_pam.sh` only appends `session required pam_systemd.so` if it is missing. Fedora's stack already gets it through `system-auth`, so don't run the script ([`scripts/setup_greetd_pam.sh`](https://github.com/noctalia-dev/noctalia-greeter/blob/main/scripts/setup_greetd_pam.sh)). The PAM packaging advice is "Reuse its existing PAM stack".

**`pam_fde_boot_pw`.**
- Upstream troubleshooting covers greetd `[initial_session]` autologin. Autologin skips PAM auth, so no password reaches the keyring. "install `pam_fde_boot_pw` and configure it in the session section of `/etc/pam.d/greetd`, before the keyring or wallet starts. Use `inject_for=gkr` for GNOME Keyring or `inject_for=kwallet5`". This requires the disk password to match the keyring password, and it does not help "If the disk unlocks without a password" ([troubleshooting.md](https://github.com/noctalia-dev/noctalia-greeter/blob/main/docs/user/troubleshooting.md#autologin-with-an-encrypted-disk), linking the [ArchWiki greetd section](https://wiki.archlinux.org/title/Greetd#Unlocking_keyring_on_autologin_using_the_cryptsetup_password)).
- **Not packaged in Fedora**: no dist-git match. It exists as AUR `pam-fde-boot-pw-git` with upstream on sr.ht ([AUR](https://aur.archlinux.org/packages/pam-fde-boot-pw-git)). Its exact sr.ht URL is unverified.
- Fedora ships systemd's own `pam_systemd_loadkey.so` (package `systemd-pam`, checked on the F44 host). It reads the passphrase that `systemd-cryptsetup` stores in the kernel keyring, but it sets the auth token in the **auth** phase, which greetd autologin skips ([pam_systemd_loadkey(8)](https://www.freedesktop.org/software/systemd/man/latest/pam_systemd_loadkey.html)).
- **For kiln**: when the disk unlocks through TPM2 (including the one-shot unattended-reboot key), no passphrase is ever typed, so neither module has anything to inject. Normal password login at the greeter feeds `pam_gnome_keyring`/`pam_oo7` through Fedora's stack anyway.

**Known issues.**
- On Fedora with SELinux enforcing, atomically replacing `/var/lib/noctalia-greeter/sync.toml` was denied, so the last session wasn't remembered. It was closed as not reproducible ([#136](https://github.com/noctalia-dev/noctalia-greeter/issues/136)). Unverified inference: greetd's greeter runs as `xdm_t`, since Fedora's greetd-selinux labels `/usr/bin/greetd` `xdm_exec_t` and `/var/lib/greetd` `xdm_var_lib_t` ([greetd.fc](https://src.fedoraproject.org/rpms/greetd/blob/f45/f/greetd.fc)). `/var/lib/noctalia-greeter` gets no such label, so kiln probably wants an fcontext rule (`xdm_var_lib_t`) for that path. Test with `ausearch -m avc`.
- Fedora 44 coredump at boot, fixed in [a52cffd](https://github.com/noctalia-dev/noctalia-greeter/commit/a52cffd973055807714dde7797cb58289e5517ea) ([#52](https://github.com/noctalia-dev/noctalia-greeter/issues/52)).
- Fingerprint PAM serializes with the password prompt ([troubleshooting.md](https://github.com/noctalia-dev/noctalia-greeter/blob/main/docs/user/troubleshooting.md)).
- Unverified: whether `xdm_t` may create `/tmp/noctalia-runtime-*` and run a wlroots compositor (DRM/libseat) without AVCs. GDM's greeter does similar work under `xdm_t`, but this has not been tested.

## Vicinae

**Version and repository.** v0.31.0, released 2026-11-30 ([releases](https://github.com/vicinaehq/vicinae/releases)). Repo: <https://github.com/vicinaehq/vicinae>. Licence GPL-3.0. Upstream also ships an AppImage and a generic x86_64 tarball. One report says the tarball failed on Omarchy with `libcrypto.so.4 not found` ([#2238](https://github.com/vicinaehq/vicinae/issues/2238)).

**Getting it on Fedora 45.**
- Not in Fedora. The upstream install docs list the COPR **`quadratech188/vicinae`** and Terra ([docs](https://docs.vicinae.com/install/linux)).
- `quadratech188/vicinae` has `vicinae` 0.31.0-1, built 2026-11-30 for f43/f44/f45/rawhide on x86_64 and aarch64. The same COPR builds `glaze` and `numen`, which Fedora lacks ([COPR](https://copr.fedorainfracloud.org/coprs/quadratech188/vicinae/), [spec repo](https://github.com/quadratech188/vicinae-copr)).
- The COPR spec sets **`%caps(cap_dac_override+ep) /usr/libexec/vicinae/vicinae-input-server`**. It also ships `/usr/lib/systemd/user/vicinae.service` and `/usr/lib/modules-load.d/vicinae.conf` (`uinput`), and enables `-DLOCAL_AI=ON` ([vicinae.spec](https://github.com/quadratech188/vicinae-copr/blob/main/vicinae.spec)).
- Terra's spec (0.31.0) lists `vicinae-input-server` **without `%caps`** ([Terra spec](https://github.com/terrapkg/packages/blob/frawhide/anda/system/vicinae/vicinae.spec)). Per Vicinae's docs, paste and snippets would then need a manual `setcap`.
- **From source**: CMake with `find_package(Qt6 6.9 ...)`. It needs Qt modules Quick, Svg, ShaderTools, Multimedia, GuiPrivate, WaylandClient and DBus, plus qtkeychain, LayerShellQt, KF6SyntaxHighlighting, libqalculate, protobuf, abseil and openssl. **glaze and numen are fetched at configure time unless `USE_SYSTEM_GLAZE`/`USE_SYSTEM_NUMEN`**, and there is a pinned Node runtime download option for extensions ([CMakeLists.txt](https://github.com/vicinaehq/vicinae/blob/v0.31.0/CMakeLists.txt), [src/server/CMakeLists.txt](https://github.com/vicinaehq/vicinae/blob/v0.31.0/src/server/CMakeLists.txt)). Fedora 45 base has qt6-qtbase 6.11.2, layer-shell-qt 6.8.1, qtkeychain 0.17.0, kf6-syntax-highlighting 6.30.0 and protobuf 33.5, but no glaze, numen or cmark-gfm (cmark-gfm is vendored) ([mdapi](https://mdapi.fedoraproject.org/f45/srcpkg/qt6-qtbase)).

**Clipboard history encryption on Linux.**
- It is **off by default on Linux**. `bool encryptSensitiveData = false` sits under `#ifdef Q_OS_LINUX`; it is `true` elsewhere ([config.hpp, v0.31.0](https://github.com/vicinaehq/vicinae/blob/v0.31.0/src/server/src/config/config.hpp)). The config key is `encrypt_sensitive_data` (glaze snake_case; the spelling is confirmed in [#2216](https://github.com/vicinaehq/vicinae/issues/2216)).
- When it is enabled, a random master key `vicinae-master-key` is stored through **QtKeychain**, which on Linux means Secret Service (libsecret), for example GNOME Keyring. Separate DB and clipboard keys are derived from it. Clipboard payloads use AES-256-GCM, and `vicinae.db` and `clipboard.db` become encrypted (sqlcipher is vendored) ([database-key.cpp](https://github.com/vicinaehq/vicinae/blob/v0.31.0/src/server/src/internal/db/database-key.cpp), [clipboard-encrypter.cpp](https://github.com/vicinaehq/vicinae/blob/v0.31.0/src/server/src/services/clipboard/clipboard-encrypter.cpp)).
- If the keyring is locked or missing while a DB is encrypted, the server `qFatal`s at start ("A database is encrypted but its key is missing from the keychain...").
- Disabling encryption later leaves some entries unreadable ([#2216](https://github.com/vicinaehq/vicinae/issues/2216), open).
- Without encryption, the data dir is set to mode 0700 ([server.cpp](https://github.com/vicinaehq/vicinae/blob/v0.31.0/src/server/src/server.cpp)). The capture backend on Wayland is `ext-data-control-v1` ([clipboard docs](https://docs.vicinae.com/clipboard)).

**Launch.**
- The daemon is `vicinae server`. The shipped user unit is `ExecStart=vicinae server --replace`, `PartOf=`/`WantedBy=graphical-session.target` ([extra/vicinae.service](https://github.com/vicinaehq/vicinae/blob/v0.31.0/extra/vicinae.service)).
- Hyprland Lua (0.55+): `hl.on("hyprland.start", function() hl.exec_cmd("vicinae server") end)`, or under uwsm `systemctl --user enable --now vicinae.service` instead. The keybind is `hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd("vicinae toggle"))`. The layer rules for namespace `vicinae` are `blur = true, ignore_alpha = 0` and `no_anim = true` ([Hyprland Lua quickstart](https://docs.vicinae.com/quickstart/hyprland-lua)). Deep links work, for example `vicinae vicinae://launch/clipboard/history` ([Hyprland quickstart](https://docs.vicinae.com/quickstart/hyprland)).
- Paste and snippets use `vicinae-input-server`, which writes `/dev/uinput` and reads `/dev/input/event*`. Permission comes from `setcap cap_dac_override+ep` ([snippets docs](https://docs.vicinae.com/snippets)). On Fedora, `/dev/uinput` is `crw------- root root` with no uaccess ACL (checked on the F44 host), so the file capability is required.
- **bootc/composefs note (unverified)**: the capability lives in the `security.capability` xattr set by RPM `%caps`. Confirm it survives kiln's sealed composefs build with `getcap` on the deployed image.

**Known Hyprland issues (open).**
- Paste targets the wrong window on special workspaces ([#2149](https://github.com/vicinaehq/vicinae/issues/2149)).
- Window-title changes interrupt snippet detection ([#2245](https://github.com/vicinaehq/vicinae/issues/2245)).
- The data-control helper is killed by SIGPIPE and history silently stops ([#2171](https://github.com/vicinaehq/vicinae/issues/2171)).
- No SELinux issues found ([search](https://github.com/vicinaehq/vicinae/issues?q=selinux)).

## Ghostty

**Version and repository.** 1.4.0, "released on October 27, 2026" ([release notes](https://ghostty.org/docs/install/release-notes/1-4-0)); the tag `v1.4.0` was committed 2026-10-27. Repo: <https://github.com/ghostty-org/ghostty>; GitHub Releases holds only `tip`. Licence MIT. Source tarballs are at `https://release.files.ghostty.org/VERSION/ghostty-VERSION.tar.gz` and are minisign-signed with key `RWQlAjJC23149WL2sEpT/l0QKy7hMIFhYdQOFy0Z7z7PbneUgvlsnYcV` ([PACKAGING.md @ v1.4.0](https://github.com/ghostty-org/ghostty/blob/v1.4.0/PACKAGING.md)).

**Getting it on Fedora 45.**
- Not an official Fedora package. Ghostty's docs list COPR **`scottames/ghostty`** and Terra, explicitly as community binaries ([install docs](https://ghostty.org/docs/install/binary)).
- `scottames/ghostty`: 1.4.0-2, built 2026-11-08, for fedora-44/45 x86_64 and aarch64. The project has rawhide chroots, but this build did not target them ([COPR](https://copr.fedorainfracloud.org/coprs/scottames/ghostty/)).
- `pgdev/ghostty`: 1.4.0-1 succeeded on fedora-45-x86_64 (build 11307243, 2026-11-11; its f45-aarch64 build was retried separately). It also builds `libghostty-vt` ([COPR](https://copr.fedorainfracloud.org/coprs/pgdev/ghostty/)).
- Terra's `ghostty.spec` on `frawhide` currently reads `Version: t.1.0.0` with `BuildRequires: zig0.15`, which looks like a broken bot bump ([Terra spec](https://github.com/terrapkg/packages/blob/frawhide/anda/devs/ghostty/stable/ghostty.spec)). It is unverified what Terra actually serves for F45.

**From-source build needs.**
- `build.zig.zon` has `.minimum_zig_version = "0.17.0"`, and `requireZig` demands the same major.minor with patch ≥ required. That means **Zig 0.17.x exactly** ([src/build/zig.zig @ v1.4.0](https://github.com/ghostty-org/ghostty/blob/v1.4.0/src/build/zig.zig)). Zig 0.17.0 was released 2026-10-01 and 0.17.1 on 2026-11-02 ([ziglang index](https://ziglang.org/download/index.json)).
- **Fedora 45 ships zig 0.16.0** ([mdapi](https://mdapi.fedoraproject.org/f45/srcpkg/zig)). The pgdev COPR build log shows the spec detecting 0.16 and **downloading Zig 0.17.0 upstream during the build** ([builder-live.log](https://download.copr.fedorainfracloud.org/results/pgdev/ghostty/fedora-45-x86_64/11307243-ghostty/builder-live.log.gz)). For a kiln in-tree build, Zig 0.17 has to come from somewhere, such as the upstream tarball or mise.
- The offline build fetches deps with `nix/build-support/fetch-zig-cache.sh`, then runs `zig build --prefix /usr --system <cache>/p -Doptimize=ReleaseFast -Dcpu=baseline` ([PACKAGING.md](https://github.com/ghostty-org/ghostty/blob/v1.4.0/PACKAGING.md)).
- GTK ≥ 4.18 and libadwaita ≥ 1.7 are required. The build links system EGL, and system gtk4-layer-shell must be ≥ 1.0.4. A new `-Dinstalled-exe-path` option exists ([release notes](https://ghostty.org/docs/install/release-notes/1-4-0)).
- BuildRequires seen in the F45 COPR build: blueprint-compiler 0.22.2, gtk4-devel 4.24.1, libadwaita-devel 1.10.0, gtk4-layer-shell-devel 1.3.0, glslang-devel, oniguruma-devel, simdutf-devel, harfbuzz, freetype, fontconfig, libpng, bzip2, zlib-ng-compat, wayland(-protocols)-devel, pandoc-cli and gettext (same log).

**Hyprland notes.** 1.4 global keybinds use the `vicinae-hotkey-v1` Wayland protocol "when the compositor supports it (e.g. Hyprland 0.56+)" and otherwise fall back to the portal ([release notes](https://ghostty.org/docs/install/release-notes/1-4-0); confirmed in [`src/apprt/gtk/winproto/wayland.zig`](https://github.com/ghostty-org/ghostty/blob/v1.4.0/src/apprt/gtk/winproto/wayland.zig)). Blur uses `ext-background-effect-v1`. No SELinux issues were found. Unverified: anything Ghostty-specific under SELinux.

## Luciole (file manager)

**Version and repository.** 1.0.0, released 2026-12-03 ([releases](https://github.com/noctalia-dev/luciole/releases)). Repo: <https://github.com/noctalia-dev/luciole>. Licence MIT ([README](https://github.com/noctalia-dev/luciole#license)).

**Getting it on Fedora 45.**
- Not in Fedora. Upstream docs list Terra `luciole-nightly` and COPR `lemmy/favorites` (`luciole-git`) ([installation.md](https://github.com/noctalia-dev/luciole/blob/main/docs/user/installation.md#fedora)).
- Terra also has a stable `luciole` 1.0.0 ([Terra spec](https://github.com/terrapkg/packages/blob/frawhide/anda/desktops/noctalia/luciole/luciole.spec)).
- `lionheartp/Hyprland` has `luciole-git` 1.0.0^3.07b0013, built 2026-12-06 for f44/f45/rawhide ([COPR](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/)).

**Build and runtime.**
- Build: Meson ≥ 1.1, C++23 (`std::print`, `std::expected`), wayland-protocols ≥ 1.49, GLib/GIO ≥ 2.76, gdk-pixbuf ≥ 2.42 (Glycin-enabled 2.44+ recommended), libarchive, liblzma, libacl, tomlplusplus ≥ 3.4, nlohmann_json and stb resize2. There is no Qt or GTK widget dependency; it uses a static copy of Noctalia's UI library.
- Runtime: shared-mime-info, gsettings-desktop-schemas + dconf, and GVfs (Trash, network shares, UDisks). Optional: ffmpeg/ffmpegthumbnailer, poppler-utils, bubblewrap for thumbnailers, 7zz, and `xdg-terminal-exec` ([PACKAGING.md](https://github.com/noctalia-dev/luciole/blob/main/PACKAGING.md)).
- It can serve as the xdg-desktop-portal FileChooser: set `org.freedesktop.impl.portal.FileChooser=luciole;gtk` in the portals config ([file-picker.md](https://github.com/noctalia-dev/luciole/blob/main/docs/user/file-picker.md)).
- It is a brand-new 1.0. No SELinux or Fedora issues were found, and none were tested (unverified).

## quickshell

**Version and repository.** 0.3.2, released 2026-10-08 ([GitHub mirror releases](https://github.com/quickshell-mirror/quickshell/releases)). Upstream is <https://git.outfoxxed.me/quickshell/quickshell> (homepage <https://quickshell.org>). Licence LGPL-3.0.

**Fedora.** Fedora's package is stale at `0.2.1^git20260209.dacfa9d` for f44, f45 and rawhide ([mdapi](https://mdapi.fedoraproject.org/f45/srcpkg/quickshell); also recorded in kiln `docs/upstream-issues.md`). `lionheartp/Hyprland` has `0.3.2-6.git.20261022.9b0f339`, built 2026-10-26 for f44/f45/rawhide.

**Build.** CMake with `QT_MIN_VERSION 6.6.0`. It uses private Qt APIs and "**MUST** be rebuilt against each Qt release" ([BUILD.md @ v0.3.2](https://github.com/quickshell-mirror/quickshell/blob/v0.3.2/BUILD.md)). The crash handler needs `cpptrace` unless built with `-DCRASH_HANDLER=OFF` (kiln `docs/upstream-issues.md`).

**Relevance.** Noctalia v5 does not use it. Noctalia v4 ("legacy") required Noctalia's fork `noctalia-qs` (v0.0.12, 2026-03-31, LGPL-3.0; [repo](https://github.com/noctalia-dev/noctalia-qs)). Keep quickshell only while Omarchy's shell stays in the image.

## Hyprland on Fedora 45, and the Lua config

- **Hyprland is retired from Fedora.** `rpms/hyprland` has branches only up to f43 and `dead.package` on rawhide: "Retired: Fails to install: https://pagure.io/releng/issue/12969" ([dist-git](https://src.fedoraproject.org/rpms/hyprland/blob/rawhide/f/dead.package)).
- **solopasha/hyprland is effectively dead.** It has only a `fedora-rawhide-x86_64` chroot, and its last `hyprland` build is 0.49.0-7 from 2025-10-05 ([COPR](https://copr.fedorainfracloud.org/coprs/solopasha/hyprland/)).
- **lionheartp/Hyprland** describes itself as "forked from solopasha/hyprland" with "additional ones for noctalia-shell". It has chroots for fedora-44/45/rawhide on x86_64 and aarch64. Latest builds: hyprland 0.57.2-3 (2026-12-05), hyprlock 0.9.7-3, hypridle 0.1.8-1, uwsm 0.27.2-1, xdg-desktop-portal-hyprland 1.5.0-3, quickshell 0.3.2, noctalia-git, noctalia-greeter-git, luciole-git and `noctalia-hyprland-meta` ([COPR](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/)). Upstream Hyprland's latest release is 0.57.2 (2026-11-09) ([releases](https://github.com/hyprwm/Hyprland/releases)).
- **Lua config.** Hyprland 0.55 (2026-05-09) made `~/.config/hypr/hyprland.lua` primary. It falls back to `hyprland.conf` only when no Lua file exists, and the choice is made once at startup. hyprlang is deprecated, with support planned for "1 - 2 releases starting from 0.55" ([Hyprland news](https://hypr.land/news/26_lua/), [wiki](https://wiki.hypr.land/Configuring/Start/)). 0.57.0 added "config: add deprecation notices" ([v0.57.0 notes](https://github.com/hyprwm/Hyprland/releases/tag/v0.57.0)). Noctalia's and Vicinae's docs both document Hyprland setup in Lua (`hl.on`, `hl.bind`, `hl.layer_rule`, `hl.permission`), so their snippets drop straight into Omarchy-4-style `hyprland.lua`.

## Things not verified

- What Terra actually serves for `ghostty` on F45; its spec on `frawhide` looks broken.
- SELinux behaviour of `noctalia-greeter-compositor`/`noctalia-greeter` under Fedora's `xdm_t`, both writes to `/var/lib/noctalia-greeter` and the `/tmp/noctalia-runtime-*` runtime dir. Only issue #136 exists, closed as not reproducible.
- Whether the RPM `%caps` xattr on `vicinae-input-server` survives kiln's sealed composefs image.
- Whether Noctalia reads config defaults from anywhere beyond `$XDG_CONFIG_DIRS/noctalia/`, which matters for shipping defaults under `/usr` on bootc.
- The exact upstream URL and Fedora availability of `pam_fde_boot_pw`; only the AUR package is confirmed.
