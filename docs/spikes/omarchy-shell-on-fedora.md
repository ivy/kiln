# Omarchy's shell on Fedora 44

**Verdict: viable with patches.** Omarchy v4.0.4's Quickshell shell runs on Fedora 44 under Hyprland 0.56.2: the bar, menu, notifications and OSD all render as Omarchy's own. Fedora's `quickshell` package is a February 2026 snapshot that is too old for two things the shell relies on, so kiln has to ship a newer quickshell (0.3.2, built from Fedora's own spec with the version bumped); see [quickshell](#quickshell). Everything else the shell failed on is a service kiln does not run yet, not a Fedora limitation.

Tested 2026-10-17 on the kiln VM (Parallels, aarch64, virgl, Fedora 44 base-atomic with omadora's session), with Omarchy at `c668141e9c42b13c80c9ca4ea108e11708c5e8a5` (tag v4.0.4) extracted to `~/omarchy-spike`.

## What was run

```bash
rpm-ostree install --apply-live quickshell foot     # quickshell-0.2.1^git20260209.dacfa9d-5.fc44
systemctl --user stop waybar mako hyprpaper omadora-polkitagent
systemd-run --user --unit omarchy-spike-shell \
  --setenv OMARCHY_PATH=$HOME/omarchy-spike \
  --setenv PATH=$HOME/omarchy-spike/bin:/usr/local/bin:/usr/bin \
  --setenv QS_DISABLE_FILE_WATCHER=1 --setenv QS_NO_RELOAD_POPUP=1 \
  quickshell -n -p $HOME/omarchy-spike/shell
```

That is what `bin/omarchy-launch-shell` runs, minus its relaunch loop and `systemd-cat`. The shell came up in under a second and stayed up.

## What works

| Check | Result |
|---|---|
| Bar | `omarchy-bar` layer, 876×26 at the top: workspaces, clock, weather, indicators, tray, audio, monitor, power. ![bar](omarchy-shell-on-fedora/bar.png) |
| Notifications | `notify-send` raises an `omarchy-notifications` layer, styled as Omarchy's. ![notification](omarchy-shell-on-fedora/notification.png) |
| Menu | `omarchy-menu` (Super+Space in Omarchy's bindings) opens the `omarchy-menu` layer with the root menu from `default/omarchy/omarchy-menu.jsonc`: Apps, Learn, Trigger, Style, Setup, Install, Remove, Update, About, System. ![menu](omarchy-shell-on-fedora/menu.png) |
| OSD | `omarchy-osd -i brightness -p 50` raises the `omarchy-osd` layer. ![osd](omarchy-shell-on-fedora/osd.png) |
| IPC | `omarchy-shell shell ping` answers `ok`; `listPlugins` returns all 37 plugins, 31 enabled. |
| Renderer | Qt Quick on virgl (OpenGL ES 3.0): no rendering errors in the log. |

## What failed, and why

| Failure | Cause | Who fixes it |
|---|---|---|
| `service plugin load failed for omarchy.background: Cannot assign to non-existent property "updatesEnabled"` | quickshell gained `updatesEnabled` in commit `2cf57f4` (2026-02-22); Fedora's package is the `dacfa9d` snapshot of 2026-02-09. | kiln ships quickshell 0.3.2. |
| `omarchy-shell is not running` from every `omarchy-*` script, while `qs list` shows the instance with `Display connection: unk,` | `qs ipc` filters instances by display connection, computed from `QT_QPA_PLATFORM` first (`src/launch/command.cpp`, `getDisplayConnection`). The session exports `QT_QPA_PLATFORM=wayland;xcb`, which the snapshot classifies as `unk`; a client without that variable computes `wayland,wayland-1` and never matches. Fixed upstream by `18075d1` (2026-04-19, "ignore QT_QPA_PLATFORM in display check"). Workaround that proved it: run the client with the same `QT_QPA_PLATFORM`, or `qs ipc --any-display`. | kiln ships quickshell 0.3.2. |
| `quickshell.network: Network will not work. Could not find an available backend.` and `ConnectionFailReason is not defined` in the network panel | `Quickshell.Networking` talks to NetworkManager; the VM runs omadora's iwd + systemd-networkd. | The system-setup node restores NetworkManager, as Omarchy has it. |
| `Failed to create DBusObjectManagerInterface for "org.bluez"` | No bluetoothd on the VM. | The system-setup node enables bluetooth. |
| `Could not load icon "input-keyboard-symbolic"` | The Yaru icon theme on the VM lacks that symbolic icon; Omarchy installs `yaru-icon-theme` plus `gnome-themes-extra`. Cosmetic. | Package map; verify once Omarchy's full font and icon set is installed. |
| `Failed to register with host portal ... App info not found for 'org.quickshell'` | No `org.quickshell.desktop` for the portal to match. Harmless; also present on Arch. | Nobody. |

## Dependencies

Every QML module the shell imports resolves on Fedora 44 with `quickshell`, `qt6-qtdeclarative` and `qt6-qtsvg` installed:

- Quickshell: `Quickshell`, `Quickshell.Io`, `Quickshell.Wayland`, `Quickshell.Hyprland`, `Quickshell.Networking`, `Quickshell.Bluetooth`, `Quickshell.Services.{Pipewire,UPower,Mpris,SystemTray,Polkit,Pam,Notifications}`: all built into Fedora's package (`/usr/lib64/qt6/qml/Quickshell/`).
- Qt: `QtQuick`, `QtQuick.Controls`, `QtQuick.Layouts`, `QtQuick.Shapes`, `QtQuick.Effects`, `QtQuick.Window`, `QtQml.Models`: all in `qt6-qtdeclarative`.

Fedora's package provides both `/usr/bin/quickshell` and `/usr/bin/qs`, which Omarchy's scripts call.

External commands the shell runs are Omarchy's own `omarchy-*` scripts (62 of them, under `bin/`), which in turn need the packages in the package map; the spike had `bin/` on `PATH` and the scripts that back the bar, menu, notifications and OSD worked unchanged.

## Quickshell

Fedora 44 and rawhide both carry `0.2.1^git20260209.dacfa9d`. Arch, which Omarchy v4.0.4 was built against, carried 0.3.0 through 0.3.1 in September 2026 and 0.3.2 since 2026-10-08. The shell needs at least `2cf57f4` (2026-02-22) for `updatesEnabled` and `18075d1` (2026-04-19) for IPC under `QT_QPA_PLATFORM=wayland;xcb`; 0.3.0 contains both.

kiln builds 0.3.2 from Fedora's spec with three changes: the `commit` globals removed so `Source` resolves to the `v0.3.2` tag archive, `Version: 0.3.2`, and `-DCRASH_HANDLER=OFF` on the `%cmake` line because 0.3.x's crash handler needs `cpptrace`, which Fedora packages only in rawhide (1.0.4). Fedora's spec already disables the previous crash reporter (`%bcond breakpad 0`), so this keeps the same shape. The spec and build script are the package node's starting point.

The build ran natively on the VM in a `registry.fedoraproject.org/fedora:44` container (`rpmbuild -bb` after `dnf builddep`), about five minutes on four cores, and produced `quickshell-0.3.2-1.kiln.fc44.aarch64.rpm` (1.7 MB). Installed with `rpm-ostree uninstall quickshell --install <rpm>` and a reboot (a live replacement of a layered package is refused), the shell came up with the background plugin loaded (`omarchy-background` layer present, below) and `omarchy-shell shell ping` answering `ok` from a plain environment. ![background](omarchy-shell-on-fedora/background.png)

## Not tested

- The lock plugin (`omarchy.lock`, `Quickshell.Services.Pam`): locking the spike VM has no safe unlock from the console script, and the VM's install policy masks idle locking anyway. Test on the laptop image.
- Polkit, the dock, the clipboard manager and the image picker: they need packages the package map has not installed yet.
- Hardware acceleration beyond what the VM offers: there is no Vulkan on virgl, and Qt Quick's GLES path was enough.
