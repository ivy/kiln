# Run kiln's x86_64 Secure Boot VM

`bin/kiln-vm-x86` runs an x86_64 UEFI guest on the build host with Secure Boot enforced. Its firmware trusts a key hierarchy you choose, alongside Microsoft's certificates. The guest has a TPM 2.0, a serial console that `bin/kiln-console` drives, and user-mode networking that can HTTP-boot from a URL. It needs only podman, qemu and swtpm on the host. Everything else runs in kiln's tools container (`tools/Containerfile`, through `bin/kiln-tools`).

## Make test keys

```bash
bin/kiln-keys test            # PK, KEK and db in ~/.cache/kiln/test-keys
```

These are throwaway keys for VMs. Never use them for anything a real device trusts.

## Create and boot a guest

```bash
bin/kiln-vm-x86 create --disk-size 64G                 # blank disk
bin/kiln-vm-x86 create --disk-image fedora-cloud.qcow2  # disk backed by an image
bin/kiln-vm-x86 start --cdrom installer.iso
bin/kiln-vm-x86 start --seed DIR       # cloud-init NoCloud seed from DIR/user-data and DIR/meta-data
bin/kiln-vm-x86 start --http-boot URL  # the URL handed out over DHCP, as a LAN's DHCP server would
bin/kiln-vm-x86 start --boot-uri URL   # the URL written into the firmware, as typed into firmware setup
bin/kiln-vm-x86 start --extra-disk target.qcow2  # a second disk, /dev/disk/by-id/virtio-kiln-extra in the guest
bin/kiln-vm-x86 start --tap tap0      # an existing tap interface instead of qemu's own network
```

`--keys DIR` on `create` enrolls a different hierarchy. The firmware's KEK holds DIR's KEK and Microsoft's KEKs; its db holds Microsoft's Windows, UEFI and Option ROM CAs and DIR's db.

With `--http-boot`, the firmware tries PXE over IPv4 and IPv6 first and reaches HTTP boot after about two minutes. `--boot-uri` goes straight to the URL.

`--tap` puts the guest on a network you build, such as a tap in a user and network namespace with your own DHCP server; there's no SSH port forward on it. [The HTTP boot spike](../spikes/http-boot.md) tests dnsmasq that way.

The main disk's serial number is `kiln-disk0`, for an installer that asks which disk to erase by serial ([install/kiln.ks](../../install/kiln.ks)).

`--extra-disk` lets one guest install onto a disk that another guest then boots: `create --disk-image target.qcow2` in a second VM layers a copy-on-write disk over it. [The sealed composefs spike](../spikes/sealed-composefs.md) installs this way. From the guest, the host's loopback is `10.0.2.2`, so serve files on `127.0.0.1` and point the guest at `http://10.0.2.2:PORT/...`.

## Drive it

```bash
KILN_VM=kiln-x86 bin/kiln-console 'mokutil --sb-state' 'mokutil --db | grep Subject:'
bin/kiln-vm-x86 screenshot screen.png
tail -f ~/.cache/kiln/vm/kiln-x86/serial.log
ssh -p 2222 127.0.0.1
```

`bin/kiln-console` logs in with the password in `~/.cache/kiln/console-password`.

`bin/kiln-vm-x86 keys CHORD...` presses keys at the guest's display, QEMU key codes joined by `+` (`meta_l+ret`, `esc`), and `type FILE` types a file's first line and Enter, as at a password field, without the text reaching a command line.

The display is `virtio-vga` with no 3D acceleration, on which Hyprland renders in software. `start --gl /dev/dri/renderD128` gives the guest `virtio-vga-gl` instead, rendered on that host GPU with `egl-headless`; screenshots work either way.

## Stop and clean up

```bash
bin/kiln-vm-x86 stop
bin/kiln-vm-x86 destroy   # removes ~/.cache/kiln/vm/kiln-x86 and its serial socket
```

The build host is shared, so `start` refuses while any other kiln VM or a `bin/kiln-build` is running, and `bin/kiln-build` refuses while a kiln VM is running. Each guest is capped at 4 vCPUs and 8 GiB and runs at lower CPU priority.
