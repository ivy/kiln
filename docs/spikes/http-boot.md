# Spike: UEFI HTTP boot of Fedora's installer

How kiln's network install starts: the target's firmware fetches Fedora 45's Secure Boot-signed installer over plain HTTP, and the installer finds its stage2 and Kickstart there too. Worked out on 2026-12-05 in kiln's Secure Boot VM (OVMF, kiln's test keys beside Microsoft's), with `Fedora-Everything-netinst-x86_64-45-1.4.iso` (CHECKSUM verified with Fedora 45's key). [http-boot/run.sh](http-boot/run.sh) reproduces every case. What the XPS's firmware offers is in [dell-xps-13-dx13260.md](../hardware/dell-xps-13-dx13260.md#uefi-http-boot); none of this was tried on it.

## What to serve

The netinstall ISO's tree, extracted, with its GRUB menu replaced:

| File | Size | Fetched by |
|------|------|------------|
| `EFI/BOOT/BOOTX64.EFI` (shim) | 1.0 MiB | the firmware: the boot URL |
| `EFI/BOOT/grubx64.efi` | 4.0 MiB | shim, from the same directory |
| `EFI/BOOT/grub.cfg` | under 1 KiB | GRUB, from the same directory |
| `images/pxeboot/vmlinuz` | 18.1 MiB | GRUB |
| `images/pxeboot/initrd.img` | 264.7 MiB | GRUB |
| `images/install.img` (stage2) | 890.3 MiB | the installer's initramfs, from `inst.stage2` |
| `ks.cfg` | | the installer, from `inst.ks` |

About 1.2 GB in all, nearly all of it stage2 and the initrd. shim also asks for `revocations_sku.efi`, `revocations_sbat.efi` and `shim_certificate_0.efi` beside itself, and is content with 404s. GRUB asks for module lists under `/EFI/BOOT/x86_64-efi/` and does without them. The installer asks for `.treeinfo` first, which the ISO doesn't have, then takes `images/install.img`.

**The boot URL is the shim's,** for example `http://SERVER:PORT/f45/EFI/BOOT/BOOTX64.EFI`. Booted over HTTP, GRUB's root is the server the shim came from, so the menu names files by their path on the server and the installer is given URLs:

```text
set default="0"
set timeout=1
menuentry 'Install Fedora 45 over HTTP' --class fedora --class gnu-linux --class gnu --class os {
	linux /f45/images/pxeboot/vmlinuz inst.stage2=http://SERVER:PORT/f45 inst.ks=http://SERVER:PORT/ks.cfg inst.text
	initrd /f45/images/pxeboot/initrd.img
}
```

The ISO's own menu finds stage2 by volume label (`inst.stage2=hd:LABEL=…`) and has no Kickstart, so it can't be served as it is.

**The whole ISO works as a boot URL too.** Given `http://SERVER:PORT/netinst.iso`, the firmware downloaded all 1.26 GB into a RAM disk and booted shim from it. The installer found stage2 on the RAM disk, asked the server for nothing more, and reached its graphical welcome screen. That runs the ISO's own menu, though: a 60-second wait, a media-check default, and no Kickstart. So it needs a remastered ISO, and it loads 1.26 GB into RAM before anything starts. The extracted tree is simpler.

## Giving the firmware the URL

**From DHCP.** The firmware's HTTP boot request carries vendor class `HTTPClient:Arch:00016:UNDI:003001`. The offer has to carry the URL as the boot file name (option 67) and repeat `HTTPClient` as its own vendor class (option 60). Without option 60, the firmware ignores the offer, URL and all: "Could not retrieve NBP file size from HTTP server", and it makes no request. The dnsmasq options, tested on a private network with dnsmasq 2.92:

```text
dhcp-vendorclass=set:efi-http,HTTPClient
dhcp-option-force=tag:efi-http,option:vendor-class,HTTPClient
dhcp-boot=tag:efi-http,http://SERVER:PORT/f45/EFI/BOOT/BOOTX64.EFI
```

These sit beside the gateway's existing `dhcp-range`. Other clients aren't tagged, so they're unaffected. PXE requests (`PXEClient:Arch:00007`) got an address and no boot file. OVMF tries PXE over IPv4 and IPv6 before HTTP, so the installer's Kickstart arrived about two and a half minutes after power-on. qemu's built-in DHCP (`bin/kiln-vm-x86 start --http-boot URL`) behaved the same way.

**Entered in the firmware.** The URL written into the firmware as a boot option (`--boot-uri`, as EDK II's "HTTP Boot Configuration" form does) skips PXE and DHCP's boot file: the Kickstart arrived in 40 seconds. DHCP still gives the address. The XPS's Setup documents no field for a URL, though its firmware image carries EDK II's form, so whether it can be typed in there is unknown until tried.

**IPv4 versus IPv6.** Only IPv4 was exercised. With no DHCPv6 server, the firmware's HTTPv6 attempt failed after the IPv4 one. HTTP boot over IPv6 needs router advertisements and a DHCPv6 reply carrying the boot-file URL (option 59) and the `HTTPClient` vendor class (option 16). After that, GRUB and the installer would fetch over IPv6 too. Nothing kiln needs depends on IPv6: the gateway serves IPv4 DHCP to its LAN.

## What Secure Boot authenticates

With Secure Boot enforced, the installer booted through DHCP reported `SecureBoot enabled`, lockdown `[integrity]`, and "Secure boot enabled" from the kernel. The one booted from the typed URL reported `SecureBoot enabled` too.

- **Authenticated:**
  - the firmware verifies shim against Microsoft's UEFI CA in db
  - shim verifies GRUB against Fedora's certificate
  - shim and GRUB verify the kernel
- **Not authenticated:**
  - `grub.cfg`, and so the kernel command line with the stage2 and Kickstart URLs
  - the initrd
  - stage2 (`install.img`)
  - the Kickstart
  - the transport: plain HTTP, no TLS

So whoever controls the network path to the server controls the installer's userspace. That gap is accepted because the gateway is trusted ([architecture.md](../architecture.md)). The installed system's own chain doesn't depend on it: it boots kiln's UKI under kiln's db. But an installer compromised this way could install something else, so the only defence is the network itself.

## Testing without the gateway

`run.sh dnsmasq` builds the gateway's side on the build host, unprivileged:
- a user and network namespace from `unshare --map-root-user --map-auto` (the subordinate ranges let dnsmasq change its user and group)
- a tap interface on 192.0.2.0/24, a documentation range
- dnsmasq and the HTTP server, both bound to the tap
- the VM on the tap (`bin/kiln-vm-x86 start --tap IFNAME`)

The namespace lasts as long as the processes in it. `run.sh stop` ends them.
