# What a device refuses

The guarantees that hold because something says no, as [test-negative](../../install/test-negative) checks them in the Secure Boot VM ([test-an-image-in-the-vm.md](../how-to/test-an-image-in-the-vm.md#check-what-it-refuses)). The results are from 2026-12-07 on the VM `bin/kiln-acceptance` installed and [test-lifecycle](../../install/test-lifecycle) upgraded, with bootc 1.17.1, skopeo 1.25.1 and containers-common 0.70.0. The keys involved are in [crypto-inventory.md](crypto-inventory.md).

## A tampered file

The booted system's files are composefs objects in `/sysroot/composefs/objects`, and the overlay that mounts them requires fs-verity (`verity=require`) and checks each object's digest against the one the composefs image records. With one object, the bytes of `/usr/share/licenses/bash/COPYING`, swapped on disk for other bytes as root:

- reading the file fails with `Input/output error`, and the kernel logs `overlayfs: lower file '<object>' has no fs-verity digest`;
- with fs-verity enabled on the other bytes, reading still fails, and the kernel logs `has the wrong fs-verity digest`;
- once the object is back, the file reads again.

## Images not signed by kiln

The device's `/etc/containers/policy.json` accepts the repository it follows only with a sigstore signature from kiln's image keys, and rejects the rest of that registry. `bootc switch` to the repository it follows, with the image's own amd64 manifest altered by one annotation:

| The altered image | `bootc switch` |
|-------------------|----------------|
| unsigned | refused: `OpenImage: A signature was required, but no signature exists` |
| signed with a key the device doesn't trust | refused: `OpenImage: cryptographic signature verification failed: invalid signature when validating ASN.1 encoded signature` |

Either way nothing is staged and the device still follows `stable`.

Signatures attach to manifests, and the device verifies the one for the image it runs. An unsigned index that names an image kiln signed is accepted: the bytes the device runs are still kiln's, under any tag in the repository. Which of kiln's images a tag names is the registry's to guard, which is what promotion does.

## A downgrade

`bin/kiln-promote --rehearse` refuses a release older than the one `stable` names, before it looks at the device: `45.20261207.0 is older than stable's 45.20261207.6: a downgrade is never promoted`, and `stable` doesn't move.

bootc itself doesn't compare versions. A device that follows `stable` upgrades to whatever `stable` names, so when `stable` named a Fedora 44 build after a Fedora 45 one, `bootc upgrade` took the device back to Fedora 44 ([device-lifecycle.md](device-lifecycle.md)). Promotion is where downgrades stop.

## Firmware that doesn't trust the boot chain

The installed disk, signed with the test db key, booted as a second VM whose firmware enrolls only kiln's release hierarchy (`keys/release`), through a copy-on-write overlay:

```text
BdsDxe: failed to load Boot0002 "UEFI Misc Device" from PciRoot(0x0)/Pci(0x1,0x0): Access Denied -- rejected probably by Secure Boot
BdsDxe: No bootable option or device was found.
```

The firmware refuses systemd-boot, so no UKI is reached and no passphrase is asked for.

## Reinstalling

Installing again onto the same disk goes through the same network install: the firmware's next boot is sent to the provisioning server's shim, as a device with an OS is sent there from its boot menu. The installer lists the disks and erases one only when its serial number is typed, exactly as on a blank disk; then it asks for a new passphrase and password and shows a new recovery key. The result boots, and passes the same checks as a first install.
