# Install on bare metal

Install kiln on a laptop in person, over the network, with someone on the build host watching provisioning. Each step says what to expect, what to do when it goes wrong, and whether it can be undone. Everything before the installer's password question can be undone; that question is the last thing before the disk is erased.

Machine-specific values (the gateway, its LAN address, the device's hostname, the network adapter) stay in the operator's own notes, not here. Below, `GATEWAY` is the gateway as `ssh` names it, `LAN_ADDR` its address on the target's LAN, `NAME` the device's hostname, and `DEVICE_ADDR` the address the gateway's DHCP gives the target. Commands run on the build host from a kiln checkout unless they say otherwise. The firmware steps were written for the [Dell XPS 13 DX13260](../hardware/dell-xps-13-dx13260.md); other machines name their menus differently.

Four secrets are made during the install. Each goes straight into the owner's password manager (1Password), and none is typed anywhere but the machine itself or printed to a log:

| Secret | Made at | Used for |
|---|---|---|
| Disk passphrase | [step 4](#4-answer-the-installers-questions) | Unlocking the disk at every boot |
| Owner's password | [step 4](#4-answer-the-installers-questions) | Logging in, `sudo` |
| Recovery key | [step 7](#7-save-the-recovery-key) | Unlocking the disk if the passphrase is lost |
| Firmware setup password | [step 9](#9-set-the-firmware-setup-password) | Changing firmware settings |

## Before the day

- **A release verified in the VM.** The release to install has passed `install/test-in-vm --release IMAGE@DIGEST TRACK` ([test-an-image-in-the-vm.md](test-an-image-in-the-vm.md)), or `bin/kiln-acceptance` on its rehearsal.
- **The gateway prepared once**, as [provision-over-the-network.md](provision-over-the-network.md#before-the-first-install) describes: sshd's `GatewayPorts`, the firewall port, and the boot URL. A firmware with no field for a boot URL, like the XPS 13's, needs the gateway's DHCP to hand it out; turn that option on for the install window only.
- **A wired adapter the firmware can drive.** The XPS 13 has no Ethernet port, and its firmware drives only Realtek USB adapters (RTL8152, RTL8153, RTL8156 or RTL8157, or one rebadged with a Realtek ID; see [USB network adapters in firmware](../hardware/dell-xps-13-dx13260.md#usb-network-adapters-in-firmware)). An ASIX adapter won't appear as a boot device.
- **The password manager open** on a phone, ready to generate the disk passphrase and to save each secret above.
- **The machine on AC power.** A weak charger makes some firmware warn and wait at boot.

## 1. Start serving

Nothing on the machine changes in this step.

```bash
bin/kiln-kickstart >ks.cfg
bin/kiln-provision up --gateway GATEWAY --lan LAN_ADDR --kickstart ks.cfg
bin/kiln-provision status
```

Expect `kiln-provision: serving http://LAN_ADDR:8088/ ; boot http://LAN_ADDR:8088/fedora/EFI/BOOT/BOOTX64.EFI`, and `status` showing the server, the tunnel, and the gateway listening on `LAN_ADDR:8088`. `kiln-kickstart`'s header lists the options: the image, the track, the bootstrap key and its lifetime.

From here on, the person on the build host follows the installer's reports in `~/.cache/kiln/provision/http.log`: each `GET /report?stage=...` line names the stage the installer reached and the firmware's Secure Boot state (`SecureBoot`, `SetupMode`, `PK` and whether the firmware trusts kiln's db certificate, `kiln=yes`).

If it fails:

- **The forward listens on loopback, not `LAN_ADDR`:** `up` stops and says so. Set `GatewayPorts clientspecified` on the gateway.
- **The CHECKSUM isn't signed by Fedora, or the ISO doesn't match:** `up` refuses to serve. Delete the files in `~/.cache/kiln/images` and run `up` again.

## 2. Set up the firmware

Every change here can be undone in the same menus.

Press F2 at power-on for firmware setup:

1. **Advanced: turn on "IPv4 HTTP Support".** It's off by default, and HTTP boot entries don't appear without it.
2. **Advanced: turn off "Adapter Warnings".** On a charger below the shipped wattage, the warning stops every boot until someone presses a key, so an [unattended reboot](reboot-unattended.md) never reaches the disk unlock. Linux can't change this option on the XPS 13 ([hardware page](../hardware/dell-xps-13-dx13260.md#power-suspend-and-thermal)), so it's set here.
3. **Secure Boot: choose a route.** The installed system boots only if the firmware's db holds kiln's db certificate. Fedora's installer boots on Microsoft's certificates either way.
   - **The keys can be cleared** (Expert Key Management, Custom Mode, delete all keys, leaving no platform key): the installer enrolls kiln's db, KEK and PK, keeps Microsoft's certificates, and Secure Boot is enforced from the first boot. Use this route when the firmware allows it.
   - **The keys can't be cleared**: turn Secure Boot off. The installer says so and installs, kiln boots unverified, and [step 8](#8-enroll-kilns-keys-if-secure-boot-was-off) enrolls the key afterwards. The XPS 13 at BIOS 1.6.0 takes this route: it refused "Delete All Keys" with Secure Boot on and off, and put Dell's platform key back.
   - **Secure Boot on with the factory keys**: the installer stops before erasing anything ("Secure Boot has the factory keys, so kiln wouldn't boot. Nothing was changed."). Come back here and pick one of the routes above.
4. Save and exit.

If it fails:

- **The changes aren't accepted** ("The changes to the Secure Boot configuration were not accepted"): take the second route. Firmware sometimes accepts key changes only once a setup password is set; that is untested on the XPS 13. To try it, set the password first ([step 9](#9-set-the-firmware-setup-password)) and clear the keys again.
- **A key change breaks booting:** "Reset All Keys" in Expert Key Management restores the factory keys.

## 3. Boot the installer over HTTP

Connect the adapter to the gateway's LAN, power on, and press F12 for the one-time boot menu. Choose the adapter's IPv4 HTTP entry ("Onboard NIC (IPV4 HTTP)" on the XPS 13).

Expect the firmware to fetch Fedora's shim, then a GRUB menu whose default entry installs with the Kickstart, then Fedora's installer in text mode. The installer switches to its sixth console for its questions (Ctrl+Alt+F6 returns to it). The first report, `stage=start`, appears in the server's log.

If it fails, try each of these in turn:

- **No HTTP entry in F12:**
  - Check that IPv4 HTTP Support is on.
  - Check that the adapter's chip is Realtek: `lsusb` on another machine shows `0bda:` or a rebadged ID from the hardware page.
  - Try another USB-C port.
  - For a dock or an adapter behind Thunderbolt, turn on Thunderbolt boot support and pre-boot modules.
- **The entry fails with a DHCP or timeout error:** the gateway's DHCP isn't handing out the boot URL. Check that the install-window option is on, and that `bin/kiln-provision status` shows the gateway listening.
- **No wired option works: Wi-Fi HTTP boot.** Look in F12 for a Wi-Fi HTTP entry. On the XPS 13 none is expected: its firmware has no Wi-Fi network settings ([HTTP boot over Wi-Fi](../hardware/dell-xps-13-dx13260.md#http-boot-over-wi-fi)).
- **Nothing boots over the network: a USB drive.**
  1. Write Fedora's netinstall ISO from `~/.cache/kiln/images` to a USB drive.
  2. Boot it with F12.
  3. In GRUB, press `e` on the install entry and add `inst.ks=http://LAN_ADDR:8088/ks.cfg inst.text` to the `linux` line.

  Provisioning stays up to serve the Kickstart, and the Wi-Fi or a working adapter has to reach `LAN_ADDR`.
- **Secure Boot refuses the installer:** the firmware's db lacks Microsoft's UEFI CA. Turn "Enable Microsoft UEFI CA" back on, or reset the keys.

## 4. Answer the installer's questions

On its sixth console, the installer:

1. **Shows the Secure Boot state** it found: "the firmware trusts kiln's keys", "the firmware has no keys; enrolling kiln's, with Microsoft's", or "off, and the firmware doesn't trust kiln's keys yet".
2. **Lists the disks** with their size, model and serial number, and asks for the serial number of the one to erase. Typing it is the confirmation. Nothing has been written yet: to stop here, power off.
3. **Asks for the disk passphrase**, twice, without echoing. Generate it in the password manager and save it there first, then type it.
4. **Asks for the owner's password**, twice. Save it in the password manager, then type it. **The disk is erased as soon as this answer is accepted.**

Then it partitions and encrypts the disk, pulls the image, verifies its signature, and installs it. The server's log shows `stage=pull-retry-N` if the registry is slow to answer. When it's done, the machine reboots into kiln.

If it fails:

- **"the firmware refused kiln's db"** (or KEK, or PK): the firmware wouldn't take kiln's keys in setup mode. Nothing is erased yet, since the keys come before the disk. Reset the keys in firmware setup, and take the Secure Boot-off route.
- **"No disk above has serial number ..."**: retype it as listed.
- **The image pull keeps retrying:** check that the device's network reaches the registry the Kickstart tracks.
- **Any other failure** ends with "Press Enter to stop." and a message. Photograph the screen for the person on the build host. A failure after the password question leaves a partly written disk: boot the installer again and start over.

## 5. First boot

Expect the disk passphrase prompt. Type the passphrase. SDDM logs the owner in to the desktop on its own.

If it fails:

- **A Secure Boot error:** the firmware doesn't trust kiln's db. In firmware setup, turn Secure Boot off, boot, and enroll the key ([step 8](#8-enroll-kilns-keys-if-secure-boot-was-off)).
- **The boot stops in emergency mode:** the prompt waited more than 45 seconds unanswered ([upstream-issues.md](../upstream-issues.md#systemd-262-an-unanswered-passphrase-prompt-on-a-gpt-auto-root-ends-in-emergency-mode-after-45-seconds)). Power off and on again, and type the passphrase sooner.

The installer adds a firmware boot entry named Kiln, first in the boot order; `sudo efibootmgr` on the device lists it. A device installed before the installer did so has none, and its firmware searches for the fallback loader on every boot. Add the entry once, as root on the device:

```bash
efibootmgr --create --disk /dev/nvme0n1 --part 1 --label Kiln --loader '\EFI\systemd\systemd-bootx64.efi'
```

`--disk` is the disk kiln is installed on, and partition 1 is its EFI system partition.

## 6. Bootstrap the device

Within the bootstrap key's lifetime (three days by default), from the build host:

```bash
bin/kiln-bootstrap DEVICE_ADDR --hostname NAME
```

Add `--jump GATEWAY` when the build host can't reach the target's LAN directly. The first run shows the fingerprints of the owner's SSH keys from GitHub and asks before pinning them. On the device, `sudo` asks for the owner's password. Then it:

- sets the hostname and time zone;
- runs `tailscale up` and prints a login URL. Approve it as the owner's own device, not a tagged one;
- replaces the bootstrap key with the pinned keys;
- closes SSH from the LAN;
- prints the SSH host keys' fingerprints. Record them with the device's notes.

From then on, the device is reached over the tailnet with the owner's own keys. Then stop serving:

```bash
bin/kiln-provision down
```

`down` checks that the gateway no longer listens and deletes the served tree. Turn the gateway's install-window DHCP option off.

If it fails:

- **"nothing answers SSH":** check the address the gateway's DHCP gave the device, or use `--jump`. After a successful bootstrap this message is expected, since SSH from the LAN is closed.
- **The bootstrap key has expired:** render a new Kickstart and reinstall, or log in at the machine and add a key by hand.

## 7. Save the recovery key

The recovery key unlocks the disk if its passphrase is forgotten. The installer made one, and it waits on the encrypted disk, readable by root only, until it's saved somewhere else.

1. Sign in to 1Password and turn on Settings > Developer > Integrate with 1Password CLI. A notification then says "Save your recovery key".
2. Click it, approve the request in 1Password, and enter the login password if asked. The key goes to a new 1Password item, the saved copy is checked against the disk, and the copy on the laptop is deleted.

For another password manager, run `kiln-recovery-key` and choose "Show the key": it shows the key as text and as a QR code to scan with a phone.

Until the key is saved, the notification comes back once a week, and kiln's notice about an update mentions it. Running `kiln-recovery-key` again later replaces the key ([disk-layout.md](../reference/disk-layout.md#encryption)).

## 8. Enroll kiln's keys if Secure Boot was off

Skip this step if the installer enrolled kiln's keys. On the device, `bootctl status` then shows `Secure Boot: enabled (user)`, and `cat /sys/kernel/security/lockdown` shows `[integrity]`.

Otherwise, the firmware needs kiln's db certificate before Secure Boot goes back on. Until then the system runs, but unverified. Pick the route the firmware allows.

### The firmware appends a certificate from a file

This route keeps the firmware's own platform key and Microsoft's KEK, and adds kiln's db certificate next to Microsoft's. Copy the certificate to the device's EFI system partition in DER form, from the build host:

```bash
scp keys/release/db.pem NAME:/tmp/kiln-db.pem
```

Then on the device:

```bash
esp="$(lsblk -no PATH,PARTTYPE | awk 'tolower($2) ~ /c12a7328/ {print $1; exit}')"
sudo mount "${esp}" /mnt
sudo mkdir -p /mnt/EFI/kiln
sudo openssl x509 -in /tmp/kiln-db.pem -outform DER -out /mnt/EFI/kiln/kiln-db.cer
sudo umount /mnt
```

Reboot into firmware setup with F2. Under Expert Key Management, turn on Custom Mode, and in db's entry, choose Append from File, then `EFI/kiln/kiln-db.cer`. On the XPS 13 the item names and the file types the browser accepts are still unrecorded, so photograph the menus. Turn Secure Boot on, save, and boot. Check with `bootctl status` and the lockdown file as above.

### The firmware clears its keys

If the keys can now be cleared (no platform key, Secure Boot off), write kiln's signed key updates through efivarfs, in the order db, KEK, PK. These are the same updates the installer writes. From the build host:

```bash
scp keys/release/auth/db.auth keys/release/auth/KEK.auth keys/release/auth/PK.auth NAME:/tmp/
```

Then on the device:

```bash
efivars=/sys/firmware/efi/efivars
if [ -e "${efivars}/PK-8be4df61-93ca-11d2-aa0d-00e098032b8c" ]; then
  echo "the firmware still has a platform key"
else
  for v in db:d719b2cb-3d3a-4596-a3bc-dad00e67656f KEK:8be4df61-93ca-11d2-aa0d-00e098032b8c PK:8be4df61-93ca-11d2-aa0d-00e098032b8c; do
    name="${v%%:*}" var="${efivars}/${v%%:*}-${v#*:}"
    { printf '\x27\x00\x00\x00'; cat "/tmp/${name}.auth"; } >"/tmp/${name}.var"
    [ ! -e "${var}" ] || sudo chattr -i "${var}"
    sudo sh -c "cat '/tmp/${name}.var' >'${var}'" || { echo "the firmware refused ${name}"; break; }
  done
fi
```

Each update goes to efivarfs in one write: four bytes of attributes, then the signed update. Writing the platform key ends setup mode. Reboot: firmware that turns Secure Boot on once it has a platform key, as OVMF does, boots kiln verified at once; otherwise turn Secure Boot on in firmware setup. Check with `bootctl status` and the lockdown file as above.

If it fails:

- **A Secure Boot error once Secure Boot is on:** the append didn't take. Turn Secure Boot off again; kiln boots as before and nothing is lost.
- **The firmware refuses a write:** it isn't in setup mode. Use the append route instead.

## 9. Set the firmware setup password

Once Secure Boot is settled, set the firmware's setup (admin) password and save it in the password manager. Without it, anyone at the keyboard can turn Secure Boot off. A forgotten admin password on a Dell needs Dell support to clear, and it may also be asked for during firmware updates ([Firmware updates](../hardware/dell-xps-13-dx13260.md#firmware-updates)).

## 10. Hand off

The device now stands alone. It follows its track in the registry, takes updates on its own ([updates.md](../reference/updates.md)), and is reached over the tailnet. Provisioning is down, and the gateway's install-window option is off. Check that nothing of the install is left: the gateway no longer listens on the port, the served tree is gone, and the device has no bootstrap key.
