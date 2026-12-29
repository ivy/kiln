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

## Install it the way a device is installed

`bin/kiln-acceptance` runs the whole network install in the same VM, unattended, and checks every step:

```bash
podman start kiln-registry
KILN_OMARCHY=path/to/omarchy bin/kiln-acceptance
```

With no argument it first rehearses a release of the checkout (`bin/kiln-release --rehearse`); given a rehearsal, `127.0.0.1:5050/kiln-rehearsal@sha256:…`, it installs that. Then:

1. `bin/kiln-provision` serves Fedora's verified installer and the rendered Kickstart from the build host, with no gateway: the VM reaches the host as `10.0.2.2`.
2. The VM's firmware, with kiln's test keys enrolled and Secure Boot on, HTTP-boots Fedora's shim from the URL qemu's DHCP hands out. PXE times out first, which takes about two minutes. The Kickstart's report to the server shows Secure Boot's state in the installer.
3. The install asks for the disk, the passphrase and the password on the serial console, and `install/test-in-vm` answers. It boots the result, types the passphrase at the unlock prompt and checks the installed system.
4. Omarchy's `test/cli` and `test/shell` run over the bootstrap key (`bin/kiln-omarchy-tests`). `KILN_OMARCHY` and `KILN_OMARCHY_PKGS` name the checkouts, which must hold the pinned release.
5. `bin/kiln-bootstrap` runs with Tailscale in dry-run. It closes SSH from the LAN, provisioning goes down, and the VM reboots, with the passphrase typed again.
6. Over the serial console, [policy-checks](../../install/policy-checks) runs as the owner, then `bootc upgrade --check` reaches the registry the device follows. The device must accept that registry's images only with kiln's signature.
7. The saved log must hold none of the secrets the run used.

Everything printed is also saved in `~/.cache/kiln/acceptance/`. A run that stops early takes provisioning down and leaves the VM, `kiln-sealed`, for inspection.

## Upgrade it, roll it back and cross a Fedora major

[test-lifecycle](../../install/test-lifecycle) takes the VM `bin/kiln-acceptance` left and runs it through a device's life, checking each step over the serial console. It needs four rehearsals in the local registry, which keeps the five newest ([retention](../reference/releases.md#retention)), each different from the one before: three consecutive releases, and one built from the previous Fedora major (`BASE` and `BUILDER` pointed at its `fedora-bootc` and `fedora` pins).

```bash
install/test-lifecycle 127.0.0.1:5050/kiln-rehearsal@sha256:… … … [OLDER]
```

It writes local state (an edited `/etc/hosts`, a new file in `/etc`, one in `/var` and one in the owner's home), then for each release moves `stable` to it, signed with the test key for the name the guest follows, runs `bootc upgrade` and reboots with `systemctl reboot`. Each step prints a snapshot: booted and rollback digests, ESP usage, UKIs and loader entries on the ESP, images and size of `/sysroot/composefs`. Then `bootc rollback`, and with `OLDER`, an upgrade onto the older Fedora and back. The log is in `~/.cache/kiln/lifecycle/`; what it found is in [device-lifecycle.md](../reference/device-lifecycle.md).

The VM's disk passphrase is typed at the serial console's prompt, or on the keyboard when the prompt is only on the screen.

## Check the unlock

[test-unlock](../../install/test-unlock) takes the same VM and a rehearsal, upgrades to it unless the VM runs it already, and checks what happens at the disk passphrase prompt: a passphrase typed five minutes late still boots, wrong ones power the VM off without a shell, and holding Space at power-on shows the boot menu, whose second entry boots the previous deployment.

```bash
install/test-unlock 127.0.0.1:5050/kiln-rehearsal@sha256:…
```

`KILN_UNLOCK_WAIT` sets the wait in seconds. Screenshots and the log are in `~/.cache/kiln/unlock/TIME/`.

## Check what it refuses

[test-negative](../../install/test-negative) checks that the same VM fails closed, then reinstalls it. It takes a rehearsal that is neither the booted image nor its rollback, and an older dated rehearsal:

```bash
install/test-negative 127.0.0.1:5050/kiln-rehearsal@sha256:… 127.0.0.1:5050/kiln-rehearsal@sha256:…
```

It swaps one file's composefs object for other bytes and reads the file; pushes the first rehearsal's image, altered by an annotation, unsigned and signed with a throwaway key, and runs `bootc switch` to each; asks `bin/kiln-promote --rehearse` to promote the older rehearsal; boots the disk, through an overlay, in a second VM whose firmware enrolls only `keys/release`; and reinstalls the disk through the network install, sent there by the firmware's next-boot entry. The log is in `~/.cache/kiln/negative/`; what it found is in [what-a-device-refuses.md](../reference/what-a-device-refuses.md).

## Use its desktop

[kiln-desktop-check](../../bin/kiln-desktop-check) boots the same VM and uses the desktop as a person would, with kiln's bindings pressed at the display: the session and Noctalia's bar, Ghostty from `SUPER+RETURN` running a typed command, Vicinae and Noctalia's control center, Omarchy's keybindings in Vicinae, a click on a notification running its command, the browser loading a local page, the lock screen and its password, the light-and-dark toggle, which changes the theme, the background and Ghostty's colours, and logging out and back in at SDDM's login screen. Each step is checked over the serial console and saved as a screenshot in `~/.cache/kiln/desktop-check/TIME/`.

```bash
bin/kiln-desktop-check                          # virtio-vga, software rendering
bin/kiln-desktop-check --gl /dev/dri/renderD128 # virtio-vga-gl on a host GPU
```

Checks run over the serial console, not SSH: a bootstrapped device takes SSH only over its tailnet.

## Iterate on a change to the image

The network install is for gating a merge, not for iterating. Once `bin/kiln-acceptance` has left the VM, check a change to the image on that disk instead, the way a device takes an update:

```bash
bin/kiln-desktop-check --build --only theme
```

`--build` stops the VM, builds the checkout with the test db key (`bin/kiln-build`) and pushes it to the local test registry, without a rehearsal's SBOM and attestations, then boots the VM again. It moves the `stable` tag the VM follows to the rehearsal, signed with the test key, then runs `bootc upgrade` and reboots. The disk keeps its owner, passphrase and bootstrap, and Secure Boot stays enforced with the test keys. `--image 127.0.0.1:5050/kiln-rehearsal@sha256:…` takes a rehearsal that exists already. `--only` runs the login and then only the steps named, such as `--only menus,theme,relogin`; with no `--only`, every step runs.

Use the quick loop while iterating, then run `bin/kiln-acceptance` and the whole desktop check before merging to main.

Sealed builds tag the stages the build cache depends on as `localhost/kiln-cache:STAGE-ARCH`, so `podman image prune` keeps them, and a build after it doesn't compile the packages again. `podman image prune --all` deletes tagged images too, and the next build starts cold.
