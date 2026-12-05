# Spike: a sealed native-composefs fedora-bootc image under Secure Boot

**Result: it works on Fedora 45 with no blockers.** A fedora-bootc image built rootless boots in kiln's Secure Boot VM:

- **Backend.** It uses bootc's native composefs backend, with systemd-boot and a UKI signed by a db key. The UKI's command line carries the composefs digest.
- **Tampering a file.** Altering an object in the composefs repository makes reads of that file fail with EIO, even when fs-verity is re-enabled on the altered copy.
- **Tampering the UKI.** A UKI re-signed with a key outside db is refused by the firmware.

The example is [sealed-composefs/Containerfile](sealed-composefs/Containerfile), and [sealed-composefs/run.sh](sealed-composefs/run.sh) builds it, installs it and boots it.

## Versions

| Component | Version |
|-----------|---------|
| Base image | `quay.io/fedora/fedora-bootc:latest`, Fedora 45, version `45.20261204.0`, index `sha256:af8c13aa0d365ceb9bc82f0245da840e21efc9c95e9e809c572cf4bdc1d48cb4` |
| bootc | 1.17.1-1.fc45 |
| composefs | 1.0.8-7.fc45 |
| systemd, systemd-boot-unsigned | 262.2-1.fc45 |
| kernel | 7.3.6-300.fc45 |
| Build host | podman 5.8.9 (rootless), QEMU 10.2.2, edk2-ovmf 20260812, swtpm 0.10.2 |
| Keys | the VM harness's RSA-4096 test PK/KEK/db (`bin/kiln-keys test`) |

## Build sequence

The shape follows bootc's [sealed images guide](https://github.com/bootc-dev/bootc/blob/v1.17.1/docs/src/building/bootc-sealed-images.7.md) and bootc's own `Dockerfile` at v1.17.1. Each step is a stage in the Containerfile.

