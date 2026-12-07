# Dell XPS 13 DX13260: kernel, firmware and upstream

This page is the companion to [dell-xps-13-dx13260.md](dell-xps-13-dx13260.md). That page records what the hardware does on kiln; this one records what is wrong with it, where each fix lives or would live, who maintains that code, where kiln could get a better kernel, and what to do next. It covers the Panther Lake configuration (SKU `0E54`) only.

Research date: 2026-12-06. Reference points on that date: Fedora 45's kernel `7.3.7-300.fc45`, `linux-firmware` 20261124, stable `v7.3.8`, mainline `v7.4-rc5`. The confidence words are the hardware page's: `measured` on the laptop, `source` read from code or a commit, `report` from someone else, `unknown`.

## Problems found

In order of how much they matter to daily use.

| Problem | Effect | Cause | Where the fix is |
|---|---|---|---|
| Ambient-light sensor | No light or colour sensor | linux-firmware's Dell ISH image 581.7783.0 is refused | Dell's 581.7785.0 image works (`measured`); not in linux-firmware, so kiln fetches it on the device |
| Keyboard backlight | Only the firmware's own Fn control | No keyboard-backlight tokens in Dell's SMBIOS table | Firmware; nothing upstream |
| Battery charge limits | No charge cap from Linux | Firmware publishes the tokens and refuses the calls | Firmware; Setup's own setting works |
| GSC proxy timeout | Sometimes "GSC proxy component not bound!" at boot | `xe` waits 20 s in the initramfs for a module only on the real root | Fixed in kiln (MEI modules in the initramfs) |
| Time zone | Clock in UTC after install | Nothing in kiln set it | Fixed in kiln (`kiln-bootstrap --timezone`) |
| H.264, HEVC, VVC and VC-1 | No hardware decode or encode for those codecs | Fedora's build of the Intel media driver turns them off | kiln installs RPM Fusion's `intel-media-driver` ([ADR 0001](../adrs/0001-proprietary-drivers-and-firmware.md)) |
| Panel self-refresh | Flicker on the boot passphrase screen | Panel Replay with Selective Update, on by default | Fixed in kiln (PSR1 only), at a battery cost not yet measured |

### Ambient-light sensor (ISH firmware)

The kernel asks for `intel/ish/ish_ptl_39ceeaf8.bin`, which linux-firmware links to Dell's 581.7783.0 image, added by Danny You (Dell) in linux-firmware commit `9701f2d1` on 2026-05-04 (`source`). The loader's three refused commands mean the hub rejected the image. The loader's comment lists "Incorrect Firmware Image" as a cause and says recovery needs a platform reset (`source`, `drivers/hid/intel-ish-hid/ishtp/loader.c` at v7.3). On this unit, reloading the driver with a different image worked without one (`measured`). No ISH loader change is pending in the HID tree (`source`, HID `for-next`).

Dell's 581.7785.0 image from its Windows package 8T0WN loads and brings up both sensors (`measured`; details on the hardware page). It is not in linux-firmware, and no merge request adds it (`source`, linux-firmware merge requests on 2026-12-06).

Dell's licence in linux-firmware covers only the files Dell submitted there, and Dell's EULA forbids redistributing the Windows package, so kiln may not put 7785 in its public image. Instead, each device fetches it from Dell and checks it against hashes in the sealed image, and a link in `/usr/lib/firmware/updates/` points the loader's vendor-and-SKU name at the verified copy in `/run` ([ADR 0001](../adrs/0001-proprietary-drivers-and-firmware.md)). The kernel would otherwise probe the ISH in the initramfs: it logged the attempt at 1.4 s, before the switch to the real root at 14 s (`measured`). So kiln's initramfs leaves `intel_ish_ipc` out, and the driver loads after the root is mounted.

### Keyboard backlight and battery charge limits

`dell-laptop`, `dell-wmi`, `dell-smbios` and `dell-smm-hwmon` all load (`measured`).

