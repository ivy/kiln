# Spike: the composefs backend's lifecycle

How bootc's native composefs backend behaves once the sealed image from [sealed-composefs.md](sealed-composefs.md) is installed: upgrades, rollback, garbage collection, `/etc` and `/var`, transient packages, signature enforcement, and installing onto LUKS2 + btrfs. Everything ran in kiln's Secure Boot VM (`bin/kiln-vm-x86`) with the same versions as that spike: Fedora 45, bootc 1.17.1, systemd 262.2, kernel 7.3.6.

**Result: no blockers.**
- **Upgrades:** five upgrades in a row leave the ESP and the composefs repository at a steady size, with no manual cleanup.
- **Rollback** works.
- **Signatures:** a `sigstoreSigned` policy is enforced on pull.
- **LUKS2:** a LUKS2 + btrfs root installed with `to-filesystem` boots on the sealed command line, found by partition type alone.

## Setup

- **Registry.** A `registry:2` container on the build host's loopback (`127.0.0.1:5050`), which the guest reaches through QEMU user networking as `10.0.2.2:5050`. The guest marks it insecure in `/etc/containers/registries.conf.d/`.
- **Generations.** The sealed spike's Containerfile takes a `generation` build argument. It is written to `/usr/lib/kiln-spike-generation`, `/etc/kiln-spike-edited.conf` and `/etc/kiln-spike-untouched.conf`, so each build differs in `/usr` and `/etc`.
- **Publishing.** [composefs-lifecycle/publish.sh](composefs-lifecycle/publish.sh) N builds generation N, sealed and signed for Secure Boot as before, and pushes it as `:N` and `:latest`.
- **The guest.** It started from the generation 0 install that [sealed-composefs/run.sh](sealed-composefs/run.sh) made.
- **Snapshots.** After each step, a snapshot recorded `bootc status`, `df /boot`, the UKIs in `/boot/EFI/Linux/bootc/`, the entries in `/boot/loader/entries/`, the count of `/sysroot/composefs/images`, the size of `/sysroot/composefs`, and the count of `/sysroot/state/deploy`.

## Upgrades and garbage collection

`bootc switch 10.0.2.2:5050/kiln-sealed-spike:latest` staged generation 1 in 9 seconds. Staging writes the new UKI to the ESP straight away; the second loader entry appears at shutdown. Then each generation was published, followed by `bootc upgrade` and a reboot:

| After | Booted | Rollback | ESP used | UKIs on ESP | Images | `/sysroot/composefs` | State dirs |
|-------|--------|----------|----------|-------------|--------|----------------------|------------|
| install | 0 | none | 130M | 1 | 4 | 2.1G | 1 |
| switch, staged | 0 | none | 259M | 2 | 8 | 2.3G | 2 |
| switch, booted | 1 | 0 | 259M | 2 | 8 | 2.3G | 2 |
| upgrade 1 | 2 | 1 | 259M | 2 | 12 | 2.5G | 3 |
| upgrade 2 | 3 | 2 | 259M | 2 | 12 | 2.5G | 3 |
| upgrade 3 | 4 | 3 | 259M | 2 | 12 | 2.5G | 3 |
| upgrade 4 | 5 | 4 | 259M | 2 | 12 | 2.5G | 3 |
| upgrade 5 | 6 | 5 | 259M | 2 | 12 | 2.5G | 3 |

- **The ESP holds exactly two UKIs, booted and rollback.** A UKI is 135,423,760 bytes (129 MiB). Each upgrade removes the UKI that falls out of the pair, so with a 2 GiB ESP there is room for about 15 UKIs.
- **Two loader entries.** They are type #1 entries with a `uki` key, in `loader/entries/bootc_<id>-45-{0,1}.conf`.
  - The newer deployment has sort key `bootc-<id>-0`, the older `-1`.
  - The name and sort key took the os-release `ID` (`fedora`) at first and `bootc` after the rollback below. bootc doesn't document either.
- **The composefs repository stops growing** at 12 images (the V1 and V2 EROFS images of each deployment, plus more) and 2.5G. Objects are shared between generations, so a generation that changes little costs little.
- **Three state directories under `/sysroot/state/deploy/`.** These are the booted, the rollback and one previous deployment's `/etc` and origin.