1. **`rootfs`**, from the pinned base image:
   - Install `systemd-boot-unsigned` and remove `bootupd` and `shim-x64`. The firmware trusts kiln's db key directly, so shim has no place in the chain.
   - Mark the image composefs-native: ship `/usr/lib/composefs/setup-root-conf.toml` (empty is fine) and delete `/usr/lib/ostree/prepare-root.conf`. `bootc install` then picks the composefs backend without `--composefs-backend`.
   - Ship `/usr/lib/bootc/kargs.d/10-rootfs-rw.toml` with `kargs = ["rw"]` (see [the rw karg](#a-sealed-image-needs-rw-in-kargsd)), and install configuration with `bootloader = "systemd"` and a btrfs root.
   - Regenerate the initramfs with `dracut --force`. The base image's dracut configuration already includes bootc's `51bootc` module, which copies `setup-root-conf.toml` into the initramfs.
2. **`tools`**, from `rootfs`: add `systemd-ukify` and `sbsigntools`. Starting from `rootfs` means `bootc container ukify` is the image's own bootc.
3. **`sdboot-signed`**: `sbsign` the systemd-boot binary with the db key, passed as a build secret.
4. **`kernel`**: `bootc container split-kernel-and-rootfs` writes `vmlinuz` and `initramfs.img` to `/kernel/<kver>/`.
5. **`rootfs-split`**, the final rootfs:
   - Copy in the signed systemd-boot.
   - Split the kernel out again, discarding it, so the final image doesn't carry the kernel or initramfs; they live in the UKI. The split moves files by rename, so its output has to be on the same filesystem: a tmpfs mount fails with `EXDEV`.
   - Run `bootc container lint --fatal-warnings`.
6. **`split`**: `FROM scratch` and `COPY --from=rootfs-split / /`, plus the labels `containers.bootc=1` and `ostree.bootable=true`. See [Flatten before computing the digest](#flatten-before-computing-the-digest).
7. **`uki`**: run `bootc container ukify --rootfs /target --kernel-dir /kernel/<kver> -- --signtool sbsign …` with `split` bind-mounted at `/target`. It computes the digest, reads `kargs.d`, and runs ukify, which signs the UKI. `--write-dumpfile-to` keeps a dumpfile for debugging digest mismatches.
8. **Final**: `FROM split`, then copy the UKI to `/boot/EFI/Linux/<kver>.efi`. `/boot` is outside the composefs digest; the UKI's own signature covers it.

The resulting UKI's command line:

```text
console=tty0 console=ttyS0,115200n8 rw composefs.digest=v1-sha512-12:<128 hex> composefs=<128 hex>
```

`composefs.digest=` names the EROFS V1 image. The bare `composefs=` argument is the V2 fallback that bootc 1.17 writes for older clients ([bootc-composefs(7)](https://github.com/bootc-dev/bootc/blob/v1.17.1/docs/src/bootc-composefs.7.md#erofs-formats)). There is no `root=`.

### Build-time secrets

`db_key` and `db_cert` sign systemd-boot and the UKI, and `console_hash` sets the spike user's password. They are passed with `podman build --secret`, so none of them is in a layer, a build argument or the build log. They are used only in stages the final image doesn't inherit from, apart from the user's password hash in `/etc/shadow`, which is spike-only.

### Installation

`bootc install to-disk` needs real root: rootless podman fails with "/proc/1 is owned by 65534, not zero". To keep the build host rootless, `run.sh` saves the image as an OCI archive and boots a Fedora 45 Cloud guest in the Secure Boot harness, with a blank second disk (`bin/kiln-vm-x86 start --extra-disk`). The guest fetches the archive over HTTP from the host, `podman load`s it, and runs `bootc install to-disk --wipe` onto that disk. The installed disk then boots in a fresh VM whose firmware variables hold only the test hierarchy and Microsoft's certificates.

`to-disk` wrote a BIOS boot partition (1 MiB), an ESP (2 GiB, `EFI-SYSTEM`) and a btrfs root typed "Linux root (x86-64)". It installed systemd-boot to the ESP, and the UKI to `EFI/Linux/bootc/bootc_composefs-<digest>.efi` with a type #1 entry (`uki` key) in `loader/entries/`. The layout kiln actually needs, an ESP and LUKS2 + btrfs, belongs to the layout and kickstart nodes.

## Findings

### Flatten before computing the digest

The first build's UKI failed at install:

> The UKI '7.3.6-300.fc45.x86_64.efi' embedded composefs= digest (…) doesn't match any of 4 supported xattr filtering mode/EROFS format version combinations.

The dumpfiles differed only in directory mtimes, such as `/etc/alternatives` and `/etc/avahi`:

- **Build time.** `ukify` reads the stage's merged overlay view, where these directories carry the time of the step that touched them.
- **Install time.** bootc imports the image from its layer tarballs. Those layers have no entry for the directories, because the build steps that created and deleted files in them left only an mtime change, which the layer diff doesn't record.

Upstream hit the same thing: bootc commit `082fa3e9` shows the same `/etc` and `/var` mtime diffs, and commit `4301c897` moved bootc's CI to a from-scratch rootfs because "we don't have the mtime issue". Flattening the final rootfs into one `FROM scratch` layer fixed it. Capabilities and hardlinks survive the copy: `getcap /usr/bin/newuidmap` still gives `cap_setuid=ep`, and `/usr/bin/ls` still has two links.

The rule: **the digest has to be computed from a tree that the final image's layers reproduce exactly.** No build step after the digest may change anything outside `/boot`.

### Where rechunking goes

It follows from that rule that rechunking has to run **before** the digest is computed, and the digest has to be computed from the rechunked tree. The UKI is added afterwards as a layer that touches only `/boot`.

A rechunker that writes every directory explicitly also avoids the mtime problem above, so it can replace the flattening step. The spike image is a single 2.3 GB layer, which is fine for a spike and bad for updates; the rechunking node (#60) should take it from here.

### A sealed image needs `rw` in kargs.d

The first boot that got past the digest came up with the root partition mounted read-only. `/etc` and `/var` are bind mounts from it and inherited that, so logind, NetworkManager, sshd-keygen and sudo all failed. The cause:

- A sealed UKI's command line comes only from `/usr/lib/bootc/kargs.d`.
- `systemd-gpt-auto-generator` mounts the root partition read-only unless the command line says `rw`.
- `systemd-remount-fs` can't fix it afterwards, because `/` is an overlay.

bootc's own images ship `kargs.d/10-rootfs-rw.toml` with `kargs = ["rw"]`, but the sealed images guide doesn't mention it. With it, `/etc` and `/var` are read-write and no unit fails.

`/sysroot` itself stays read-only, as intended.

### How root is found

The command line has no `root=` (and can't: it is identical on every device). `to-disk` types the root partition with the discoverable-partitions GUID, systemd-boot sets `LoaderDevicePartUUID`, and the initramfs's `systemd-gpt-auto-generator` mounts it ("Mounting sysroot.mount - Root Partition"). This is the mechanism the LUKS2 layout has to keep working: the LUKS partition needs the root partition type, so gpt-auto finds and unlocks it.

### Evidence from the booted guest

| Check | Result |
|-------|--------|
| `mokutil --sb-state` | `SecureBoot enabled` |
| `/sys/kernel/security/lockdown` | `none [integrity] confidentiality` |
| `getenforce` | `Enforcing` |
| `bootc status` | `composefs: {bootType: Uki, bootloader: systemd, missingVerityAllowed: false, verity: 81c9c683…}`, `ostree: null` |
| `/proc/cmdline` | `… rw composefs.digest=v1-sha512-12:81c9c683… composefs=4f62e868…` |
| `findmnt /` | `composefs:81c9c683…`, overlay with `ro,metacopy=on,redirect_dir=on,verity=require` |
| `/etc`, `/var` | btrfs bind mounts of `state/deploy/<digest>/etc` and `state/os/default/var`, both `rw` |
| `fsverity measure` on the EROFS image | `sha512:81c9c683…`, equal to the `composefs.digest=` value |
| `/usr/bin/hostname` in the image's dump | `ed/cdecf065…` (the backing object) |
| `fsverity measure` on that object | `sha512:edcdecf065…`, its own name; `lsattr` shows `Verity` |
| `systemctl --failed` | none |

`fsverity measure /usr/bin/hostname` returns "Inappropriate ioctl for device": overlayfs doesn't pass the ioctl through, so a `/usr` file is measured at its backing object.

`fsverity-utils` isn't in the image. It was added with `bootc usr-overlay` and `dnf install`, which also shows that transient package installs work on a sealed system; the change disappears at reboot.

The kernel logs `SELinux: Context unconfined_u:object_r:invalid_bootcinstall_testlabel_t:s0 is not valid` when `bootc status` runs. It has no visible effect; not investigated.

### Tampering

Each attack ran as root on the booted guest, which first had to `mount -o remount,rw /sysroot`.

1. **An altered object without fs-verity.** One byte of the object backing `/usr/bin/hostname` was changed, and the object replaced with the copy, without fs-verity. After a reboot, `/usr/bin/hostname` gave `Input/output error`, and the kernel logged `overlayfs: lower file 'cdecf065…' has no fs-verity digest`.
2. **The same copy with fs-verity enabled** (`fsverity enable --hash-alg=sha512`). After a reboot, `Input/output error` again, with `overlayfs: lower file 'cdecf065…' has the wrong fs-verity digest`.
3. **The UKI re-signed with a key outside db.** The UKI was stripped with `sbattach --remove` and re-signed with a fresh `CN=rogue` key. At the next boot, systemd-boot logged `Error loading EFI binary \EFI\Linux\bootc\bootc_composefs-….efi: Access Denied`, and the firmware fell through to its boot menu.

Root on a running system can still break the boot or change `/etc` and `/var`; the seal guarantees that `/usr` is exactly what was signed, or that it fails loudly.

### Upstream support versus Fedora 45

- **bootc 1.17.1 (in Fedora 45)** documents the composefs backend as supported and covered by its stability guarantees. That includes sealed UKIs with systemd-boot, `bootc container ukify`, `split-kernel-and-rootfs` and `compute-composefs-digest`. The experimental parts are `grub-cc`, UKI addons and unified storage; kiln uses none of them.
- **Btrfs** is "expected to work but is not tested" upstream. It worked here, and the kernel reports `Btrfs loaded, zoned=yes, fsverity=yes`.
- **What kiln has to do itself.** Fedora's `fedora-bootc` image is ostree-backed by default. The composefs marker, systemd-boot in place of bootupd/shim, the `rw` karg and the sealed build stages are all kiln's job.
- **Limitations upstream lists that matter later:**
  - no boot counting or `bootc-boot-complete.service` on composefs
  - `--root-ssh-authorized-keys` is ignored
  - logically bound images aren't installed
  - only the first ESP is used
  - no `bootc edit`

## Blockers

None.

## Open questions for later nodes

- **#54 lifecycle.** How `bootc upgrade` stages a new sealed UKI, and whether rollback restores the previous UKI. Nothing upgrades systemd-boot on the ESP after install: bootc's composefs backend has no bootupd, and the signed binary in `/usr` changes with the image.
- **#60 rechunk.** The rechunker that replaces the flattening step, and a check that the digest matches after it.
- **#68 layout and #69 kickstart.** Whether `to-filesystem` or Anaconda's bootc support can set up LUKS2 + btrfs with the root partition type, so gpt-auto still finds it. This spike used `to-disk` with no encryption.
- **#57 seal-build.** The release build should sign with the release db key. The UKI is 135 MB, so a 2 GiB ESP holds several deployments.
