---
status: accepted
date: 2026-12-06
---

# Ship patent-encumbered codecs publicly, and fetch non-redistributable firmware on the device

> [!NOTE]
> kiln's images are served from a private registry on the build host's tailnet ([architecture](../architecture.md#distribution-and-releases)), so the public-image constraint below applies only if kiln is published publicly again. Until then the image may carry non-redistributable software, such as 1Password; publishing would first mean separating it out.

## Context and Problem Statement

kiln's owner wants the best driver support the hardware allows, proprietary parts included. On the first laptop, a Dell XPS 13 DX13260 ([hardware page](../hardware/dell-xps-13-dx13260.md), [kernel page](../hardware/dell-xps-13-dx13260-kernel.md)), three gaps need software that Fedora doesn't ship. Each has a different licence:

- **Video.** Fedora's Intel media driver is built with H.264, HEVC, VVC and VC-1 turned off, for decode and encode alike: its spec sets `-DAVC_Decode_Supported="no"` and the like. Fedora's `ffmpeg-free` has no native H.264 decoder. The GPU can do all of it.
- **Ambient light and colour sensors.** The sensor hub only accepts Dell's firmware 581.7785.0, which is in Dell's Windows driver package 8T0WN, not in linux-firmware. Measured on the laptop, it brings both sensors up.
- **Battery charge limits and keyboard backlight.** Dell's firmware refuses these calls through the kernel's Dell drivers. Dell's proprietary Dell Command | Configure (`cctk`) might reach them.

kiln's images are public at `ghcr.io/ivy/kiln` and built from a public repository ([architecture](../architecture.md#distribution-and-releases)), and every image is sealed: its UKI pins the composefs digest of all of `/usr`. So the question is where each component may live: in the public image, in a private variant, or fetched on the device. And how each gets there without weakening the sealed, signed chain.

## Decision Drivers

- **Best hardware support**, as the owner asked, proprietary parts included.
- **Lawful distribution.** A public image may only carry what kiln may redistribute.
- **The seal stays whole.** Nothing outside `/usr`'s digest should be able to change what runs in the kernel or on a device, beyond what root can already do until the next reboot.
- **Cost.** kiln is one person's workstation. Machinery that doubles every release has to earn its keep.
- **Retire workarounds** when upstream catches up, deliberately, not by accident.

## Considered Options

1. Everything in the public image.
2. A private image variant with the non-redistributable parts, in a private registry, pulled with a device credential.
3. Codecs in the public image; non-redistributable firmware fetched on the device and checked against a pin in the sealed image.
4. Leave Fedora's choices alone.

## Decision Outcome

Chosen option: **3, codecs in the public image and non-redistributable firmware fetched on the device**. Licensing sorts the components into three classes, and option 3 puts each class where its licence allows, at the least cost. Option 2's private variant would cost three to five days and double every release, all for one firmware file.

**Patent-encumbered but freely licensed packages MUST go in the public image**, from RPM Fusion:

- RPM Fusion nonfree's `intel-media-driver` replaces `libva-intel-media-driver`.
- RPM Fusion free's `ffmpeg` and `ffmpeg-libs` replace `ffmpeg-free` and `libavcodec-free`.
- Fedora's `noopenh264` stub replaces Cisco's `openh264`.
- How the repositories are used:
  - They MUST be enabled only for the image build, and removed afterwards, like the COPRs.
  - Their keys MUST come from Fedora's `distribution-gpg-keys`.
  - Each MUST be confined with `includepkgs` to the packages named here.
  - The build MUST fail if `ffmpeg-free`, `libva-intel-media-driver` or `openh264` is still installed.
- **Licences.** The iHD driver is MIT and BSD, including its prebuilt GPU kernels, which Intel ships as binaries without source; that is why RPM Fusion files it under nonfree. ffmpeg is built without `--enable-nonfree`. Copyright doesn't stop redistribution; patents are why Fedora leaves them out ([Fedora and software patents](https://docs.fedoraproject.org/en-US/legal/software-patents/)).
- **Precedent.** Universal Blue's public base images install the equivalent from negativo17, and Arch, which Omarchy builds on, ships both with every codec on.
- **Why the stub.** Cisco pays the H.264 royalties for its `openh264` binary only when the end user downloads it at install time. Baking Fedora's copy into a published image falls outside that condition, and full ffmpeg makes it unnecessary.

**Freely licensed packages Fedora already has MUST simply be listed in `image/packages.txt`**, like any other package. Examples are the GPU compute runtime (`intel-compute-runtime`) and `iio-sensor-proxy`. The NPU's driver and OpenVINO's NPU plugin join when they leave Fedora's updates-testing.

**Firmware kiln may not redistribute MUST be fetched on the device**, never baked into an image. Dell's EULA forbids redistributing software downloaded from dell.com (§2.2), and its linux-firmware licence covers only the files Dell itself submitted there. For Dell's ISH image:

- **What the sealed image carries:** the download URL, the SHA-256 of Dell's package, and the SHA-256 of the firmware image inside it.
- **Fetching.** A service fetches the package once the network is up, checks both hashes, and keeps the firmware in `/var/lib/kiln/vendor-firmware/`, named by its hash.
- **Staging.** At every boot, before udev's coldplug, a second service re-checks that copy against the pin and copies it to `/run/kiln/firmware/`.
- **The redirect.** A symlink in the sealed `/usr/lib/firmware/updates/` points the firmware name at `/run`. The name is `intel/ish/ish_ptl_39ceeaf8_24bb5e95.bin`, the one the ISH loader builds from the vendor ("Dell Inc.") and the SKU (`0E54`).
- **Scope.**
  - Both services run only on SKU `0E54` (`ConditionFirmware=smbios-field(product_sku = 0E54)`).
  - On any other machine the link dangles, and the loader falls through to linux-firmware's names.
- **Initramfs.** The initramfs MUST leave the ISH driver out, so it probes after switch-root, where `/run` holds the verified copy.
- **Retirement.** The build MUST fail once linux-firmware's `ish_ptl_39ceeaf8.bin` stops pointing at 581.7783.0, so a person retires the redirect instead of leaving it to shadow an upstream fix.
- **Upstream.** kiln asks Dell to submit 581.7785.0 to linux-firmware. linux-firmware accepts third-party submissions that copy the vendor, who must acknowledge them.

**Proprietary user-space tools kiln may not redistribute**, such as Dell Command | Configure, MUST NOT go in the image. They are evaluated on the device by hand first, and adopted only if they work, the same way: fetched on the device with a pin in the image.

### Consequences

- **Good**: the GPU decodes and encodes H.264 and HEVC in hardware, and browsers, mpv, OBS and screen recording stop falling back to software for the web's most common codec.
- **Good**: the light and colour sensors work on this laptop without anything non-redistributable in any image.
- **Good**: the redirect can't turn into a general persistence point. The kernel only ever sees bytes that matched the sealed pin on that boot. Only one firmware name, on one SKU, is redirected. A file planted in `/var` is ignored, and one planted in `/run` lasts until the next boot, as root's power over `/sys/module/firmware_class/parameters/path` already does.
- **Good**: Cisco's `openh264` stops being redistributed outside its licence's terms.
- **Bad**: kiln publicly distributes H.264 and HEVC codecs. US patent law has no non-commercial exemption. The practical risk to an individual's non-commercial image is low (known suits target device and platform makers), but the risk is real and kiln accepts it.
- **Bad**: with the `noopenh264` stub, software that encodes H.264 through OpenH264 loses it. Chromium's WebRTC is the case that matters: video calls negotiate VP8 or VP9 instead. Hardware H.264 through VA-API and ffmpeg's own decoder are unaffected.
- **Bad**: RPM Fusion becomes a fourth source of third-party packages. When it lags a Fedora update, a release build fails to resolve until RPM Fusion catches up.
- **Bad**: a first boot without a network has no ambient light until the fetch succeeds. If Dell withdraws the package, a new install needs the file supplied by hand. Any file with the pinned hash works.
- **Bad**: the ISH driver no longer loads in the initramfs. Nothing before the root is mounted uses the sensors.
- **Neutral**: devices fetch from Dell's server, which learns their IP address once per install.

## Rejected Options

### Everything in the public image

- **Good**: one image, no device-side machinery; the firmware sits in `/usr` under the seal.
- **Bad**: it redistributes Dell's firmware against Dell's terms, publicly and permanently, because GHCR keeps every release and a digest can't be withdrawn.

### A private image variant

A second, sealed build that adds the non-redistributable files after the shared stages. It would go to a private GHCR package and be pulled with a registry token in `/etc/ostree/auth.json`.

- **Good**: the firmware is covered by the seal and Secure Boot, with no fetch at boot.
- **Bad**: about three to five days of work, then every release built, signed, pushed, promoted and reasoned about twice.
- **Bad**: every device needs a long-lived registry token. GHCR's classic `read:packages` token reads every private package on the account. An expired token silently stops updates.
- **Bad**: the public image's `policy.json` must also require signatures for the private repository. Without that, the default rule would accept an unsigned private image.
- Revisit if non-redistributable parts accumulate that must live in `/usr` (kernel modules, for instance), where fetching on the device can't reach.

### A firmware search path in `/var` on the kernel command line

`firmware_class.path=/var/lib/kiln/firmware`, sealed into the UKI.

- **Good**: no symlink or staging service; simplest to build.
- **Bad**: it makes a root-writable directory the first place every driver looks for firmware, at every boot. Firmware planted there once would load for any device on every boot and survive updates and rollbacks, outside the seal. The kernel never re-checks the hash after the download.

### Leave Fedora's choices alone

- **Good**: no work, no patent exposure, no new supplier.
- **Bad**: no hardware H.264 or HEVC, no light sensor, and kiln keeps redistributing Cisco's `openh264` outside its terms. It fails the owner's first driver.

## More Information

- **Research behind this decision** (2026-12-06):
  - Licences: Dell's EULA rev 23OCT2024 and linux-firmware's `LICENSES/LICENSE.dell`.
  - Fedora's `libva-intel-media-driver` spec and RPM Fusion's `intel-media-driver` and `ffmpeg` specs.
  - The ISH loader's name order in `drivers/hid/intel-ish-hid/ishtp/loader.c`.
  - The firmware loader's search order and fallbacks in `drivers/base/firmware_loader/main.c`.
  - A test on the laptop: with only `ish_ptl_39ceeaf8_24bb5e95.bin` present, under `/run`, the loader chose it, loaded 5.8.1.7785, and both sensor hubs enumerated with no SELinux denial.
- **Revisit when:**
  - Dell's 581.7785.0 or later reaches linux-firmware: delete the redirect and the services.
  - H.264 and HEVC patents expire, or Fedora changes its position: drop RPM Fusion.
  - Non-redistributable parts accumulate that must live in `/usr`: reconsider the private variant.
