# Provision over the network

Serve Fedora's installer and a kiln Kickstart to a machine on a gateway's LAN, from the build host, so the machine can install kiln with no USB media. The artifacts stay on the build host: a reverse SSH tunnel exposes its HTTP server on the gateway's LAN address, and nothing is stored on the gateway. Why it works this way is in [docs/spikes/http-boot.md](../spikes/http-boot.md). [install-on-bare-metal.md](install-on-bare-metal.md) walks through an install in person, with the firmware, Secure Boot and the failures to expect.

Commands run on the build host from a kiln checkout. `GATEWAY` is the gateway as `ssh` names it, and `LAN_ADDR` is the gateway's address on the LAN the target sits on.

## Before the first install

1. **Let the gateway's sshd bind a forward to its LAN address.** OpenSSH binds remote forwards to loopback unless the server allows otherwise:

   ```text
   GatewayPorts clientspecified
   ```

   `bin/kiln-provision up` checks where the forward is listening and stops if it isn't `LAN_ADDR`.

2. **Let the gateway's firewall accept the port (8088 by default) from the LAN.**

3. **Choose how the target finds the boot URL.** It is `http://LAN_ADDR:8088/fedora/EFI/BOOT/BOOTX64.EFI`, Fedora's Secure Boot-signed shim, for whichever release is served. Either the gateway's DHCP server hands it out to UEFI HTTP boot clients, with the dnsmasq options in [http-boot.md](../spikes/http-boot.md#giving-the-firmware-the-url), or it is typed into the firmware's HTTP boot setting, if the firmware has one.

4. **Have Fedora's key.** The installer is the newest Fedora release's, as Fedora's [release list](https://fedoraproject.org/releases.json) names it, betas aside. Its CHECKSUM file is verified against that release's key, `/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-<release>-primary`, from the build host's `fedora-gpg-keys` package; when Fedora releases, update that package first. `bin/kiln-provision fetch` downloads and checks it ahead of time.

## Install

1. **Render the Kickstart** for the image to install (the options for the image, the track and the bootstrap key are in its header):

   ```bash
   bin/kiln-kickstart >ks.cfg
   ```

   It holds no secret. The disk passphrase and the owner's password are typed at the target.

2. **Start serving:**

   ```bash
   bin/kiln-provision up --gateway GATEWAY --lan LAN_ADDR --kickstart ks.cfg
   ```

   This downloads Fedora's netinstall ISO and CHECKSUM into `~/.cache/kiln/images` if needed and refuses to serve unless the CHECKSUM carries Fedora's signature and the ISO matches it. It then extracts the installer and serves it with a GRUB menu that installs with the Kickstart. `bin/kiln-provision status` shows the server, the tunnel and what the gateway is listening on.

3. **Boot the target over HTTP**, with Secure Boot on. The installer's questions appear on its sixth console: the serial number of the disk to erase, the disk passphrase and the owner's password. The target reboots into kiln when the install is done.

4. **Stop serving:**

   ```bash
   bin/kiln-provision down
   ```

   This stops the tunnel and the server, checks that the gateway no longer listens on the port, and deletes the served tree. The verified ISO stays in `~/.cache/kiln/images` for the next install.

5. **Bootstrap the device** within the bootstrap key's lifetime (three days by default), at the address the gateway's DHCP gave it:

   ```bash
   bin/kiln-bootstrap DEVICE_ADDR --hostname NAME
   ```

   The first time, it shows the fingerprints of the SSH keys GitHub lists for the owner and asks before pinning them. On the device, `sudo` asks for the owner's password. It then:
   - sets the hostname
   - runs `tailscale up`, which prints a login URL to approve as the owner's device
   - replaces the bootstrap key with the pinned keys
   - stops letting SSH in from the LAN
   - prints the SSH host keys' fingerprints to record

   From then on, the device is reached over the tailnet with the owner's own keys.

6. **Make a recovery key** after the first login: the notification "Make a recovery key" runs `kiln-recovery-key`, which asks for the disk passphrase. It saves the key to 1Password if 1Password's CLI is signed in ([install-on-bare-metal.md](install-on-bare-metal.md)); otherwise it shows the key once, as text and as a QR code, to store in the password manager. The notification comes back at each login until a key is made, and running the command again replaces the key.

## Test the endpoint

`install/test-provision` runs `bin/kiln-provision` against a stand-in gateway in containers, with a LAN of its own, and checks:
- that a client on that LAN fetches the installer
- that nothing is written to the gateway
- that `down` closes the port
- that an unsigned CHECKSUM and a loopback-only forward are refused

`install/test-in-vm` tests the Kickstart itself in kiln's Secure Boot VM, and with `--bootstrap`, `bin/kiln-bootstrap` after it.
