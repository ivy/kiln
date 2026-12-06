# The sealed build

How `Containerfile`, `Containerfile.seal` and `bin/kiln-build` turn kiln's root filesystem into a sealed image, and what the seal does and doesn't cover. The keys are in [crypto-inventory.md](crypto-inventory.md); the sequence was worked out in [sealed-composefs.md](../spikes/sealed-composefs.md).

## Stages

| Stage | What it makes |
|-------|---------------|
| `pkg-<name>` | RPMs for each package kiln builds from `packages/` |
| `rootfs` | The whole OS: Fedora's, the COPRs' and RPM Fusion's packages, kiln's RPMs, `files/system`, Omarchy's setup, systemd-boot in place of bootupd and shim, and an initramfs regenerated with kiln's dracut configuration. The target `bin/kiln-build --sign none` stops at, unsealed |
| `tools` | `rootfs` plus systemd-ukify, so the UKI is built by the image's own bootc |
| `sdboot-signed` | systemd-boot signed with the db key |
| `kernel` | The kernel and initramfs, split out of `rootfs` |
| `rootfs-split` | `rootfs` with the signed systemd-boot and without the kernel and initramfs; `bootc container lint` runs here |
| `split` | `rootfs-split` flattened into one layer, so the digest bootc install computes from the layer agrees with the one computed during the build |

`Containerfile.seal` takes the rechunked `split`, `kernel` and `tools` as image IDs (`SPLIT`, `KERNEL`, `TOOLS`):

| Stage | What it makes |
|-------|---------------|
| `uki` | The UKI: kernel, initramfs and a command line carrying `composefs.digest=` of `SPLIT`, signed with the db key |
| `sealed` | `SPLIT` plus the UKI under `/boot/EFI/Linux/` |

## Rechunking

A sealed `bin/kiln-build` runs podman three times:
1. **`split`.** podman builds the root filesystem as it ships, along with `tools` and `kernel`.
2. **Rechunk.** The chunkah in `tools` (the base image's own) splits `split` into up to 64 layers by RPM package, with the base image's OSTree repository under `/sysroot` left out. podman loads the result from an OCI layout in a temporary directory.
3. **Seal.** podman builds `Containerfile.seal` from the rechunked image. So the composefs digest on the UKI's command line is the rechunked image's.

chunkah gives each file it can date from an RPM that package's build time as its modification time. Every other file and directory gets `SOURCE_DATE_EPOCH` at most, and `bin/kiln-build` sets that to the base image's creation time. Everything kiln's build writes is newer than that, so it all gets that one time, and a layer whose files haven't changed comes out byte for byte the same as in the last build. An update then downloads only the layers that changed ([rechunking.md](../spikes/rechunking.md) has the measurements).

The seal is built with `--no-cache`, about half a minute. podman's build cache leaves out of a step's key what a `from=` mount holds, so a cached `uki` step can seal one image with a UKI made for another (kiln#105). The `split`, `kernel` and `tools` stages share the Containerfile's cache, which has the same weakness for the package and RPM stages until the build host's buildah is 1.44 or later.

## Keys

The signing stages take the db key and certificate as build secrets (`db_key`, `db_cert`) and run with no network. Neither reaches a layer, a build argument or the build log: scanning every layer of a `podman save` and the log for the key's text finds nothing.

`bin/kiln-build --sign test` signs with `~/.cache/kiln/test-keys`, and `sudo bin/kiln-build --sign release` with `/var/lib/kiln/keys`. `KILN_SB_KEY_SOURCE` (the `SB_KEY_SOURCE` build argument) says how the key is read: `file`, the default, or `provider:NAME` for an OpenSSL provider such as `pkcs11`, where `db_key` holds the key's URI and both `systemd-sbsign` and ukify (`--signing-provider`) take it from there. Only `file` has been exercised; a provider also needs its token reachable from inside the build.

The kernel inside the UKI keeps Fedora's signature and isn't signed again: the UKI's own signature covers it.

## What the seal covers

The firmware verifies systemd-boot and the UKI against db. The UKI's command line, fixed at build time, names the composefs digest of the whole root filesystem: every file's content, metadata and extended attributes, `/etc` and `/var` as shipped included. The initramfs mounts the root through composefs with `verity=require`, so a file that doesn't match fails to read. `/boot` is outside the digest; what's there is covered by Secure Boot signatures instead.

The command line comes from `/usr/lib/bootc/kargs.d/` and nothing else, with one exception: systemd-stub, inside the signed UKI, appends `console=` for a serial console when the firmware's console output is one. In the VM that adds `console=uart,io,0x3f8 console=tty0`. A machine without a serial console gets nothing.

## Initramfs

The initramfs is regenerated in `rootfs` with `files/system/usr/lib/dracut/dracut.conf.d/50-kiln.conf`, which leaves out other vendors' GPU drivers (their firmware alone is over 120 MiB), network boot, remote storage, Clevis, LVM and MD RAID. That makes it 98 MiB and the UKI 116 MiB, against 263 MiB and 281 MiB generic. dracut logs `installing '/root' to '/root'` as an error: `/root` is a link to `var/roothome`, which tmpfiles creates at boot, and the initramfs doesn't need it.

## Reproducibility

Two builds of the same inputs give different digests. Built about half an hour apart with the package stages cached and the root filesystem built afresh, both images had the same 250,311 entries and the same package versions, and differed in:

- **20,553 timestamps**: files and directories that RPM scriptlets, Omarchy's setup and Python byte-compilation write during the build carry the time they were written. The digest covers modification times.
- **93 files' content**: caches and generated files that record when or in what order they were made: fontconfig caches, TeX formats and their logs, SGML catalogs, an icon and dnf's SQLite shared-memory file.

Package versions are a third source in general: the build installs from Fedora's, the COPRs', Tailscale's and RPM Fusion's repositories as they are at build time.

So a digest identifies one build, not a set of inputs. A device verifies the image it was given against the digest that image's signed UKI carries; nothing compares two builds. Rechunking clamps the build's timestamps before the digest is computed, which removes most of the variation in time stamps; the caches remain.
