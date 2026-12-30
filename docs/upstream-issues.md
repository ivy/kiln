# Upstream and distro issues

Bugs and gaps in other people's software that kiln has to work around. Each entry says where the problem is, how kiln hit it, how kiln works around it, and what a fix upstream would look like, so any of them can be turned into a report or a patch later. Entries stay until the fix has shipped where kiln consumes it.

## Fedora: `quickshell` is an eight-month-old snapshot

Fedora 44 and rawhide both carry `quickshell-0.2.1^git20260209.dacfa9d` (dist-git branches `f44`, `f45`, `rawhide`, all at that commit), while upstream released 0.3.0, 0.3.1 and 0.3.2 by 2026-10-08. Omarchy v4.0.4's shell needs `updatesEnabled` (upstream `2cf57f4`, 2026-02-22) and the IPC display-check fix (`18075d1`, 2026-04-19), so Fedora's package cannot run it: the background plugin fails to load and every `omarchy-*` script reports the shell as not running.

Workaround: kiln builds 0.3.2 from Fedora's own spec with the version bumped and the crash handler off; see `docs/spikes/omarchy-shell-on-fedora.md`.

Upstream fix: a version bump in Fedora dist-git. The blocker is probably the next entry, since 0.3.x's crash handler wants `cpptrace`.

## Fedora: no `cpptrace` outside rawhide

quickshell 0.3.x's crash handler (`src/crash/CMakeLists.txt`) does `find_package(cpptrace REQUIRED)` unless built with `-DCRASH_HANDLER=OFF`. Fedora packages `cpptrace` 1.0.4 in rawhide only; `f44` has none.

Workaround: `-DCRASH_HANDLER=OFF`. Fedora's spec already disabled the previous crash reporter (`%bcond breakpad 0`), so nothing is lost relative to the distro package.

Upstream fix: a `cpptrace` branch for f44/f45 in Fedora, or the quickshell spec keeps the handler off.

## quickshell (≤ `dacfa9d`): IPC cannot find an instance when `QT_QPA_PLATFORM` lists two platforms

`qs ipc` matches running instances by display connection, and `getDisplayConnection()` in `src/launch/command.cpp` returns `unk,<platformName>` whenever `QT_QPA_PLATFORM` is set to anything but exactly `wayland` or `xcb`. uwsm-started sessions commonly export `QT_QPA_PLATFORM=wayland;xcb`, so the shell registers as `unk,` and a client started without that variable computes `wayland,wayland-1`: "No running instances", while `qs list` shows the instance. Fixed upstream in `18075d1` (2026-04-19). Only Fedora's snapshot is affected.

Workaround until 0.3.2 is in the image: `qs ipc --any-display`, or run the client with the shell's `QT_QPA_PLATFORM`.

## BlueBuild: any change under `files/` rebuilds every module, packages included

The Containerfile `bluebuild generate` writes (v0.9.37) runs every module with `--mount=type=bind,from=stage-files,src=/files,…`, and the `stage-files` stage is `COPY ./files /files`. Editing any file under `files/`, a script the last module runs included, changes that stage, so podman's cache misses for the `dnf` module too and the whole package install runs again. For kiln that is about 30 minutes under qemu for an arm64 build, per edit to a first-boot script.

Workaround: iterate on scripts in a container started from the last cached layer before the script module (`podman images -a --filter dangling=true`), then rebuild once.

Upstream fix: mount `stage-files` only into the modules that read it (`files`, `script`), or let a recipe split its files per module.

## Anaconda: `ostreecontainer` installs leave `/` in fstab, and `systemd-remount-fs` fails every boot

An unattended kickstart install (`install/parallels.ks`: `autopart --type=btrfs`, `ostreecontainer --transport=oci`) writes `UUID=… / btrfs subvol=root,compress=zstd:1,ro 0 0` to `/etc/fstab`. On the deployed system the root is composefs mounted from the kernel command line, and `systemd-remount-fs.service` fails with `mount: /: fsconfig() failed: overlay: No changes allowed in reconfigure`. Harmless but it is a failed unit on every boot. Seen with Fedora 44's netinst (`Fedora-Everything-netinst-aarch64-44-1.7.iso`) installing `quay.io/fedora-ostree-desktops/base-atomic:44`.

Workaround: the kickstart's `%post` deletes the root line from fstab.

