# Spike: kdump on a sealed, encrypted kiln

Can kdump capture a crash on kiln without weakening kernel lockdown? Worked out on 2026-12-05 in kiln's Secure Boot VM (lockdown `[integrity]`, kiln's test keys beside Microsoft's), with kdump-utils 1.0.61, kexec-tools 2.0.32 and kernel 7.3.6-300.fc45.

## Answer

**Not yet.** Lockdown isn't the obstacle. Three things are:
- kdump-utils doesn't understand kiln's layout
- the ESP isn't mounted
- the crash kernel can't unlock the encrypted root

The first two have small fixes. The third needs the root's volume key handed to the crash kernel, which kdump-utils does only through a per-device crypttab option that kiln's boot has no place for. kdump stays off.

**pstore doesn't fill the gap yet either.** `systemd-pstore` is enabled and archives whatever the kernel leaves in `/sys/fs/pstore`, but Fedora's kernel has no pstore backend on by default. In the VM, `/sys/module/pstore/parameters/backend` is `(null)`. The UEFI backend is built in with `CONFIG_EFI_VARS_PSTORE_DEFAULT_DISABLE=y`, and turning it on (`efi_pstore.pstore_disable=0`) writes each oops into UEFI variables, in the firmware's NVRAM. kiln leaves it off. So a panic leaves the persistent journal up to the moment of the crash, and nothing of the panic itself.

## Lockdown and the kernel's signature

Under lockdown, `kexec_load` is refused and `kexec_file_load` accepts a kernel only if its signature verifies against the kernel's trusted keyrings (`.builtin_trusted_keys`, `.secondary_trusted_keys`) or `.platform`, which holds the firmware's db. In the VM:
- **The trusted keyrings** hold Fedora's module signing key and Fedora's IMA CA.
- **`.platform`** holds Microsoft's certificates and kiln's db certificate.
- **Fedora's kernel signing certificate is in none of them.**

So the UKI's kernel, signed by Fedora, fails: `kexec_file: Enforced kernel signature verification failed (-126)`.

The fix is to sign the kernel inside the UKI with kiln's db key, which booting doesn't need, since the UKI's signature covers it. The signature has to replace Fedora's, not sit beside it, because the kernel's PE verification reads only the first signature:

| Kernel | `kexec -s -l` under lockdown |
|--------|------------------------------|
| The UKI's, Fedora's signature | `Required key not available` |
| Fedora's signature, then kiln's db signature appended (`systemd-sbsign sign`) | `Required key not available` |
| Fedora's signature removed (`sbattach --remove`), then kiln's db signature | loaded (`/sys/kernel/kexec_loaded` = 1) |

In the `uki` stage of the `Containerfile`, that is: install `sbsigntools` in `tools`, copy the kernel to a tmpfs, run `sbattach --remove` and `systemd-sbsign sign` with the db key on the copy, and pass that copy to `bootc container ukify` with `--no-sign-kernel`. A test image built that way loaded the kernel under lockdown. Lockdown itself is unchanged: the kernel kdump loads is still one kiln signed.

## What else kdump-utils needs

With `crashkernel=2G-64G:256M,64G-:512M` in `kargs.d` (256 MiB reserved in the VM) and `auto_reset_crashkernel no` (a sealed UKI's command line can't change on the device), `kdump.service` failed three ways in turn:

1. **"Failed to detect kdump kernel location".** kdump looks for the UKI that booted (`StubImageIdentifier`) under `/boot`, `/boot/efi`, `/efi` or `KDUMP_BOOTDIR`. Nothing mounts the ESP on a running kiln system: `systemd-gpt-auto-generator` reaches `/dev/dm-0` and stops at "Couldn't identify a suitable partition table or file system". A drop-in for `kdump.service` that mounts the ESP named by `LoaderDevicePartUUID` read-only under `/run`, sets `KDUMP_BOOTDIR` to it, and unmounts it afterwards gets past this.
2. **"mkdumprd: failed to make kdump initrd".** For the default target `/var/crash`, mkdumprd computes the save path `/sysrootstate/os/default/var/crash` and an empty mount, because it doesn't know the composefs layout. An explicit target in `kdump.conf` gets past this: `btrfs /dev/mapper/root` and `path /state/os/default/var/crash`. `LABEL=root` doesn't work, because the LUKS2 header carries the same label and blkid resolves it to the encrypted partition.
3. **"Could not unlock the LUKS device. Failed to get logon key kdump-cryptsetup:vk-<UUID>".** The crash kernel unlocks an encrypted target with the volume key, which the running system must have linked into the kernel keyring when it unlocked the disk. kdump-utils arranges this with `kdumpctl setup-crypttab`, which adds `link-volume-key=@u::%logon:kdump-cryptsetup:vk-<UUID>` to that device's line in `/etc/crypttab`. kiln's root has no crypttab line: systemd-gpt-auto-generator unlocks it in the initramfs, which is inside the shared, signed UKI, and nothing device-specific can go on the UKI's command line ([disk-layout.md](../reference/disk-layout.md)).

## What would make it work

The volume key has to reach the keyring under the name kdump-utils looks for, without a device-specific command line. Two places could do it: the initramfs's unlock, if systemd-cryptsetup could link the key under a name derived from the device at unlock time, or a kdump-utils that finds the key under the name systemd-cryptsetup already uses. Neither exists in the versions above. Once one does, the three fixes here plus a crash test (`echo c > /proc/sysrq-trigger`, then a vmcore under `/var/crash`) are the work.