Garbage collection needs no manual step.

## `/etc` and `/var`

Before upgrading to generation 2, `/etc/kiln-spike-edited.conf` was changed to `local`, and `/etc/kiln-local.conf` and `/var/lib/kiln-spike/state` were created.

| File | After the upgrade to 2 | After the rollback to 5 |
|------|------------------------|-------------------------|
| `/etc/kiln-spike-edited.conf` (edited locally) | `local` | `local` |
| `/etc/kiln-spike-untouched.conf` (left alone) | `2` | `5` |
| `/etc/kiln-local.conf` (created locally) | present | present |
| `/var/lib/kiln-spike/state` | present | present |

- **`/etc` is a three-way merge per deployment**, as on OSTree:
  - A locally changed file keeps the local change.
  - An untouched file follows the new image.
  - A locally created file carries forward.
  - Each deployment keeps its own `/etc` (`state/deploy/<digest>/etc`), so rollback returns to that deployment's merged `/etc`.
- **`/var` is shared** (`state/os/default/var`) and persists across upgrades and rollback.

## Rollback

`bootc rollback` on generation 6 printed "Next boot: rollback deployment". After a reboot, generation 5 was booted and 6 was the rollback. The ESP and the repository didn't change size.

## Transient packages

`dnf install --transient tree` worked on the sealed system. `/usr` became an overlay with a writable upper layer, `tree` ran, and after a reboot it was gone. `bootc usr-overlay` followed by a plain `dnf install` does the same (sealed-composefs spike). Either way the composefs root is untouched: the overlay sits on top of it and disappears at reboot.

## Boot counting

There is none. bootc's entries carry no `+N` counter in their file names, and the image has no `bootc-boot-complete.service`, which [bootc-composefs(7)](https://github.com/bootc-dev/bootc/blob/v1.17.1/docs/src/bootc-composefs.7.md#limitations) lists as a limitation. systemd-boot itself supports it (`bootctl status` shows "Boot counting"), and `systemd-bless-boot.service` is present, but nothing uses them.

A bad upgrade therefore doesn't roll back on its own. Someone has to choose the older entry in the boot menu, or run `bootc rollback` from a working boot.

## Signature enforcement

The image has no `/etc/containers/policy.json`. The default lives at `/usr/share/containers/policy.json` (containers-common 0.70), and it is `insecureAcceptAnything` except for Red Hat's registries. So **kiln has to ship its own policy**; out of the box nothing is verified.

The test installed:
- a test sigstore public key (`skopeo generate-sigstore-key`, ECDSA P-256) at `/etc/pki/kiln-test/sigstore.pub`
- `use-sigstore-attachments: true` for the registry in `/etc/containers/registries.d/`
- this `/etc/containers/policy.json`:

```json
{"default": [{"type": "insecureAcceptAnything"}],
 "transports": {"docker": {"10.0.2.2:5050": [{"type": "sigstoreSigned", "keyPath": "/etc/pki/kiln-test/sigstore.pub", "signedIdentity": {"type": "matchRepository"}}]}}}
```

Results:
1. **Unsigned generation 7, `bootc upgrade`: refused**, and nothing was staged:

   ```text
   error: Upgrading composefs: Checking if image 10.0.2.2:5050/kiln-sealed-spike:latest is pulled: Getting container info: Opening image docker://10.0.2.2:5050/kiln-sealed-spike:latest: failed to invoke method OpenImage: A signature was required, but no signature exists
   ```

2. **Signed generation 7, `bootc switch …:signed`: accepted**, staged and booted. Signing used `skopeo copy --sign-by-sigstore-private-key … --sign-identity 10.0.2.2:5050/kiln-sealed-spike:signed`, storing the signature as a `sha256-<digest>.sig` attachment. `bootc upgrade --check` then ran clean under the policy.

The composefs backend pulls through containers/image, which enforces `policy.json`, so the trust-policy node can rely on it.