- **Keyboard backlight.** The SMBIOS token table has none of the keyboard-backlight tokens (`measured`), so `dell-laptop` registers no LED.
- **Charge limits.** The table does list the battery charge-mode tokens, so `dell-laptop` creates `charge_control_end_threshold` and `charge_types`. The firmware then answers the calls behind them with "not supported", which the kernel returns as `ENXIO` and `EIO` (`measured` errors; mapping from the driver source, `source`). Another owner sees the same on BIOS 1.6.0 and 1.7.3 (`report`, [omarchy#17137](https://github.com/omacom/omarchy/issues/17137)).

Neither problem is reported upstream (`source`, no bugzilla or lore hits). platform-x86 `for-next` has `e0b520a508b2`, a dell-smbios fix to its supported-commands check, which might let `dell-pc` register its platform profiles; it doesn't touch the token calls (`source`). The firmware is the real owner. Dell's Setup has a Battery Charge Configuration setting and a Keyboard Illumination setting that work regardless of Linux (`documented`, *Service Manual*).

### GSC proxy timeout

`xe` waits up to 20 seconds for the `mei_gsc_proxy` component (`GSC_PROXY_INIT_TIMEOUT_MS` in `drivers/gpu/drm/xe/xe_gsc_proxy.c` at v7.3, `source`). With Plymouth, `xe` loads from the initramfs at 2 s, while `mei_gsc_proxy` bound at 15 s, after the switch to the real root (`measured`). An unlock that takes longer than the wait leaves the proxy unbound, which is what the first boot logged. kiln now puts `mei_me`, `mei_gsc_proxy`, `mei_pxp` and `mei_hdcp` in the initramfs (`files/system/usr/lib/dracut/dracut.conf.d/50-kiln.conf`). The next release with it should show the bind within a second of `xe`.

### Panel self-refresh

With Fedora's kernel and default parameters the panel runs Panel Replay with Selective Update and Early Transport, and the screen flickers while Omarchy's Plymouth theme asks for the disk passphrase. It doesn't flicker at the Hyprland desktop (`measured`, the operator's eyes, 45.20261206.3). With `xe.enable_psr=1 xe.enable_panel_replay=0` the panel runs PSR1, the passphrase screen no longer flickers, and "Selective fetch area calculation failed in pipe A" is no longer logged at boot (`measured`, 45.20261207.0). kiln sets those two arguments in `/usr/lib/bootc/kargs.d/40-kiln-xe-psr.toml`, the same limit Omarchy's kernel puts on this panel. Upstream disables Panel Replay for the XPS 14 (`0x0db9`) and XPS 16 (`0x0dba`) only, in `drivers/gpu/drm/i915/display/intel_quirks.c` (`source`, mainline on 2026-12-06), and no quirk for `0x0e54` has been posted to `drm-intel-next`, `drm-tip` or `linux-next` (`source`, the research behind this page). The Wildcat Lake twin's tracking issue is [xe#8930](https://gitlab.freedesktop.org/drm/xe/kernel/-/issues/8930), open (`report`).

The remedies, in order; kiln applies the second:

1. Try `0f1447018365`, "drm/i915/alpm: Fix tCDS multiplier in AUX-less wake time" (Lee Shawn C, committed 2026-12-04, [drm-intel-next](https://gitlab.freedesktop.org/drm/i915/kernel/-/commit/0f1447018365)). It is a Panel Replay wake-time fix with a Fixes tag, so it should reach stable on its own.
2. Turn off selective fetch and Panel Replay on the command line: `xe.enable_psr2_sel_fetch=0 xe.enable_panel_replay=0`, or `xe.enable_psr=1 xe.enable_panel_replay=0` for PSR1 alone. Both cost battery.
3. Carry Omarchy's quirk, [`0405-drm-i915-quirk-dell-xps13-dx13260-ptl-psr1-only.patch`](https://github.com/omacom/omarchy-pkgs/blob/master/pkgbuilds/linux-omarchy/0405-drm-i915-quirk-dell-xps13-dx13260-ptl-psr1-only.patch), which limits subsystem `1028:0e54` with sink OUI `00:22:b9` to PSR1. Its rationale is that Sharp panels show remote frame buffer storage errors under both Panel Replay and PSR2 selective update ([omarchy#12297](https://github.com/omacom/omarchy/pull/12297), `report`).

### Harmless messages

These appear at every boot and need no action (`measured` messages; causes from the tables and driver source):

- **ACPI duplicates.** `AE_ALREADY_EXISTS` for `\_SB.BGNV`, `BGMA`, `BGMS`, `BGIA`, which both `CpuSsdt` and `BigSsdt` define, and for `\_SB.PC00.PTMA`, `PTMS`, `PTIA`, which both the DSDT and `BigSsdt` define. ACPI keeps the first definition.
- **DPTF tables.** `AE_NOT_FOUND` for `\_SB_.IETM.TFN1`, a fan `PDatTabl` refers to but `DptfTabl` never defines. `_ART` holds invalid packages and `_TRT` is empty; they only feed thermald, which falls back to its own tables.
- **intel-hid.** "failed to enable HID power button": the driver calls `BTNL` unconditionally, and this DSDT has no `BTNL`. The ACPI power button works.
- **issei_heci.** "can't derive routing for PCI INT A": the driver uses MSI, and the firmware's routing table has no entry for the device.
- **WMI.** "WQBC data block query control method not found" is a firmware omission; the WMI core ignores that block.
- **SOF.** "no PCM in topology for HDMI converter 3": the codec has four HDMI converters and the topology uses three.
- **i8042.** "AUX port disabled": there is no PS/2 mouse port.
- **Initramfs groups.** udev and tmpfiles in the initramfs can't resolve `disk`, `video`, `render` and other groups. On the real root they resolve, and device nodes have the right groups.
- **setregdomain.** It fails because the system has no `/etc/localtime`, which the bootstrap now sets. `iwlwifi` manages its own regulatory domain (US, from firmware) either way.
- **irqbalance.** "Cannot change IRQ affinity" for kernel-managed interrupts.

## Where to get the kernel

Fedora's 7.3.7 already carries this laptop's upstream fixes: the `0E54` speaker-ID quirk (`7da2aca12375`), the sidecar-amplifier quirk for `1028:0e54` (`efd80de2de9d`), and the Bluetooth power-management fixes (`2926eb396711`, `4f6ead67b93b`) (`source`). The Cirrus firmware for `10280e54` is in linux-firmware 20261124 (`source`). What remains is firmware, Dell's SMBIOS implementation, and possibly self-refresh, none of which a different kernel fixes today.

The options, best first:

1. **Fedora's kernel as it is**, with firmware and command-line overrides where needed. No rebase work; Fedora's security cadence; Fedora's downstream patch that locks the kernel down under Secure Boot (`CONFIG_LOCK_DOWN_IN_EFI_SECURE_BOOT`) stays. This is the recommendation until a patch is actually needed.
2. **Fedora's kernel rebuilt with a small kiln patch queue**, from [kernel-ark](https://gitlab.com/cki-project/kernel-ark)'s `fedora-7.3` branch (`make dist-srpm`) or the f45 dist-git spec with its `linux-kernel-test.patch` hook. It keeps Fedora's configuration and lockdown patch, and rebasing is ordinary git. The cost is about an hour of build per Fedora update (a Fedora-spec build took 55–60 minutes on a COPR builder; a local build is untimed), and Fedora updated 7.3.x every four to seven days in November 2026, each one a rebuild kiln has to do promptly for security.
3. **Omarchy's [`linux-omarchy`](https://github.com/omacom/omarchy-pkgs/tree/master/pkgbuilds/linux-omarchy)** as a patch source, not a binary. It is an Arch package at 7.3.6 with 121 patches, the BORE scheduler, `-O3` and an ephemeral module key. It has the most 2026 XPS and Panther Lake work anywhere, but most patches are for other hardware, and the patch files carry no author or description.
4. **[`@kernel-vanilla`](https://copr.fedorainfracloud.org/groups/g/kernel-vanilla/coprs/)'s COPR**: the newest stable with Fedora's configuration (7.3.8 on 2026-12-06), but without Fedora's patches, so lockdown needs `lockdown=integrity` on the command line.
5. **[CachyOS](https://copr.fedorainfracloud.org/coprs/bieszczaders/kernel-cachyos/)'s COPR**: 7.3.7 with BORE and `x86-64-v3`. Its kernel isn't Secure Boot-signed and it has no automatic lockdown. Its XPS fixes target Wildcat Lake and duplicate Omarchy's.
6. **Intel's [mainline-tracking](https://github.com/intel/mainline-tracking) and `linux-intel-lts`, and Ubuntu's OEM kernels**: not useful here. Intel's v7.3 branch is mostly Nova Lake enablement. Ubuntu doesn't certify the DX13260, and `linux-oem-7.0` only carries upstream cherry-picks.

### Patches worth carrying, if kiln builds a kernel

- `0f1447018365` (Panel Replay wake time), above, if flicker appears before it reaches stable.
- Omarchy's `0405` PSR1-only quirk, only if flicker persists.
- Display fixes from `v7.4-rc` not yet in 7.3: PSR flush fixes `4247f4e2c10e`, `9bf9ced37e60` and `6b3ea5a07eac`, and the eDP wake fix `908f1be9c343` (`source`, the research behind this page; check each against the stable tree before carrying it).
- Bluetooth: Intel's "Fix RX hdev publication race" for `btintel_pcie` (Omarchy `0670`).
- Wi-Fi: "iwlwifi: mld: skip TX when firmware is dead" (Omarchy `0662`), not in mainline.
- Not recommended: Matthew Brost's v6 series against reclaim and eviction loops in `xe` (Omarchy `8204`–`8230`). It changes core memory management and isn't upstream.

### Module signing and lockdown with a kiln-built kernel

- **Module signing.** Sign modules with a key generated for each build and thrown away, the kbuild and Fedora default (Fedora 45 uses an ML-DSA-87 key). Build any out-of-tree modules in the same job. Nothing new goes into homestead's vault.
- **Why not kiln's db key.** The kernel checks module signatures against its built-in and secondary keyrings, not the firmware's db. composefs already pins every module file to the signed image digest, so module signatures are a second check.
- **The UKI.** The kernel inside kiln's signed UKI needs no signature of its own: without shim, systemd-stub loads the embedded kernel itself (`source`, systemd `src/boot/linux.c`). kdump's kernel does, as the [kdump spike](../spikes/kdump.md) already plans.
- **Lockdown.** Automatic lockdown under Secure Boot is a Fedora patch, not mainline. A non-Fedora kernel needs `lockdown=integrity` in the signed command line or `CONFIG_LOCK_DOWN_KERNEL_FORCE_INTEGRITY=y`.

## Firmware

- **linux-firmware.** Newer firmware than Fedora ships comes from the [linux-firmware](https://gitlab.com/kernel-firmware/linux-firmware) tags. Fedora 45 shipped 20261124 the day it was tagged, so there is no gap today.
- **Loaded versions** (`measured`):
  - Graphics: GuC 70.83.0, HuC 10.3.3, GSC 105.0.2.1397, DMC 2.36.
  - Wi-Fi: `iwlwifi` `c107`.
  - Bluetooth: `ibt-00a0-01a1` 110-44.26.
  - Audio: SOF 2.15.0.1.
  - NPU: `vpu_50xx_v1` built 2026-10-28.
- **fwupd.** It lists the BIOS (1.6.0, ESRT), NVMe, TPM, ME 21.0.6.1514, the Goodix touchpad (0.393732) and the webcam (61.81, DFU) as updatable, and LVFS offers nothing for any of them (`measured`).

## Maintainers and trees

From `MAINTAINERS` at `v7.4-rc5` (`source`). Send patches to the list; the tree is where they land.

| Area | Maintainers | List | Tree |
|---|---|---|---|
| `xe` | Matthew Brost, Thomas Hellström, Rodrigo Vivi | intel-xe@lists.freedesktop.org | [drm/xe](https://gitlab.freedesktop.org/drm/xe/kernel) `drm-xe-next` |
| Display (PSR, Panel Replay, quirks) | Jani Nikula, Rodrigo Vivi; in practice Jouni Högander for PSR | intel-gfx@, intel-xe@ | [drm/i915](https://gitlab.freedesktop.org/drm/i915/kernel) `drm-intel-next` |
| ISH | Srinivas Pandruvada, Jiri Kosina | linux-input@vger.kernel.org | HID `for-next` |
| ISH firmware | Dell: Danny You, Crag Wang | linux-firmware merge requests | [linux-firmware](https://gitlab.com/kernel-firmware/linux-firmware) |
| platform/x86 | Hans de Goede, Ilpo Järvinen | platform-driver-x86@vger.kernel.org | pdx86 `for-next` |
| `dell-laptop`, `dell-smbios` | Pali Rohár, Matthew Garrett; Dell.Client.Kernel@dell.com | platform-driver-x86@ | pdx86 |
| `dell-pc` | Lyndon Sanche | platform-driver-x86@ | pdx86 |
| `intel-hid` | Alex Hung | platform-driver-x86@ | pdx86 |
| `intel_pmc_core` | Rajneesh Bhardwaj, Xi Pardee | platform-driver-x86@ | pdx86 |
| Thermal, int340x | Rafael J. Wysocki, Daniel Lezcano; Srinivas Pandruvada for int340x | linux-pm@vger.kernel.org | rafael/linux-pm `thermal` |
| SOF | Liam Girdwood, Peter Ujfalusi, Bard Liao, Daniel Baluta | sound-open-firmware@alsa-project.org | [thesofproject/linux](https://github.com/thesofproject/linux) issues; ASoC |
| `sof_sdw` boards | Cezary Rojewski, Bard Liao, Kai Vehmanen et al.; Deep Harsora (Dell) writes the PTL quirks | linux-sound@vger.kernel.org | broonie/sound `for-next` |
| SoundWire | Vinod Koul, Bard Liao | linux-sound@ | vkoul/soundwire |
| Cirrus cs35l56, cs42l43 | David Rhodes, Richard Fitzgerald | linux-sound@, patches@opensource.cirrus.com | ASoC; broonie/spi for `spi-cs42l43` |
| `iwlwifi` | Miri Korenblit | linux-wireless@vger.kernel.org | iwlwifi-next |
| Bluetooth | Marcel Holtmann, Luiz Augusto von Dentz | linux-bluetooth@vger.kernel.org | bluetooth-next |
| NPU (`intel_vpu`) | Karol Wachowski, Andrzej Kacprowski | dri-devel@lists.freedesktop.org | drm-misc |
| Thunderbolt | Mika Westerberg, Andreas Noever, Yehezkel Bernat | linux-usb@vger.kernel.org | westeri/thunderbolt |
| USB Type-C, UCSI | Heikki Krogerus | linux-usb@ | gregkh/usb |
| MEI, GSC proxy, ISSEI | Alexander Usyskin | linux-kernel@ | char-misc |

Dell's most active Linux engineer in platform/x86 at the end of 2026 is Chitransh Mandhaniya (`dell-uart-backlight`, ACPI video quirks) (`source`).

## Community

- **Omarchy**:
  - [Issues](https://github.com/omacom/omarchy/issues), including [#18281](https://github.com/omacom/omarchy/issues/18281) (ISH firmware), [#17137](https://github.com/omacom/omarchy/issues/17137) (charge limits) and [discussion #14719](https://github.com/omacom/omarchy/discussions/14719) (a Panther Lake owner's log).
  - Its [kernel package](https://github.com/omacom/omarchy-pkgs/tree/master/pkgbuilds/linux-omarchy).
- **thesofproject**: [linux#5918](https://github.com/thesofproject/linux/issues/5918), where Cirrus engineers worked out speaker ID on Wildcat Lake.
- **Red Hat**: [bug 2517244](https://bugzilla.redhat.com/show_bug.cgi?id=2517244), Wildcat Lake never reaching S0ix. Panther Lake reaches it on this unit (`measured`).
- **Reviews**: Jeff Geerling's [sbc-reviews#111](https://github.com/geerlingguy/sbc-reviews/issues/111), Wildcat Lake on Fedora 44.
- **No Arch Wiki page** exists for any 2026 XPS.

## Plan

Kernel work waits until a patch is needed; firmware and configuration carry this laptop today.

1. **Ship what's fixed.** The next release carries the MEI initramfs fix and the time-zone bootstrap. After upgrading, check that `mei_gsc_proxy` binds within a second of `xe`.
2. **Ambient light.** Ask Dell (Danny You, on linux-firmware) to submit 581.7785.0. Meanwhile kiln fetches it on the device ([ADR 0001](../adrs/0001-proprietary-drivers-and-firmware.md)); test it from a cold boot. kiln installs `iio-sensor-proxy`; automatic brightness, which Omarchy doesn't have, is still to choose.
3. **Self-refresh.** kiln limits the panel to PSR1, which stops the flicker on the boot passphrase screen. Measure discharge at the desktop under PSR1 against Panel Replay, at the same brightness, so the cost has a number. When a Fedora kernel carries `0f1447018365` or the `v7.4-rc` PSR flush fixes below, remove `40-kiln-xe-psr.toml` in a test release and watch the passphrase screen again.
4. **Remaining hardware checks**, from the hardware page's checklist:
   - lid-close suspend, and overnight drain on battery;
   - a Wi-Fi 7 access point;
   - Bluetooth pairing across suspend;
   - speakers and microphones (Dell lists USB-C as the only audio port);
   - a camera capture, and the IR emitters;
   - the touch function row and Copilot key;
   - a Thunderbolt dock.
5. **Dell's SMBIOS gaps.**
   - Test `e0b520a508b2` once it reaches a Fedora kernel.
   - Report the refused charge-mode calls and the missing keyboard-backlight tokens to platform-driver-x86@ and Dell.Client.Kernel@dell.com, with the token dump.
   - Check BIOS releases after 1.6.0 for changes.
6. **Codecs.** kiln installs RPM Fusion's `intel-media-driver` and full `ffmpeg` ([ADR 0001](../adrs/0001-proprietary-drivers-and-firmware.md)). Check `vainfo` for H.264 and HEVC entry points and a VA-API encode of each.
7. **User space that uses the hardware.** Checks and choices outside the kernel:
   - **Chromium's video features.** kiln's `/usr/bin/chromium` passes Omarchy's `--enable-features=TouchpadOverscrollHistoryNavigation` after the `--enable-features` list Fedora's `chromium.conf` builds, including `AcceleratedVideoEncoder` (`source`). If Chromium keeps only the last value of a repeated switch, Fedora's list is lost (`unknown`); check `chrome://gpu` and merge the lists if so.
   - **mpv** decodes in software unless `hwdec` is set (`source`, mpv's defaults).
   - **intel-lpmd.** Fedora's configuration for this CPU forces it off; Omarchy patches it to auto mode with Panther Lake tuning (`source`). Measure battery life before adopting it.
   - **Automatic brightness.** `iio-sensor-proxy` 3.9 may read the wrong one of this laptop's two light sensors (`report`). `wluma` is the maintained tool, from the Terra repository rather than Fedora.
   - **Face unlock.** The camera's descriptors expose no IR-emitter control (`measured`), so watch the bezel while streaming `/dev/video2` before trying Howdy.
   - **NPU.** `intel-npu-driver` and OpenVINO's NPU plugin are in Fedora's updates-testing only (`source`); add them when they reach stable.
8. **A kiln kernel, when warranted.** Only when a fix kiln needs isn't in Fedora's kernel:
   - build from kernel-ark's Fedora branch with a patch queue, using a throwaway module key;
   - grow a VM test that boots it under Secure Boot and checks `/sys/kernel/security/lockdown`;
   - budget an hour of build per Fedora update.
