# Disk layout

What kiln puts on a workstation's disk, and why. The layout is the most expensive decision to reverse: changing a partition means a destructive reinstall, so this page also says what each choice would cost to change later. The principles are in [architecture.md](../architecture.md#storage); the measurements behind the numbers come from [composefs-lifecycle.md](../spikes/composefs-lifecycle.md) and from installing this layout in the Secure Boot VM with [disk-layout/install.sh](../spikes/disk-layout/install.sh).

## Partitions

GPT with two partitions, found by type through the [Discoverable Partitions Specification](https://uapi-group.org/specifications/specs/discoverable_partitions_specification/). A sealed UKI's command line is the same on every device, so it can't name a per-device UUID; `systemd-gpt-auto-generator` finds the root partition by its type GUID on the disk the ESP was booted from.

| # | Name | Type GUID | Size | Contents |
|---|------|-----------|------|----------|
| 1 | `EFI-SYSTEM` | `C12A7328-F81F-11D2-BA4B-00A0C93EC93B` (EFI System) | 4 GiB | FAT32: systemd-boot, the UKIs, loader entries, firmware capsules |
| 2 | `root` | `4F68BCE3-E8CD-4DB1-96E7-FBCAF984B709` (Linux root, x86-64) | the rest | LUKS2, holding Btrfs |

No BIOS boot partition (UEFI only), no separate `/boot` or XBOOTLDR, no swap partition and no LVM.

### ESP size

bootc's composefs backend writes each deployment's UKI to the ESP, under `EFI/Linux/bootc/`, and keeps three at most: while an upgrade is staged, the booted deployment, the rollback and the staged one are all there. The old rollback's UKI is removed once the staged deployment has booted, so the steady state is two.

A UKI is mostly kernel and initramfs:

- **Kernel**: 18.4 MiB (`vmlinuz`, 19,249,512 bytes, kernel 7.3.6 in kiln's image).
- **Initramfs as fedora-bootc ships it**: 110.7 MiB. The sealed spike's UKI built on it is 129.2 MiB (135,423,760 bytes).
- **Initramfs regenerated from kiln's image** with fedora-bootc's dracut configuration: 262.5 MiB, giving a 281 MiB UKI. kiln's image carries every GPU driver's firmware, and the generic initramfs takes it all; NVIDIA's GSP images alone are about 100 MiB. Trimming it is the seal build's job, so the ESP is sized to survive it untrimmed.

| | Today's UKI (129 MiB) | Untrimmed (281 MiB) |
|---|---|---|
| Three UKIs | 388 MiB | 843 MiB |
| systemd-boot (`EFI/BOOT` and `EFI/systemd`) | 0.3 MiB | 0.3 MiB |
| Firmware capsules, a budget | 128 MiB | 128 MiB |
| **Peak** | **516 MiB, 13% of 4 GiB** | **971 MiB, 24% of 4 GiB** |

The capsule budget isn't a measurement: LVFS publishes nothing for the DX13260 yet ([hardware page](../hardware/dell-xps-13-dx13260.md)), and 128 MiB is four times a 32 MiB SPI flash image. Under that budget, a UKI can grow to 776 MiB before the peak passes 60% of 4 GiB.

**Why 4 GiB rather than 2.** 2 GiB holds today's UKIs at 25% and untrimmed ones at 47%, which leaves about one year of kernel and firmware growth before the 60% line. The ESP can only grow by reinstalling, and 4 GiB is 0.4% of a 1 TB disk.

In the VM, a 4 GiB ESP held 130 MiB after install, 259 MiB with two UKIs and 388 MiB with three; five upgrades in a row (on a 2 GiB ESP) stayed at 259 MiB once each had booted.

**XBOOTLDR doesn't help.** An extended boot loader partition would hold the UKIs off the ESP, which matters when a vendor-made ESP is too small to grow. kiln partitions the disk itself and can make the ESP the size it needs, and a second FAT partition would only add a mount and a type GUID to keep track of. bootc writes UKIs to the ESP it is given.

## Encryption

One LUKS2 volume on partition 2:

- **Cipher** `aes-xts-plain64` with a 512-bit key (AES-256 in XTS), cryptsetup 2.8's default.
- **Key derivation** argon2id, cryptsetup's default, benchmarked on the device at format time.
- **Sector size** 4096 bytes, so encryption works in the NVMe drive's native block size.
- **Keyslot 0** is the passphrase, typed at the console when the machine boots.
- **Keyslot 1** is a recovery key (`systemd-cryptenroll --recovery-key`), made by the installer. It waits in `/var/lib/kiln/recovery-key`, readable by root only, until `kiln-recovery-key` has saved it to the owner's password manager; making another replaces it. systemd-cryptenroll derives it with PBKDF2, not argon2id: the key is random and long, so a memory-hard derivation adds nothing.
- **Discard** is a persistent flag in the LUKS2 header (`cryptsetup open --allow-discards --persistent` at install), so TRIM reaches the SSD however the volume is unlocked. The gpt-auto root ignores `rd.luks.options=`, so it can't go on the command line. Btrfs sees a device that discards and turns on `discard=async` by itself. That reveals which blocks are free, which kiln accepts for an SSD's lifetime and speed.

No TPM or FIDO2 keyslot: [architecture.md](../architecture.md) keeps unlocking to a typed passphrase.

## Btrfs

The filesystem inside LUKS is Btrfs, labelled `root`. The composefs backend keeps everything it owns under the top-level subvolume, which the initramfs mounts at `/sysroot`:

| Path in the filesystem | What it is | Mounted at |
|------------------------|------------|------------|
| `/composefs/` | The object store and EROFS images of every deployment | (read through composefs) |
| `/state/deploy/<digest>/` | Each deployment's merged `/etc` and origin | `/etc` (bind) |
| `/state/os/default/var/` | `/var`, shared by every deployment | `/var` (bind) |
| `/state/os/default/var/swap/` | A subvolume of its own, holding the swapfile | `/var/swap` (as part of `/var`) |

kiln adds one subvolume, for swap: a swapfile can't live in a subvolume that is snapshotted, and Btrfs needs the file NOCOW. Nested inside `/var`, it needs no mount of its own. No other subvolumes: there are no snapshots to exclude things from (rollback is the composefs backend's, not Btrfs's), and `/var/home` lives in `/var` with everything else.

**Mount options** come from the sealed command line, so they are the same on every device: `rootflags=compress=zstd:1` in `/usr/lib/bootc/kargs.d/20-kiln-disk.toml`. Btrfs applies mount options to the whole filesystem, so `/sysroot`, `/etc` and `/var` all show `compress=zstd:1`. zstd level 1 is Fedora's default: it compresses text, logs and source well at little CPU cost, and data already compressed (media, the composefs objects of compressed files) is detected and stored as is.

## Swap

- **zram** from Fedora's `zram-generator-defaults`: a compressed swap device in RAM, as large as RAM up to 8 GiB (8 GiB on the XPS's 32 GB), priority 100.
- **A swapfile** at `/var/swap/swapfile`, 8 GiB, priority 10, so the kernel uses it only once zram is full. It catches the overflow of a memory-heavy build or a VM that would otherwise be killed by systemd-oomd.

The image makes the swapfile, not the installer: on first boot, `kiln-swapfile.service` runs `/usr/libexec/kiln/make-swapfile`, which creates the `/var/swap` subvolume and the file with `btrfs filesystem mkswapfile`, and `var-swap-swapfile.swap` turns it on. On later boots the file exists and the service is skipped. Its size is `make-swapfile`'s `SIZE`, which applies to devices that don't have a swapfile yet.

Hibernation is off for now. A hibernation image needs a swapfile at least as large as RAM in use and a resume offset on the command line, which a sealed UKI would have to carry for every device. When it is wanted, the swapfile can grow without repartitioning:

```bash
swapoff /var/swap/swapfile
rm /var/swap/swapfile
btrfs filesystem mkswapfile --size 32g /var/swap/swapfile
swapon /var/swap/swapfile
```

## Changing it later

| Choice | Cost to change |
|--------|----------------|
| ESP size | Reinstall: the ESP is first on the disk and the LUKS volume follows it. Growing it means shrinking Btrfs, LUKS and the partition, which kiln won't do in place |
| Partition types | A `sfdisk --part-type` on a running system; nothing else depends on them except discovery at boot |
| LUKS2 cipher or key size | `cryptsetup reencrypt`, online, hours for a full disk |
| LUKS2 passphrase or recovery key | `cryptsetup luksChangeKey`, or `systemd-cryptenroll` to replace the recovery key; seconds |
| Discard | `cryptsetup refresh --persistent` with or without `--allow-discards`; seconds |
| Btrfs compression | A new karg in an image; existing data stays as written until rewritten (`btrfs filesystem defragment -czstd`) |
| Subvolumes | `btrfs subvolume create` and moving data; no reinstall |
| Swapfile size | `swapoff`, remake, `swapon`; seconds |
| Filesystem (Btrfs to something else) | Reinstall |