Two details for that node:
- The identity the signature names must match the reference the device pulls by, so sign the `ghcr.io/ivy/kiln` reference devices use.
- `skopeo copy` re-wrote the manifest, so the signed tag's digest (`0fcb3c94…`) differs from the unsigned push's (`fb4be5e3…`). The composefs digest in the UKI is unaffected, because it covers file content, not the manifest.

## What install lays down, and LUKS2 with `to-filesystem`

**`bootc install to-disk`** (sealed-composefs spike) makes three partitions:
- a 1 MiB BIOS boot partition
- a 2 GiB ESP labelled `EFI-SYSTEM`
- a btrfs root typed "Linux root (x86-64)"

**`bootc install to-filesystem`** onto a pre-partitioned disk, done in a throwaway Fedora Cloud guest with the target as its second disk:

```bash
sfdisk --label gpt /dev/vdb <<'PT'
size=2GiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name=EFI-SYSTEM
type=4F68BCE3-E8CD-4DB1-96E7-FBCAF984B709, name=root
PT
mkfs.vfat -F 32 -n EFI-SYSTEM /dev/vdb1
cryptsetup luksFormat --type luks2 /dev/vdb2      # test passphrase
cryptsetup open /dev/vdb2 root
mkfs.btrfs -L root /dev/mapper/root
mount -o compress=zstd /dev/mapper/root /var/mnt/target
mount /dev/vdb1 /var/mnt/target/boot
podman run --rm --privileged --pid=host -v /var/lib/containers:/var/lib/containers -v /dev:/dev \
  -v /var/mnt/target:/target --security-opt label=type:unconfined_t <image> \
  bootc install to-filesystem --root-mount-spec="" --target-imgref <ref> /target
```

**What it needs:**
- The ESP mounted at the target's `/boot`. bootc found it there and installed systemd-boot (`EFI/systemd/systemd-bootx64.efi` and the fallback `EFI/BOOT/BOOTX64.EFI`), `loader/loader.conf`, one entry and the UKI.
- `--root-mount-spec=""` so no `root=` is written. A sealed UKI couldn't carry one anyway.
- The LUKS2 partition typed as the root partition, so systemd's discoverable-partitions logic finds it.

**Boot:**
- `systemd-gpt-auto-generator` waited for `/dev/gpt-auto-root`, systemd-cryptsetup asked "Please enter passphrase for disk" on the console, and the system came up. There was no `/etc/crypttab`, `rd.luks.*` or `root=`.
- Secure Boot was enabled, the cipher was LUKS2 `aes-xts-plain64` with a 512-bit key, and no units failed.
- `/sysroot`, `/etc` and `/var` are on `/dev/mapper/root`.

**Finding for the layout node:** the `compress=zstd` used at install time isn't on the booted mount (`/sysroot` shows no `compress`), because a sealed command line has nowhere per-device to put `rootflags`. The options are a generic `rootflags=compress=zstd` in `kargs.d` (the same on every device, so it can be sealed), or `btrfs property set <path> compression zstd` on the installed tree. Settle it in #68 with a measurement.

## For later nodes

- **#63 trust policy:** enforcement works. Ship `/etc/containers/policy.json` and a `registries.d` entry with `use-sigstore-attachments: true`, and sign with `--sign-identity` matching the device's pull reference.
- **#68 layout and #69 kickstart:**
  - The partitioning in the previous section works: an ESP plus LUKS2 typed as root, with btrfs inside and `to-filesystem --root-mount-spec=""`.
  - Decide how zstd compression applies after install.
  - A 2 GiB ESP holds the two UKIs (259M) with plenty of room.
- **#59 diagnostics and the runbook:** with no automatic rollback, the recovery path is the systemd-boot menu (the older entry) or `bootc rollback`. Document both.
- **#65 dev loop:** `dnf install --transient` and `bootc usr-overlay` both work on a sealed system.
- **Open:** nothing updates systemd-boot on the ESP after install. `bootctl` didn't change it here, because every generation shipped the same systemd-boot. When a systemd update changes it, find out whether bootc copies the new one; until then plan on `bootctl update` (with the binary already signed in the image).