Upstream fix: Anaconda should omit the root entry (or write it with `x-initrd.mount`-style handling) for ostree/bootc payloads; worth checking whether a newer Anaconda or bootc-image-builder already does.

## Anaconda: a text-mode `ostreecontainer` install sets `multi-user.target` over the image's default

The kiln image sets `graphical.target` at build time (`systemctl set-default` in `files/scripts/omadora.sh`), but after an unattended text-mode kickstart install `systemctl get-default` reports `multi-user.target`: Anaconda writes `/etc/systemd/system/default.target` from its own idea of the install (text mode, no `xconfig --startxonboot`), and `/etc` wins over the image. uwsm then refuses to start a compositor ("System has not reached graphical.target"). Seen with the Fedora 44 aarch64 netinst.

Workaround: the kickstart's `%post` runs `systemctl set-default graphical.target`.

Upstream fix: for container payloads Anaconda should leave the image's default target alone unless the kickstart asks for one.

## BlueBuild CLI: a build context generated under one podman container cannot be bound into the next

`bluebuild generate` run from the `ghcr.io/blue-build/cli` container with the checkout bound `:Z` relabels the checkout with that container's private MLS categories, and the `podman build` that follows fails at `RUN --mount=type=bind,src=.bluebuild-scripts_…` with `Permission denied` on `/scripts/pre_build.sh`. Binding with `:z` (shared label) instead works; `bin/kiln-build` does that.

Upstream fix: BlueBuild's docs for running the CLI from its container on an SELinux host should say `:z`, or the CLI should relabel its generated scripts.

## Linux 7.3: a multi-threaded program's executable stays write-denied for a moment after it exits

In a Fedora 45 build container on a 7.3.6 host kernel, `hyprland-preview-share-picker` (a tokio program, so it starts worker threads before parsing its arguments) runs and exits, and then opening its file for writing fails with `ETXTBSY` ("Text file busy"). Three seconds later the same open succeeds. No process in the container is executing the file by then: `/proc/*/exe` names none. A single-threaded `true` copied and run the same way can be opened for writing at once. RPM's `find-debuginfo` rewrites binaries right after `%install`, so a spec that runs its freshly installed binary there fails at `debugedit`. The Fedora 44 builds, on an older kernel, did not hit it. Whether the cause is the kernel's deferred teardown of the exiting process's memory map hasn't been confirmed.

Workaround: `packages/hyprland-preview-share-picker` runs a copy of the binary to generate its schema.

Upstream fix: the write denial an executable holds should end when its last user has exited and been reaped.

## Parallels Desktop 27: `--isolate-vm` leaves the Mac's microphone in the guest

With `prlctl set <vm> --isolate-vm on` and camera, clipboard, folders, profile, apps and smart mounts off, the guest's PipeWire still sees a "Built-in Audio Analog Stereo" source that is the Mac's microphone through the virtual sound card, and discovers the Mac as an AirPlay sink over mDNS on the shared network.

`prlctl set <vm> --device-set sound0 --input Mute` is accepted and `prlctl list -i` then shows `mixer='Mute'`, but it does nothing: `config.pvs` keeps `<Mixer>Default</Mixer>`, and after a cold start the guest still records the Mac's microphone. Proof: with the Mac's input volume set to 0 (`osascript -e 'set volume input volume 0'`) the guest's recording is exact digital silence; with it restored, ambient noise is back. `prlsrvctl info` lists only output devices (`Null_out` for "Mute"), and `none`, `None`, `off` and `No device` are refused outright.

Workaround: the guest disables its own capture node (a WirePlumber rule in the VM's kickstart), which stops software in the guest from reading the microphone but is not host-side isolation. The mDNS side is closed in the guest: `module.raop = false` for PipeWire and `deny-interfaces` for avahi on the Parallels interface.

Upstream fix: `--isolate-vm` should cover the sound card's input, and `--input` should accept a null or no device (the GUI's Sound & Camera pane may; untested).

## skift: `-o json` emits raw control characters, so `jq` rejects it

`skift claim --project kiln --assignee-kind agent -o json` returned a document that `jq` refused: `Invalid string: control characters from U+0000 through U+001F must be escaped at line 19, column 223`. The node body (Markdown with tabs or similar) is written into the JSON string unescaped. Every consumer that pipes skift's JSON into `jq` breaks on such a node. Hit 2026-10-17 on the operator's skift server.

