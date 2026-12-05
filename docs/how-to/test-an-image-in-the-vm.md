# Test a sealed image in the VM

Install a kiln image built with the test key into the Secure Boot VM on the build host, with the disk layout a device gets, and log in to its desktop. The VM enrolls kiln's test hierarchy next to Microsoft's certificates, so a test-signed image boots there with Secure Boot enforced and a release-signed one doesn't.

Commands run from the checkout on the build host. Only one VM or build runs there at a time.

1. **Build and publish the image.** The local test registry is a `registry:2` container on `127.0.0.1:5050`, which guests reach as `10.0.2.2:5050` ([composefs-lifecycle.md](../spikes/composefs-lifecycle.md)):

   ```bash
   bin/kiln-build --sign test linux/amd64 localhost/kiln:sealed
   podman start kiln-registry
   podman push --tls-verify=false localhost/kiln:sealed 127.0.0.1:5050/kiln:sealed
   ```

2. **Make the test account's credentials.** A real install's account comes from the installer; [test-credentials.sh](../spikes/disk-layout/test-credentials.sh) writes systemd credentials that stand in for it: user `ivy` with the console password, a home copied from `/etc/skel`, a serial getty, and the disk passphrase.

   ```bash
   docs/spikes/disk-layout/test-credentials.sh ~/.cache/kiln/spike/creds
   ```

3. **Install and boot.** [install.sh](../spikes/disk-layout/install.sh) partitions and encrypts a blank disk from a Fedora Cloud installer guest, runs `bootc install to-filesystem`, then boots the result as the `kiln-sealed` VM with the credentials. The disk unlocks itself from `cryptsetup.passphrase`.

   ```bash
   docs/spikes/disk-layout/install.sh 10.0.2.2:5050/kiln:sealed $(
     for f in ~/.cache/kiln/spike/creds/*; do printf -- '--credential %s=%s ' "${f##*/}" "$f"; done)
   ```

4. **Check the seal** over the serial console:

   ```bash
   export KILN_VM=kiln-sealed
   bin/kiln-console 'cat /proc/cmdline' 'cat /sys/kernel/security/lockdown' 'findmnt -n -o OPTIONS /'
   ```

   The command line carries `composefs=<digest>`, lockdown is `[integrity]`, and `/` is an overlay with `verity=require`. systemd-stub appends `console=uart,io,0x3f8 console=tty0` in the VM because the firmware's console is a serial port.

5. **Log in to the desktop** at the greeter, then look:

   ```bash
   bin/kiln-vm-x86 type ~/.cache/kiln/console-password
   sleep 30
   bin/kiln-vm-x86 screenshot desktop.png
   ```

   First-login provisioning runs before Hyprland starts; `systemctl --user status kiln-omarchy-provision` shows it.

6. **Clean up** with `bin/kiln-vm-x86 destroy`.
