# Reboot a device unattended

Reboot a kiln device that no one is sitting at, such as when an agent applies an update, without typing the disk passphrase. The disk unlocks once from the TPM, and the device comes up at the login screen rather than the owner's desktop: unlocking the disk this way proves nothing about who is at the keyboard.

## How it works

`/usr/libexec/kiln/unattended-boot arm` enrolls a TPM2 key for the root volume, bound to PCR 7 (the Secure Boot policy, which kiln updates don't change). Enrolling needs an existing key for the volume, which it reads from stdin.

On the next boot the initrd unlocks the volume with that TPM2 key. Early in the real root, `kiln-unattended-boot.service` runs `unattended-boot disarm`, which:

1. turns autologin off for this boot, by leaving a file that `sddm.service` binds over `/etc/sddm.conf.d/kiln-autologin.conf`;
2. wipes every TPM2 key from the volume, and fails if one is left.

The TPM2 key lives for one boot. Any boot that finds one enrolled ends at the login screen, whoever unlocked the disk.

## Before the first unattended reboot

Give the root volume a key for unattended use, in a keyslot of its own, so it can be removed without touching the owner's passphrase or recovery key. Generate it on the machine that will arm reboots, store it in the owner's secret store, and add it at the device's console, where `cryptsetup` asks for an existing passphrase:

```bash
sudo cryptsetup luksAddKey /dev/disk/by-partlabel/root /run/unattended-key
```

`/run/unattended-key` is the new key, copied there root-only (`umask 077`) for the moment it takes. Delete it afterwards.

The firmware must also boot without a key press. A Dell with "Adapter Warnings" on stops every boot on a charger below the shipped wattage and waits for a key, so the reboot never reaches the TPM unlock. [Install step 2](install-on-bare-metal.md#2-set-up-the-firmware) turns it off. Where it is still on, turn it off in Setup (F2), Advanced, or reboot unattended only on a full-power charger.

## Reboot

Pipe the key to `arm --reboot` over SSH. It never touches the command line or a file outside `/run`:

```bash
fetch-unattended-key | ssh DEVICE sudo /usr/libexec/kiln/unattended-boot arm --reboot
```

`fetch-unattended-key` stands for whatever prints the key from the secret store.

To arm ahead of a reboot that something else starts, such as `bootc upgrade --apply`, leave out `--reboot`.

## After the reboot

Check the TPM2 key is gone and the login screen is up:

```bash
systemctl status kiln-unattended-boot.service
loginctl list-sessions
```

The owner logs in with their password as usual. Or, as root, let the display manager log the owner in as on any other boot:

```bash
sudo /usr/libexec/kiln/unattended-boot release
```

If someone has typed the password and logged in by then, this leaves their session as it is.

## Stop using it

Wipe the unattended key's keyslot (`cryptsetup luksKillSlot`) and delete the stored copy. The owner's passphrase and recovery key are untouched.