Workaround: strip control characters before parsing (`tr -d '\000-\037'`), which also mangles the body, or parse `-o text`.

Upstream fix: escape control characters when encoding node bodies and results in skift's JSON output (steading-ai/skift).

## Parallels Desktop 27: a VM's first serial port ignores `--socket`

`prlctl set <vm> --device-add serial --socket /path --socket-mode server` on a VM with no serial port reports success and creates `serial0` attached to the Mac's `/dev/cu.debug-console` (`EmulatedType 0`), with the socket options dropped. The same command after `prlctl set <vm> --device-del serial0` creates the socket port as asked; the socket file appears once the VM is running. Tested with a throwaway VM (`kiln-serialtest`).

Workaround: `bin/kiln-vm` adds, deletes and re-adds the port.

## Parallels Desktop 27: `prlctl send-key-event --key` takes undocumented codes

`prlctl send-key-event --help` says `--key` is a "Parallels virtual keycode" and documents no values; the keys tried were ignored. `--scancode` with PS/2 set 1 codes works and is what the console typing helper uses.

## Noctalia 5.6: a change to the GSettings icon theme reaches app icons only at the next minute

Noctalia resolves application icons from the GSettings `icon-theme` first (`src/system/icon_resolver.cpp`), but `IconThemePollSource` (`src/system/icon_theme_poll_source.cpp`) watches only the icon directories and the GTK `settings.ini` files with inotify, and rechecks everything else once a minute. Omarchy changes the icon theme only through GSettings, so after the kiln#120 trial's light/dark switch the dock keeps the previous theme's app icons for up to 60 seconds while everything else has already switched. Seen on the XPS on 2026-12-07: the dock's icons followed 60 to 75 seconds after the switch, logged as `system icons changed; refreshing icon consumers`.

Workaround: none; kiln lives with the lag. Writing a GTK `settings.ini` only to wake the watcher would add a second place the icon theme is recorded.

Upstream fix: watch `org.gnome.desktop.interface` with GSettings' `changed::icon-theme` signal, which Noctalia already links GIO for, alongside the inotify watches.

## Noctalia 5.6: the dock doesn't see a launcher directory made after the session started

Noctalia watches, with inotify, the `applications` directories under `XDG_DATA_DIRS` that exist when it scans (`src/system/desktop_entry.cpp`). Flatpak makes `/var/lib/flatpak/exports/share/applications` only when it installs its first app, which on a new device is minutes after the first login, so the dock showed Obsidian, a pinned Flatpak, as a blank gear until the next login. Noctalia checks for new directories only when its launcher opens (`refreshDesktopEntriesIfSourcesChanged`). Seen in the VM on a fresh install on 2026-12-07.

Workaround: `/usr/lib/tmpfiles.d/kiln-flatpak.conf` makes the directory at boot.

Upstream fix: watch the parent of a missing `applications` directory, or check the source signature whenever the dock redraws.

## Noctalia (≤ 5.8.0): the Wi-Fi menu can't join a saved network whose strongest access point has other security

The menu keeps one entry per network name, its strongest access point, and asks NetworkManager to join that one (`activateAccessPoint` in `src/dbus/network/network_manager_service.cpp`). On a network whose 2.4 GHz radio offers only WPA1 and WPA2 while the saved profile requires WPA3, that fails whenever 2.4 GHz is strongest: "The device 'wlp0s20f3' has no connections available for activation." The network's other radios would have worked, and `nmcli connection up` joins through one of them.

Workaround: kiln builds Fedora's `noctalia` with `noctalia-saved-wifi-any-access-point.patch` (`packages/noctalia`), which names the saved profile and leaves the access point to NetworkManager.

The image build fails when Fedora's package is newer than kiln's. Then copy Fedora's spec again, keep `Patch100` and a `Release` with `.kiln1`, and update `sources`.

Upstream: not reported. Its `main` had the same code on 2026-12-29.

## bootc 1.17: on the composefs backend, a device can't change the name it follows for the image it's running

`bootc switch` to another reference for the booted image fails with `Switching: Composefs Switching: Target image has the same fs-verity digest as the existing Some(Booted) deployment.`, and `bootc edit` fails with `Edit is not yet supported for composefs backend`. On the ostree backend, either one only rewrites the origin. Seen on the XPS on 2026-12-07: after `bin/kiln-dev` switched it to `kiln-dev:git-SHA`, the same build's `kiln-dev:candidate` couldn't be switched to, so the device stays on the immutable tag and `bootc upgrade` finds nothing until it is switched again.

