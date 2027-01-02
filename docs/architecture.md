# kiln's architecture

kiln is its owner's personal operating system, delivered as a signed OCI image: a Hyprland desktop on Fedora, booted through a verified chain from the firmware to every file under `/usr`, installed over the network, and updated by pulling the next image. [vision.md](vision.md) says what it is for and [design-language.md](design-language.md) how it looks. This page explains how it is built and why each part is the way it is. Where a question is still open, it says so and names the work that will answer it.

The first bare-metal target is an x86_64 laptop (a 2026 Intel Panther Lake machine) that becomes its owner's daily driver. aarch64 stays supported where practical, as a VM guest. The goal is not one tailored installation but a foundation: unbox a new machine, replace failed hardware, reinstall, or try a radically different configuration, without accumulating undocumented machine-specific state.

## What goes in

A control belongs in the first install only if it is invisible in daily use, or if it defends against one of three threats: **theft** of the laptop, an **evil maid** with brief physical access, or a **poisoned update**. Everything else waits for a discussion once the machine is in use. A workstation its owner resents using gets worked around, and that is worse than one with fewer controls.

Out of scope: nation-state attackers, hardware implants, the hardware vendor's firmware supply chain, and upstream supply chains beyond pinning and verifying what kiln pulls.

## The image

**The base is `quay.io/fedora/fedora-bootc:latest`, pinned by digest and moved by Renovate.** A Fedora major upgrade is a digest bump that passes the same tests as any other change, so it ships as an ordinary kiln release. quay.io stops serving a replaced digest within about a day, so a release first copies each pinned base, digests preserved and signed with kiln's image key, into its registry's `kiln-base/`, and builds pull a pin from there when upstream no longer has it (`bin/kiln-bases`). The Containerfiles and provenance keep naming the upstream reference. Devices follow kiln's `stable` channel, not a Fedora release number. The same approach keeps container images current in [ivy/containerfiles](https://github.com/ivy/containerfiles).

**The desktop is Hyprland with the Noctalia shell, the Vicinae launcher and the Ghostty terminal, on Omarchy v4.0.4.** Omarchy is installed as described in [differences-from-omarchy.md](differences-from-omarchy.md) and still provides Hyprland's configuration, the themes and its tools; Noctalia replaces its shell, so Noctalia draws the bar, dock, notifications, panels and lock screen, and owns idle and locking before sleep. Omarchy is where kiln started, not what it is: kiln is growing into a Fedora flavor of its own ([ADR 0003](adrs/0003-a-fedora-flavor-of-its-own.md)) and replaces Omarchy's pieces one responsibility at a time, each trialled first in a dev image that can be rolled back ([desktop-stack.md](spikes/desktop-stack.md)). Software Fedora lacks is built from the RPM specs under `packages/`, one build stage per package, and only the RPMs reach the final image.

**The kernel is Fedora's.** A custom kernel would mean signing and maintaining it, and nothing kiln needs today requires one. Landlock, eBPF, sched_ext and io_uring are already in Fedora's kernel.

**SELinux is enforcing.**

## Boot and OS integrity

The chain of trust runs from UEFI Secure Boot through systemd-boot and a signed Unified Kernel Image to a composefs root whose contents fs-verity authenticates. The OS is not merely mounted read-only: each file is checked against a digest that a signature covers.

