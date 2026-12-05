# Spike: installing a sealed composefs image with Fedora 45's installer

Can Fedora 45's Anaconda, driven by a Kickstart, install kiln's sealed composefs image with systemd-boot? If not, what's the closest approach inside Fedora's own installer? Worked out on 2026-12-05 in kiln's Secure Boot VM, with the sealed spike image from [sealed-composefs.md](sealed-composefs.md) and Fedora's `Fedora-Everything-netinst-x86_64-45-1.4.iso` (CHECKSUM verified with Fedora 45's key). [installer/run.sh](installer/run.sh) reproduces both attempts.

## Answer

**Anaconda can't install it.** Fedora 45's Kickstart parses `bootc --composefs --bootloader=systemd`, but Anaconda ignores both options. It installs with GRUB on the ostree backend, using the installer's own bootc, and that fails on a sealed image.

**What works is a Kickstart whose `%pre` installs the image itself**: it partitions and encrypts the disk, runs the image's own `bootc install to-filesystem` with the installer's podman, and powers off before Anaconda's storage and payload steps. Fedora's installer still provides the boot under Secure Boot (its shim and GRUB are signed by Microsoft and Fedora), the network, the Kickstart, and the tools: podman, cryptsetup, sfdisk, mkfs.btrfs and systemd-cryptenroll are all in the installer image. The installed system boots sealed under Secure Boot, and its disk asks for the LUKS2 passphrase.

## The native attempt, and what stopped it

`run.sh install native` uses Anaconda's own `bootc` payload. The limitations, in the order they were hit:

1. **`--composefs` and `--bootloader` are parsed and then dropped.** pykickstart has had them since Fedora 45 ([pykickstart#567](https://github.com/pykickstart/pykickstart/issues/567), closed by `f2f44dc`). Anaconda's configuration in the log has no field for them: `BootcConfigurationData(sourceImgRef=..., stateroot='default', targetImgRef=...)`. Its `DeployBootcTask` always passes `--bootloader=grub` (`pyanaconda/modules/payloads/payload/rpm_ostree/installation.py`, unchanged from `anaconda-45.30` to `main` at `4609deb8b`). Searching rhinstaller/anaconda's issues and pull requests for composefs found no work on it.
2. **Encrypting the root requires an unencrypted `/boot`.** Anaconda's storage check refuses an encrypted root without one ("/boot file system cannot be on an encrypted block device"), because it lays the disk out for GRUB. With systemd-boot, `/boot` is the ESP.
3. **`part / --fstype=btrfs --encrypted` never makes the filesystem.** blivet registers "create format btrfs" on the LUKS device, runs no `mkfs.btrfs`, and then fails to mount it: "wrong fs type, bad option, bad superblock". Anaconda's Btrfs layouts come from `autopart --type=btrfs` or the `btrfs` command.
4. **Anaconda adds per-device kernel arguments**: `--karg=rd.luks.uuid=luks-<uuid>`, plus the installer's `console=` arguments. A sealed UKI's command line is fixed at build time, so these have nowhere to go.
5. **It runs the installer's bootc (1.16.13), not the image's (1.17.1), on the ostree backend.** With `autopart`, the install got as far as deploying, then stopped: "Failed to find kernel in /usr/lib/modules, /usr/lib/ostree-boot or /boot". A sealed image carries its kernel only inside its UKI.
6. **The target image keeps its transport prefix.** With no `--target-imgref`, the target defaults to `--source-imgref`, prefix included (`registry:10.0.2.2:5050/...`). pykickstart's own help says the target must not have one.

## The `%pre` install

`run.sh install pre` writes a Kickstart whose `%pre` follows [disk-layout.md](../reference/disk-layout.md), as [disk-layout/install.sh](disk-layout/install.sh) does from a cloud guest:
- a 4 GiB ESP and a root partition, both found by GPT type
- the root LUKS2-encrypted (AES-XTS-512, argon2id, 4096-byte sectors) with `allow-discards` in its header, and Btrfs on it
- the image's own bootc runs `install to-filesystem --root-mount-spec=""` in a privileged podman container, writing the UKI and systemd-boot to the ESP

Making that work inside the installer took five things:
- **Image storage on the target disk.** The installer's root is a 1.6 GB overlay in RAM. A Btrfs subvolume on the target is bind-mounted over `/var/lib/containers`, and a directory in it over `/var/tmp`, where the image proxy stages blobs. bootc inspects the image with the host's podman (the container shares the host's PID namespace), so this has to be the host's default storage, not one picked with `--root`.
- **A mount point, not a directory.** bootc requires an empty root, but accepts directories that are mount points ([`require_empty_rootdir`](https://github.com/bootc-dev/bootc/blob/v1.17.1/crates/lib/src/install.rs)). The storage subvolume is therefore mounted at its own path, and deleted after the install.
- **`--network=none`.** podman's container networking fails in the installer: netavark's nftables call returns "cache initialization failed: Invalid argument". The install needs no network, since the image is already in storage.
- **`--skip-finalize`.** bootc finishes by remounting the target read-only, and the running container's storage on the same filesystem keeps it busy. The script trims and unmounts the filesystems itself once the container has gone.
- **A retried unmount.** podman holds `/var/lib/containers` for a moment after the container exits.

The installed system, booted under Secure Boot with kiln's test keys:
- the command line holds `composefs.digest=v1-sha512-12:ccb0dcd9…` and no `root=`
- SecureBoot is enabled and lockdown is `[integrity]`
- `/` is composefs, read-only, with `verity=require`
- `systemctl is-system-running` reports `running`

## The passphrase and the root, without UUIDs

Nothing device-specific is on the sealed command line:
- **The root is found by partition type.** systemd-gpt-auto-generator finds the partition typed "Linux root (x86-64)" (`4F68BCE3-…`) on the disk the ESP that booted is on.
- **It sees LUKS on it** and starts `systemd-cryptsetup@root.service`, which asks for the passphrase on the console. In the VM, the prompt was answered over the serial console.
- **The decrypted volume is mounted as the root,** with `rootflags=compress=zstd:1` from the image's `kargs.d`.

Discards come from the `allow-discards` flag in the LUKS2 header, because gpt-auto ignores `rd.luks.options`. This is the same mechanism [disk-layout.md](../reference/disk-layout.md) describes. The installer adds nothing to it.

## For kiln's Kickstart

- **The passphrase can't stay in the Kickstart:** this spike has it there in plain text. [architecture.md](../architecture.md) has the installer ask at the console for the target disk, the LUKS passphrase and the user's password. With this approach, Anaconda's own screens never appear, so the `%pre` has to ask, on a terminal of its own, without logging what's typed. That's untested.
- **Account and greeter:** the `%pre` powers off before Anaconda would create users. The account, the home made from `/etc/skel`, and SDDM's last user ([test-an-image-in-the-vm.md](../how-to/test-an-image-in-the-vm.md)) have to be written by the `%pre` into the installed `/etc` and `/var`, or come from first boot.
- **The recovery key** (`systemd-cryptenroll --recovery-key`) is printed once at install. It has to reach the owner's password manager.
- **The image** is pulled by reference here, from a plain-HTTP test registry. A real install pulls `ghcr.io/ivy/kiln` by digest, with the installer's own trust policy (`policy.json` and the registry's sigstore attachments) in place before the pull.
- **The UEFI path:** the installer ISO boots through Microsoft's and Fedora's signatures, which the XPS's db keeps beside kiln's.