Workaround: switch once the reference names a different image, such as the next dev release's `candidate` ([experiment-on-a-device.md](how-to/experiment-on-a-device.md)).

Upstream fix: when the digest matches the booted (or staged) deployment, update the deployment's tracked reference instead of refusing, as the ostree backend's origin rewrite does, and support `bootc edit` on composefs.

## bootc 1.17.1: staging a second release over a staged one leaves the device unable to update

On the composefs backend with UKIs, staging writes the new boot entry into `loader/entries.staged` beside the earlier staged one instead of replacing it. The entry's file name carries the UKI's `VERSION_ID`, which kiln sets to the release (`kiln 45.YYYYMMDD.N`), so two staged releases leave two entries. The next garbage collection removes the earlier release's image while its entry and state directory stay, and from then on `bootc status`, `bootc upgrade` and `bootc-finalize-staged.service` fail with `Opening ref 'streams/oci-manifest-sha256:…': No such file or directory`. The device stays on the booted deployment, and rebooting doesn't help. Seen in the VM on 2026-12-07, after `kiln-update` staged one rehearsal and then another before a restart.

Fixed upstream in v1.17.5 ([cf06a12b](https://github.com/bootc-dev/bootc/commit/cf06a12bc6d76b2a5a8d464f7dafbf60ad64bfbd), "composefs: Replace a staged UKI's boot entries"), which Fedora 45 has in updates-testing ([Bodhi](https://bodhi.fedoraproject.org/updates/?packages=bootc&releases=F45)). Stable has 1.17.1.

Workaround: the image installs `bootc-1.17.5-1.fc45` from updates-testing (`Containerfile`). A device already stuck needs the extra staged entry and its state directory removed by hand: the entry under the ESP's `loader/entries.staged` and `/sysroot/state/deploy/VERITY` of the release whose manifest is missing.

## SDDM 0.21 with a Hyprland login screen: a password login crashes Hyprland once

Omarchy 4.0.4 runs SDDM's login screen in a Hyprland of its own (`/etc/sddm.conf.d/10-wayland.conf`). After the password, SDDM starts the owner's session while that Hyprland is still exiting, and the owner's Hyprland asks logind for the GPU too soon: `[libseat] Could not take device: Device or resource busy`, `drm: Found no gpus to use`, `CBackend::create() failed`, and a crash report under `~/.cache/hyprland/`. SDDM shows the login screen again, and the second login works. Seen on the XPS on 2026-12-07 at both password logins that day; autologin after the disk passphrase has no login screen to race.

Workaround: the owner's compositor unit waits for the seat's `greeter` session to end before it starts, at most 10 seconds (`/usr/libexec/kiln/wait-for-greeter`, a drop-in for `wayland-wm@hyprland.desktop.service`).

Upstream: Omarchy replaced SDDM with greetd in v4.6.0. SDDM could wait for the greeter's compositor to exit before it starts the session.

## systemd 262: an unanswered passphrase prompt on a gpt-auto root ends in emergency mode after 45 seconds

On an encrypted root found by `systemd-gpt-auto-generator` (no `/etc/crypttab`, no `root=`), the initramfs gives up on the root after `DefaultDeviceTimeoutSec`, which Fedora's systemd sets to 45 seconds, even while the passphrase prompt is still waiting. The generator lifts the job timeout on `dev-mapper-root.device` (`src/gpt-auto-generator/gpt-auto-generator.c`, `add_cryptsetup()`), but `/sysroot` waits on `dev-gpt\x2dauto\x2droot.device`, a different unit until the device appears, which keeps `JobRunningTimeoutUSec=45s`. Seen in the VM on 2026-12-07 with Fedora 45's systemd 262.2 and Fedora 44's: a passphrase not typed within 45 seconds of the prompt gives `Timed out waiting for device dev-gpt\x2dauto\x2droot.device`, then `Entering emergency mode`, and the initramfs's root shell on the screen after Enter. The disk is still locked there.

Workaround: kiln's dracut module `kiln-unlock` (`files/system/usr/lib/dracut/modules.d/90kiln-unlock`) puts two drop-ins in the initramfs only. `dev-gpt\x2dauto\x2droot.device` gets `JobRunningTimeoutSec=infinity`, so the root waits as long as the prompt does. Without the timeout, a root that never appears would wait forever, so `systemd-cryptsetup@root.service` gets `OnFailure=emergency.target`: a failed unlock ends the boot. `systemd.default_device_timeout_sec=infinity` on the command line would also lift the timeout, but it applies after switch-root as well, to every device.

Upstream fix: lift the timeout on the device the mount waits on when the root turns out to be encrypted, and fail that wait when `systemd-cryptsetup@root.service` fails. Lifting it unconditionally in the generator would make a missing unencrypted root wait forever, since the generator can't tell at that point whether the root is encrypted. Not reported yet; systemd's tracker had no report of it on 2026-12-07, and its `main` at `b8ce6675e9` behaves the same.

## libdisplay-info (≤ `9f6f48a`): HDR declared only in a DisplayID 2.0 block goes undetected

The Dell XPS 13 DX13260's panel (Sharp LQ134Z1, `Sharp Corporation 0x15DD`) has an EDID of a base block and a DisplayID 2.0 extension, with no CTA-861 data. It declares its HDR support in the DisplayID blocks:
- The Display Interface Features block (0x26) gives 8 and 10 bpc, sRGB, and BT.2020 with SMPTE ST 2084 (PQ).
- The Display Parameters block (0x21) gives 500 cd/m² at full and 10% coverage, and a 0.25 cd/m² minimum.

libdisplay-info recognises both blocks but decodes neither. `di_info_get_hdr_static_metadata()` and `di_info_get_supported_signal_colorimetry()` build their answers from CTA-861 blocks alone (`derive_hdr_static_metadata` in `info.c`), so they report no PQ and no BT.2020. Hyprland 0.57.2 takes `supportsHDR()` and `supportsWideColor()` from them (`src/output/Monitor.cpp`): `hyprctl monitors all` shows `hdr: no` and `bt2020: no`, and a fullscreen HDR video never switches the panel to HDR. The eDP connector exposes `HDR_OUTPUT_METADATA` and `Colorspace`, but this panel shows black while they carry an HDR signal (kiln#155). Fedora ships libdisplay-info 0.3.0, and upstream `main` at `9f6f48a` (2026-11-26) behaves the same. libdisplay-info issue #52 reports this on the XPS 13 9340/9345/9350 OLED too.

No workaround: this panel can't show HDR yet (kiln#155), so `/usr/share/kiln/desktop/hyprland.lua` keeps it off with `supports_hdr = -1`. That setting also outlasts this fix: once libdisplay-info reports the panel's PQ support, Hyprland would otherwise switch the panel to HDR for any fullscreen HDR video and blank it.

Upstream fix: [libdisplay-info MR !210](https://gitlab.freedesktop.org/emersion/libdisplay-info/-/merge_requests/210), "Parse DisplayID 2.0 Display Interface Features for HDR". It was open and unmerged at `aa9bbab` (2026-05-29), and conflicts with `main`. On this panel's EDID it reports PQ and BT.2020 (both false on `main`) but leaves every luminance at 0, because it doesn't read block 0x21.

When !210 reaches Fedora's package, `hyprctl monitors all` on the XPS should show `bt2020: yes`. HDR stays off on this panel until kiln#155 finds why it shows black.

## wpa_supplicant (≤ 2.12.1) and mac80211: roaming doesn't tell the old access point

When a device moves to another access point of the same network without 802.11r, `wpa_supplicant` asks the kernel to authenticate with the new one, and mac80211 drops the old one without sending a frame. The network is meant to notice the move by itself. On a home mesh whose units don't, traffic to the device kept going to the unit it had left: it got no address or reply until about ten minutes after it had joined that unit, and reconnecting to the new unit didn't help.

Workaround: kiln builds Fedora's `wpa_supplicant` with `wpa_supplicant-leave-old-ap-before-roaming.patch` (`packages/wpa_supplicant`), which sends the old access point a deauthentication frame (reason 3) while its keys are still in place. Moves with 802.11r and reconnections to the same access point don't send one. On that mesh, all 8 moves worked with the patch and all 4 failed without it. A move that fails after the frame is sent leaves the device disconnected until it reconnects.

The image build fails when Fedora's package is newer than kiln's. Then copy Fedora's spec and patches again, keep `Patch100`, `Release` with `.kiln1` and the GUI turned off, and update `sources`.

Upstream: not reported. The network is at fault, so upstream might take this only as an option that is off by default.