- **bootc's native composefs backend**, not OSTree. The image is stored as a composefs repository; the root is an EROFS image whose files fs-verity verifies on read ([bootc: composefs backend](https://bootc.dev/bootc/experimental-composefs.html)).
- **A sealed UKI.** The composefs digest of the image is part of the UKI's kernel command line, and the UKI is signed, so the firmware's signature check covers the whole OS. Fedora has published [sealed test images](https://fedoramagazine.org/sealed-atomic-desktops-test-images/) built this way.
- **systemd-boot** loads the UKIs ([bootc: bootloaders](https://bootc.dev/bootc/bootloaders.html)).
- **Secure Boot with kiln's own keys.** kiln enrolls its own PK, KEK and db and keeps Microsoft's KEK and db certificates. Keeping them lets option ROMs, firmware updates and Fedora's stock installer keep working, at the cost of trusting anything Microsoft's third-party CA signs. Whether to drop that CA is a later discussion.
- **Kernel lockdown stays on.** Fedora's kernel enables it under Secure Boot (`CONFIG_LOCK_DOWN_IN_EFI_SECURE_BOOT`). Lockdown refuses hibernation, because a hibernation image is kernel memory read back from disk with no signature, so kiln has no hibernation for now. Suspend works. kdump is off: lockdown would load a kernel signed with kiln's db key, but the crash kernel can't unlock the encrypted root ([kdump.md](spikes/kdump.md)).

A sealed UKI's command line is the same on every device, so it cannot carry per-device identifiers such as a LUKS or filesystem UUID. Devices find their root through systemd's discoverable-partitions conventions.

The seal covers `/usr` only. `/etc`, `/var` and home directories are mutable state: a signature says nothing about them, and an attacker who gains root at runtime can still persist there.

## Storage

The layout is the most expensive decision to reverse, so it is deliberately simple:

- **GPT** with an **EFI System Partition** sized from measured UKI sizes, the entries kept at once (booted, staged, rollback), firmware update capsules and headroom: 4 GiB ([disk-layout.md](reference/disk-layout.md#esp-size)).
- **One LUKS2 volume** for the rest of the disk. Its passphrase is typed at the console; a second keyslot holds a recovery key, made by the installer, that waits on the encrypted disk for root only until the owner saves it to a password manager with `kiln-recovery-key`.
- **Btrfs** inside it, with zstd compression and subvolumes chosen for what the composefs backend needs. They are not carried over from Fedora's OSTree layout.
- **Swap** is Fedora's zram, plus a lower-priority swapfile in its own NOCOW subvolume. A swapfile can be resized later, so hibernation could arrive without repartitioning.

No LVM, no fixed root, home or swap partitions, and no A/B root partitions: the composefs backend keeps the current and previous deployments side by side in one filesystem.

## Distribution and releases

**Images are served from a private registry on the build host's tailnet**: per-architecture images and a multi-arch index, each release under an immutable tag and its digest. Devices reach it over Tailscale wherever they are, and nothing outside the owner's devices can. Because the images aren't public, they may carry software kiln can't redistribute, such as vendor firmware or a proprietary application; publishing kiln publicly, to `ghcr.io/ivy/kiln`, would first mean separating that out ([ADR 0001](adrs/0001-proprietary-drivers-and-firmware.md)). New releases land as `candidate`, are tested on a device that runs them, and move to `stable`, which devices follow: `bin/kiln-promote` moves `stable` only for a signed release the device booted sealed, with its system and desktop session running. kiln is one person's laptop, so the device is the test bed, and VM tests grow alongside rather than gating it. Promotion refuses a release older than the current `stable`, so a re-served older release can't roll devices back, and never promotes a development repository's image. The registry keeps every release, with its signatures and attestations, and devices keep only their current and rollback deployments; the development repository keeps its newest releases ([releases.md](reference/releases.md)).

**Images carry no secrets and no machine-specific state.** No SSH host keys, Tailscale state, tokens, Wi-Fi credentials or disk secrets are baked in.

**Releases are built and signed on a build host for now.** The scripts don't depend on where they run, so the work can move to CI later without a different implementation. The release keys live on the build host, readable only by root, with an encrypted backup in the owner's secret store. Moving them to a hardware token later is a rotation, not a reinstall: the firmware's db can take a new certificate from the running OS through a KEK-signed update.

**Two keys sign a release.** A Secure Boot db key signs the UKIs and systemd-boot, which the firmware verifies. A separate key signs the OCI images, which devices verify on pull. The two answer different questions: the image signature asks "did kiln publish this?" before an update is staged, and the boot chain asks "is this the OS that was signed?" every time the machine starts.

**Image signatures are key-based sigstore signatures** that the device's `/etc/containers/policy.json` verifies for the repository it pulls. The image carries that policy for `ghcr.io/ivy/kiln`; the private registry's name stays out of this public repository, so `/usr/libexec/kiln/trust-registry` adds its policy on the device. Keyless signatures tied to a CI identity can't be enforced there: containers-policy.json(5)'s `fulcio` mode matches only a `subjectEmail`, and a CI identity is a workflow URI.

## Cryptography

- **The strongest algorithm each verifier supports.** The verifier constrains the choice: UEFI firmware verifies RSA Authenticode, and the largest RSA size it accepts varies by firmware.
- **No algorithm hardcoded in a script.** Key types and key sources (a file, or a PKCS#11 provider) are parameters.
- **Every verifier trusts a list of keys**: the firmware's db, `keyPaths` in `policy.json`, and `authorized_keys`. Rotation is add-then-remove, and the same path will carry a move to post-quantum signatures once verifiers support them.
- **Encryption is post-quantum where it matters today.** LUKS2 uses AES-256, and OpenSSH's default key exchange is the hybrid `mlkem768x25519-sha256`. kiln keeps OpenSSH's defaults and doesn't enforce ML-KEM, because some mobile SSH clients may not offer it.

`docs/reference/crypto-inventory.md` lists every point that signs or verifies, its algorithm, who verifies it, and how to rotate it.

## Installation

**Network install, through a LAN gateway the owner controls.** The target UEFI HTTP-boots Fedora's own Secure Boot-signed installer. The build host serves the installer and a Kickstart file, and a temporary reverse SSH tunnel exposes them on the gateway's LAN. Nothing large is staged on the gateway, no provisioning service stays running, and the gateway gets at most a temporary, opt-in DHCP option if the firmware needs one to find the boot URL.

**The Kickstart file holds no secrets.** The installer asks at the console for confirmation of the target disk, the LUKS passphrase and the user's password. Secure Boot authenticates the installer's bootloader and kernel, but not the Kickstart file or the installer's second stage fetched over HTTP. That gap is accepted because the gateway is trusted.

**The image is installed by digest, then tracks `stable`.** After installation the device doesn't depend on the provisioning endpoint: once bootstrap has enrolled it in the tailnet, it pulls updates straight from the registry.

## Identity and access

The OS, the device's identity, the developer environment and user data each have their own lifecycle:

- **The OS** is the image.
- **The device's identity** is set once at first boot:
  - The user account is created automatically, named from the provisioning host's `gh api user --jq .login`; installation stops if that fails.
  - SSH host keys are generated on the device.
  - The owner's SSH public keys are pinned at bootstrap.
  - Tailscale is enrolled as the owner's personal device, not a tagged one.
- **The developer environment** lives in the owner's dotfiles, managed independently of the image. The image owns the system, the desktop and its apps; the dotfiles own the shell, terminal, multiplexer, editor and command-line tools.
  - The image seeds no configuration for these, and carries only what the dotfiles can't install over a read-only `/usr` or the desktop itself runs ([ADR 0004](adrs/0004-dotfiles-own-the-developer-environment.md)).
  - Where a tool the desktop runs is in the dotfiles too, shells put the dotfiles' copy first.
- **User data** is the owner's.

**Bootstrap access expires.** For first-boot setup, the build host gets SSH access through a key whose `authorized_keys` entry carries `expiry-time=`. Bootstrap removes it when it finishes. After that, no host has standing access into the laptop: authority runs outward from the daily driver, never into it. There is no configuration management on the device, because there is nothing for it to converge: system configuration is in the image, user configuration in dotfiles, and identity is set once.

**Remote access is OpenSSH and mosh, over the tailnet only.** Keys only, no root login. The firewall opens SSH and mosh on the Tailscale interface alone.

## Authentication

Unlocking the disk and logging in are separate acts, and only the second says who is at the keyboard:

- **The disk** unlocks with the owner's passphrase at the console, or the recovery key.
- **The unlock prompt waits** as long as the owner takes. A failed unlock, or any other failure before the root is mounted, power the device off: the initramfs never opens a shell, because its root shell asks for no password and runs inside the measured boot that the TPM unlocks for. A deployment that won't boot is left from the boot menu for the previous one.
- **The session** follows. After the disk unlocks at the console the display manager logs the owner in, because the disk's secret was typed at the keyboard. That includes the recovery key: whether a recovery-key unlock should end at the login screen instead is open.
- **Unattended reboots**, such as an agent applying an update, unlock the disk once from the TPM through a key that is wiped early in the next boot, and that boot ends at the login screen ([reboot-unattended.md](how-to/reboot-unattended.md)).
- **The session locks before the machine sleeps:** Noctalia holds a sleep-delay inhibitor until its lock screen is up, and resuming needs the owner's password. It also locks after five idle minutes, on Super+Ctrl+L, and when logind asks, which is how closing the lid locks.
- **Hibernation** stays off while lockdown refuses it ([Boot and OS integrity](#boot-and-os-integrity)).

## Changing a running system

`/usr` is sealed, but the system is not frozen:

- **Configuration** in `/etc`, and data in `/var` and home, is writable and persists across updates.
- **Throwaway packages:** `dnf install --transient` lays a writable overlay over `/usr` that disappears at reboot. The sealed image underneath stays verified.
- **Persistent OS experiments** are dev images: a branch built and signed by the build host, switched to with `bootc switch`, and abandoned with `bootc rollback` or a switch back to `stable`. Dev images can never be promoted.

## Keeping the desktop responsive

Builds and other heavy work share the machine with the desktop, and four things keep them from freezing it:

- **CPU:** Hyprland's main thread has the lowest real-time priority, so it runs as soon as it has something to do. A session asks for it as it starts, through `kiln-desktop-priority.service`. What Hyprland starts doesn't inherit it. Podman's containers get half the CPU share of applications.
- **Cursor:** a thread in aquamarine takes over the cursor when Hyprland's main thread hasn't read input for 8 ms, and passes the input on when it's back ([cursor-thread.md](spikes/cursor-thread.md)).
- **Free memory:** the kernel keeps 512 MiB free, and starts freeing memory in the background while 5% more than that is left. A build that grows faster than that makes other programs free memory before they can go on. Hyprland doesn't have to: real-time threads may use half of the 512 MiB.
- **The desktop's own memory:** 2 GiB is reserved for `session.slice`. Each level above it reserves the same, because a reservation counts for nothing without that.

There is no soft limit (`MemoryHigh`) on the owner's account or on builds. It slows down everything under it without ending the program at fault. In a test, a build held to half of the memory still stalled Hyprland, which was waiting for graphics memory that other programs had locked. systemd-oomd ends what keeps the machine short of memory.

Windows can still stop for a few tenths of a second when memory runs out, mostly while Hyprland waits for a graphics buffer that another program has locked. [desktop-stalls.md](spikes/desktop-stalls.md) has the causes and the measurements, and `bin/kiln-stalls` repeats them on a device.

## Firmware

Firmware updates come from Linux, through fwupd and LVFS, or through the firmware's own flash-update option reading from the ESP. The firmware setup password is set after kiln's keys are enrolled, and the owner keeps it in a password manager. Without it, anyone at the keyboard could turn off Secure Boot or clear kiln's keys.

## Open questions

| Question | Answered by |
|----------|-------------|
| Does a sealed native-composefs image boot under Secure Boot with Fedora's current bootc, in what build sequence, and where must rechunking sit? | `docs/spikes/sealed-composefs.md` |
| How do upgrades, rollback, ESP garbage collection, `/etc` and `/var`, `dnf --transient` and `policy.json` enforcement behave on the composefs backend? | `docs/spikes/composefs-lifecycle.md` |
| Can Fedora's Anaconda install a sealed composefs image, and if not, what is the closest path within Fedora's tools? | `docs/spikes/installer.md` |
| Which artifacts and DHCP options does UEFI HTTP boot of Fedora's installer need, and can the boot URL be typed in instead? | `docs/spikes/http-boot.md` |
| How large an ESP, which subvolumes, how much swap? | `docs/reference/disk-layout.md` |
| Which rechunking keeps updates smallest without breaking the seal? | `docs/spikes/rechunking.md` |
| What does the first laptop's firmware support, and how well does Fedora drive its hardware? | `docs/hardware/dell-xps-13-dx13260.md` |
| Can kdump work under lockdown with UKIs? | `docs/spikes/kdump.md` |
