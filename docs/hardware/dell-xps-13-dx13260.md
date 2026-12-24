# Dell XPS 13 DX13260 (Panther Lake)

This page records what the DX13260's firmware supports and how well Fedora 45 drives its hardware, for one configuration: Core Ultra 7 355 (Panther Lake), 32 GB LPDDR5x, 1 TB NVMe, Intel graphics, 13.4" 2560×1600 30–120 Hz panel, Intel BE211 Wi-Fi 7, Thunderbolt 4. It is the evidence behind kiln's install and Secure Boot plans, and it lists every open question as a check to run on the hardware. What is wrong with the hardware on Linux, where the fixes live, who maintains them and where kiln could source its kernel are in [dell-xps-13-dx13260-kernel.md](dell-xps-13-dx13260-kernel.md).

Research date: 2026-12-05. Firmware analysed: BIOS 1.6.0, the latest Dell publishes for the model on that date. Measured on a Panther Lake unit (SKU `0E54`, BIOS 1.6.0) running kiln on Fedora's kernel `7.3.7-300.fc45` with `linux-firmware` 20261124, on 2026-12-06.

## How to read this page

Every claim carries a confidence and a source:

- `documented`: Dell's own documentation says so.
- `source`: read from code or binaries: the Linux, libcamera, thermald or fwupd source at the stated version, Fedora 45's packages, Omarchy's tree, or strings and driver names in Dell's BIOS image.
- `report`: a user report, forum thread or issue. Reports are not verified here.
- `measured`: observed on the unit described above, with the command or log line that shows it.
- `unknown`: no usable evidence. Each one has a check in the [install-day checklist](#install-day-checklist).

Two cautions apply throughout:

- **Two platforms share the model name.** Dell sells the DX13260 with Panther Lake (Core Ultra 5 325, Core Ultra 7 355; system ID and DMI SKU `0E54`) and Wildcat Lake (Core 5 320; `0E53`). The Linux audio quirks name them `"Dell XPS PTL"` and `"Dell XPS WCL"` (`sound/soc/intel/boards/sof_sdw.c` at v7.3.6), and Dell's catalog lists both IDs under the model (`source`, [CatalogIndexPC.cab](https://downloads.dell.com/catalog/CatalogIndexPC.cab)). Many public reports come from Wildcat Lake units; this page says which platform each report used and does not carry Wildcat Lake results over to Panther Lake.
- **A string in the firmware image is not a menu item.** InsydeH2O images carry generic code that an OEM may hide. Where this page cites a string from the BIOS image, it proves the code is present, not that the option is reachable in Setup on this model.

### Sources used repeatedly

- **Setup and Specifications**, Rev A02, September 2026: [PDF](https://dl.dell.com/content/manual6845425-xps-13-dx13260-setup-and-specifications.pdf?language=en-us). Cited below as *Specifications*.
- **Service Manual**: [PDF](https://dl.dell.com/content/manual1803960-xps-13-dx13260-service-manual.pdf?language=en-us). Cited as *Service Manual*. Its BIOS Setup chapter documents the menus.
- **BIOS 1.6.0 image**: `Dell_XPS_13_DX13260_1.6.0.exe` from [driver YHC27](https://www.dell.com/support/home/en-us/drivers/driversdetails?driverid=YHC27). The executable is a 7-Zip self-extractor holding Insyde's H2OFFT flasher, `platform.ini`, `DX13260PTL.fd` and `DX13260WCL.fd`; `platform.ini` picks the Panther Lake image by CPUID `000C06C3`. Strings and driver names below come from `DX13260PTL.fd` after decompressing its LZMA-compressed firmware volumes. Cited as *BIOS image*.
- **Fedora 45 kernel**: `kernel-7.2.11-300.fc45` in the `fedora` repository (release), `kernel-7.3.6-300.fc45` in `updates`. Kernel source citations are to the stable tree at the stated tag on [git.kernel.org](https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/). Kernel configuration was read from the Fedora 7.3.6 build (`/boot/config-7.3.6-*`); it is the same source package as Fedora 45's 7.3.6-300.

## Firmware

The firmware is InsydeH2O (`source`, *BIOS image*: the package ships Insyde's H2OFFT and the image carries H2O display-engine drivers). F2 enters BIOS Setup and F12 opens the one-time boot menu (`documented`, *Service Manual*).

Dell's catalog lists BIOS 1.0.1, 1.3.0 and 1.6.0 for the model, 1.6.0 (released 2026-07-28) being the latest (`source`, Dell catalogs `FOLDER15309636M/1/XPS_Notebook_0E54.cab` reached through [CatalogIndexPC.cab](https://downloads.dell.com/catalog/CatalogIndexPC.cab)). Dell's article [000480877](https://www.dell.com/support/kbdoc/en-us/000480877/xps-13-dx13260-stuck-on-xps-logo) describes a hang at the XPS logo after hibernation that BIOS 1.3.0 fixes (`documented`).

### UEFI HTTP boot

- **Setup options.** The Advanced menu has "IPv4 HTTP Support" and "IPv6 HTTP Support", both disabled by default (`documented`, *Service Manual*). They must be enabled before HTTP boot can appear.
- **Driver stack.** The image contains EDK II's network and HTTP boot stack: `HttpBootDxe` ("UEFI HTTP Boot Driver"), `HttpDxe`, `HttpUtilitiesDxe`, `DnsDxe`, `Dhcp4Dxe`/`Dhcp6Dxe`, `Ip4Dxe`/`Ip6Dxe`, `TcpDxe`, `Udp4Dxe`/`Udp6Dxe`, `MnpDxe`, `SnpDxe`, `ArpDxe` and `UefiPxeBcDxe` (`source`, *BIOS image*). Boot-menu labels "Onboard NIC (IPV4 HTTP)" and "Onboard NIC (IPV6 HTTP)" exist as strings (`source`).
- **RAM disk.** `RamDiskDxe` is present (`source`, *BIOS image*), which EDK II's HTTP boot uses to boot an ISO image fetched over HTTP. Whether Dell's build boots an ISO URL this way is `unknown`.
- **How the URL is supplied.** The documented Setup has no field for a boot URL (`documented`, *Service Manual*), so the expected path is DHCP: the DHCP server answers the `HTTPClient` vendor class with a URL as the boot file name. The image does carry EDK II's HTTP Boot configuration form ("HTTP Boot Configuration", "Boot URI", "A new Boot Option will be created according to this Boot URI", "Add HTTP Boot Option") (`source`, *BIOS image*); whether Dell exposes that form anywhere a user can reach it is `unknown`.
- **HTTPS.** The image contains the `TlsCaCertificate` variable name and the `HttpTlsCipherList` setting (`source`), but no `TlsDxe` or `TlsAuthConfigDxe` driver name was found and no Setup string offers to enrol a TLS CA. Whether `https://` URLs work is `unknown`; plain HTTP is the safe assumption.
- **IPv6.** The option exists and the IPv6 stack is present (`documented`, `source`). Whether HTTP boot over IPv6 works end to end is `unknown`.

### USB network adapters in firmware

The machine has no built-in Ethernet, so wired HTTP boot depends on a USB or Thunderbolt adapter the firmware can drive.

- **Realtek only.** The image contains `RtkUsbUndiDxe` ("Realtek USB UNDI Driver", "Realtek USB Ethernet Controller", "Realtek USB FE Family Controller") (`source`, *BIOS image*). Its device table includes Realtek's own USB IDs `0bda:8152`, `0bda:8153`, `0bda:8156`, `0bda:8157`, `0bda:8155` and `0bda:8050`, plus rebadged Realtek adapters from other vendors, among them Dell `413c:b097` and IDs under the Microsoft, Lenovo, Samsung, LG, Toshiba, TP-Link and ASUS vendor IDs (`source`, the ID table next to the driver in the decompressed image). In chip terms that is the RTL8152 (100 Mbit), RTL8153 (1 Gbit), RTL8156 (2.5 Gbit) and RTL8157 (5 Gbit) families.
- **No ASIX, no CDC-ECM/NCM.** No ASIX vendor ID (`0b95`) appears in the image, and no ASIX, CDC-ECM, CDC-NCM or RNDIS driver name was found (`source`, absence in *BIOS image*). An ASIX AX88179-based adapter will most likely not appear as a boot device; this is `unknown` until tested, because a driver could hide under a name the search missed.
- **Thunderbolt adapters and docks.** Setup strings describe "Enable Thunderbolt Boot Support" and "Enable Thunderbolt (and PCIe behind TBT) Pre-boot Modules" (`source`, *BIOS image*). Their defaults on this model are `unknown`. A USB-C adapter plugged straight into a port is a USB device and does not depend on them; a dock or PCIe NIC behind Thunderbolt does.
- **Linux side.** Fedora's kernel builds `r8152` (`CONFIG_USB_RTL8152`), `ax88179_178a` and `cdc_ncm` as modules (`source`, kernel configuration), so any of these adapters works once Linux is running. The firmware is the constraint, not the installer.

### HTTP boot over Wi-Fi

`unknown`, and unlikely. The image has a Setup string "Enable/Disable EFI Network support for onboard LAN or WiFi module", a `CnvUefiWlanUATS` variable and Wi-Fi signal-strength icons (`Wifi_encrypted_good.png` and others) (`source`, *BIOS image*), so some pre-boot Wi-Fi code exists. No EDK II `WifiConnectionManagerDxe`, supplicant or UEFI Wi-Fi driver name was found, and the *Service Manual* documents no Wi-Fi boot entry or SSID setting. The icons may belong to Dell's own recovery features rather than to a generic UEFI Wi-Fi stack. Plan on wired HTTP boot, with a USB drive as the fallback.

### Secure Boot

What the platform ships with:

- **Default keys.** The image embeds certificates whose subjects include "Dell Inc. Platform Key", "Microsoft Corporation KEK 2K CA 2023", "Microsoft Windows Production PCA 2011", "Microsoft Corporation UEFI CA 2011", "Windows UEFI CA 2023", "Microsoft UEFI CA 2023" and "Microsoft Option ROM UEFI CA 2023" (`source`, *BIOS image*). "Microsoft Corporation KEK CA 2011" was not found by the same search; whether the 2011 KEK is in the default KEK is `unknown`.
- **Fedora's shim boots on the default keys.** `shimx64.efi` from Fedora 45's `shim-x64-16.1-7` carries two signatures, from "Microsoft Corporation UEFI CA 2011" and "Microsoft UEFI CA 2023" (`source`, PE signature read with `openssl pkcs7`). The image carries both CAs, and Setup's "Enable Microsoft UEFI CA" and "Legacy Microsoft Third Party UEFI CA" are on by default (`documented`, *Service Manual*). A Fedora bootc system installed on a Wildcat Lake DX13260 booted with Secure Boot on (`report`, [bobby-welch/fedora-bootc-niri-noctalia#55](https://github.com/bobby-welch/fedora-bootc-niri-noctalia/pull/55)).
- **Modes.** The Secure Boot page shows status and mode, and "Select Secure mode" defaults to Deployed Mode; the alternative is Audit Mode (`documented`, *Service Manual*). The image also says "Changing the Secure Boot mode will enroll the default Dell Platform Key. If you wish to enroll a custom key, use Expert Key Management." (`source`, *BIOS image*).
- **Lockdown.** Fedora's kernel has `CONFIG_LOCK_DOWN_IN_EFI_SECURE_BOOT=y`, so booting with Secure Boot on puts the kernel in integrity lockdown without a command-line option, and `CONFIG_INTEGRITY_PLATFORM_KEYRING`, `CONFIG_INTEGRITY_MACHINE_KEYRING` and `CONFIG_LOAD_UEFI_KEYS` are on (`source`, kernel configuration).

What this unit has (`measured`, the factory `PK`, `KEK`, `db` and `dbx` variables read from efivarfs, BIOS 1.6.0, saved before any change):

- **PK**: "Dell Inc. Platform Key", expiring 2031.
- **KEK**: "Microsoft Corporation KEK 2K CA 2023", and two "Dell Inc. Key Exchange Key" certificates, one of them expired in 2023.
- **db**: "Windows UEFI CA 2023", "Microsoft UEFI CA 2023", "Microsoft Option ROM UEFI CA 2023", "Dell Bios DB Key", "Dell Bios FW Aux Authority 2018", and a certificate with the bare subject `CN=LuxSharePC`, valid to 2039. Luxshare is an electronics manufacturer, so this is presumably a supplier's signing certificate, and anything signed with its key passes Secure Boot on this machine. fwupd lists it as a db entry with "No vendor ID set".
- **dbx**: 431 entries; fwupd reports the dbx version as 2025-09-02.
- **No 2011 Microsoft certificate** is in db or KEK, although the image embeds them and Setup's "Legacy Microsoft Third Party UEFI CA" is documented as on by default. Fedora's shim boots through its "Microsoft UEFI CA 2023" signature; a loader signed only with the 2011 CA would not boot.
- **Delete All Keys is refused.** In Expert Key Management with Secure Boot on, and again with it off, "Delete All Keys" ended in "The changes to the Secure Boot configuration were not accepted… reverted to factory default settings". Changing Select Secure Mode re-enrols Dell's PK. Afterwards the firmware reported `SecureBoot=0`, `DeployedMode=1` and no `SetupMode` (`measured`, kiln's installer report on 2026-12-06).

Expert Key Management, as documented:

- Custom Mode (off by default), "Enable Microsoft UEFI CA" (on; turning it off removes the UEFI CA from db and Dell warns that graphics or devices may stop working) and "Legacy Microsoft Third Party UEFI CA" (on) (`documented`, *Service Manual*).
- Dell's article [000368610](https://www.dell.com/support/kbdoc/en-us/000368610/how-to-update-secure-boot-active-database-from-bios) groups Dell BIOSes into five types; for the type with Expert Key Management under the Security tab, it documents Custom Mode and "Reset All Keys" but no procedure for importing a key (`documented`).

Expert Key Management, as found in the image (`source`, *BIOS image*; reachability on this model `unknown`):

- Per-variable forms: "Enroll/Delete PK", "Enroll/Delete KEK", "Enroll/Delete Signature" (db), "Enroll/Delete DBX", "Enroll/Delete DBT", "Enroll/Delete DBR", "Enroll PK Using File", "Enroll KEK Using File".
- File actions: "Append from File", "Replace from File", "Create from file", and an `.auth` file-type string.
- Bulk actions: "Delete all Keys", "Reset all Keys", "Erase all Secure Boot Settings" ("This action will clear four variables PK, KEK, db, and dbx"), "Restore Secure Boot to Backup Settings", "Restore all of the Secure Boot Settings to default factory settings and enable Secure Boot".

What owners report:

- **No Setup Mode.** On a DX13260 with BIOS 1.6.0 (platform not stated), clearing the keys leaves the firmware in Audit Mode, the `SetupMode` variable is never published, and Expert Key Management offers no per-key delete. `sbctl enroll-keys` refuses to run because it reads `SetupMode`. The working path was `sbctl enroll-keys --export auth` followed by writing the signed `.auth` payloads through efivarfs in the order db, KEK, PK; the platform then moved to Deployed Mode, and with Secure Boot on the author's checks passed with lockdown `integrity` (`report`, [omarchy-boot-secure#25](https://github.com/omacom/omarchy-boot-secure/pull/25), [omarchy#21745](https://github.com/omacom/omarchy/pull/21745); author runs only, not confirmed by a maintainer). The report's claim of "no per-key delete" conflicts with the per-variable forms present in the image; the image strings may be hidden code.
- **Clearing removes Microsoft's keys and dbx.** The "Erase all Secure Boot Settings" string says so outright. After a clear, the Microsoft certificates and the dbx revocation list must be put back deliberately.

Against kiln's requirements:

| Question | Answer | Confidence |
|---|---|---|
| Append a certificate to db/KEK from a file in Setup | Strings for "Append from File" and "Enroll KEK Using File" exist; not documented | `unknown` |
| File formats accepted | An `.auth` string exists; no `.cer`/`.der`/`.esl` string was found | `unknown` |
| Filesystems the file browser reads | FAT (`FatPei`, `PartitionDxe`, `DiskIoDxe`); no NTFS, ext or UDF driver found | `source` for FAT, `unknown` otherwise |
| RSA key sizes accepted | No evidence either way; the 2023 Microsoft KEK in the image is a 2048-bit key by name ("2K") | `unknown` |
| Keep Dell PK and Microsoft KEK, add own cert to db | Only through Setup, because an OS-side db append must be signed by a KEK private key and kiln holds none | `unknown` (depends on the append row) |
| Replace PK, keep Microsoft certs | Reported path: clear keys, enrol own db/KEK/PK with `--export auth` plus Microsoft certs, restore dbx | `report` |
| Real Setup Mode | Not reachable: Delete All Keys is refused, and `SetupMode` is never published | `measured`, `report` |
| Recover factory keys | "Reset All Keys" | `documented` |

### Firmware updates

- **LVFS has nothing for this model.** No DX13260 component exists in LVFS's stable or testing metadata, and the LVFS search for "DX13260" returns nothing (`source`, [firmware.xml.zst](https://cdn.fwupd.org/downloads/firmware.xml.zst) and [firmware-testing.xml.zst](https://cdn.fwupd.org/downloads/firmware-testing.xml.zst), fetched 2026-12-05). The XPS 14 DA14260 and XPS 16 DA16260 do publish system firmware there, so Dell may add the DX13260 later. A Wildcat Lake owner on BIOS 1.6.0 also saw fwupd offer no update (`report`, [Ubuntu Discourse](https://discourse.ubuntu.com/t/dell-xps-13-dx13260-ubuntu-26-04-1-lts/86496)).
- **Capsule support exists.** "UEFI Firmware Capsule Updates" is on by default (`documented`, *Service Manual*), and the image carries capsule drivers (`CapsuleRuntimeDxe`, `CapsulePei`) and Insyde capsule handling for BIOS, EC, ME, ISH, Thunderbolt and retimer payloads (`source`, *BIOS image*). Whether the firmware publishes an ESRT that fwupd's `uefi-capsule` plugin can use is `unknown`.
- **fwupd under Secure Boot.** fwupd's `uefi-capsule` plugin needs `fwupd-efi` to be signed and trusted through shim when Secure Boot is on, and can stage capsules on disk under `\EFI\UpdateCapsule` (`source`, fwupd 2.1.10 `plugins/uefi-capsule/README.md`). Fedora 45 ships `fwupd` 2.1.10 and `fwupd-efi` 1.9 (`source`, Fedora 45 repositories).
- **F12 BIOS Flash Update.** The image contains a "BIOS Flash Update" string and "BIOS Update File:" (`source`, *BIOS image*), but the *Service Manual*'s list of F12 entries does not include it (`documented` absence). Whether F12 can flash Dell's `.exe` from a FAT partition such as the ESP is `unknown`; Dell's download page gives instructions only for Windows and a DOS-bootable USB drive (`documented`, [YHC27](https://www.dell.com/support/home/en-us/drivers/driversdetails?driverid=YHC27)).
- **BIOS Recovery.** "BIOS Recovery from Hard Drive" is on by default (`documented`, *Service Manual*); the image names recovery files `BIOS_IMG.rcv`, `BIOS_CUR.rcv` and others (`source`). Whether Dell publishes a recovery image for this model is `unknown`.
- **Admin password.** "The Admin password must be provided during a firmware update" (`documented`, *Service Manual*). What that does to a capsule staged by fwupd, which runs without a keyboard prompt, and to F12 flashing is `unknown`. Clearing a forgotten admin password needs Dell support (`documented`, *Service Manual*), so test updates before setting one.

## Linux support on Fedora 45

### Versions

| Package | `fedora` (release) | `updates` |
|---|---|---|
| `kernel` | 7.2.11-300 | 7.3.6-300 |
| `linux-firmware` and its split packages | 20260916-1 | 20261124-1 |
| `alsa-sof-firmware` | 2026.09.1 | 2026.09.2 |
| `alsa-ucm` | 1.2.16.1-2 | |
| `mesa-dri-drivers`, `mesa-vulkan-drivers` | 26.2.3 | 26.2.8 |
| `libva-intel-media-driver` | 26.2.4 | 26.3.5 |
| `libcamera` | 0.7.2-3 | 0.7.2-6 |
| `pipewire` / `wireplumber` | 1.6.9 / 0.5.18 | 1.6.12 / 0.5.19 |
| `fwupd` | 2.1.8 | 2.1.10 |
| `thermald` | 2.5.13-2 | 2.5.13-3 |
| `intel-lpmd` | 0.1.0^git20260608 | |

Source: `dnf repoquery --releasever=45` against the Fedora 45 repositories on 2026-12-05 (`source`). An image built from current Fedora 45 gets the `updates` column; the installer runs on whatever kernel its media carries.

### Support matrix

| Component | Status on kiln (kernel 7.3.7) | Confidence |
|---|---|---|
| Graphics | `xe` with GuC 70.83.0, HuC 10.3.3, GSC 105.0.2.1397, DMC 2.36 | `measured` |
| Panel self-refresh | Under Fedora's default, Panel Replay with Selective Update, the boot passphrase screen flickers; kiln limits the panel to PSR1, which stops it | `measured`, `report` |
| Wi-Fi (BE211, `8086:e440`) | `iwlwifi` with `iwlmld`, firmware `c107`; on 6 GHz at 160 MHz, `iperf3` received 1049 Mbit/s over HE and 966 Mbit/s over EHT (802.11be) | `measured` |
| Bluetooth (`8086:e476`) | `btintel_pcie`, firmware `ibt-00a0-01a1` 110-44.26; controller up | `measured` |
| Speakers | Both CS35L56 load `spkid2` tuning and apply calibration; playback untested | `measured` |
| Microphones | A capture device and PipeWire source exist; recording untested | `measured` |
| Headphone jack | No jack PCM in the card | `measured` |
| RGB camera | USB UVC `0bda:55bc`, MJPEG and YUYV up to 1920×1080 | `measured` |
| IR camera | Same USB device, 360×360 greyscale node | `measured` |
| Presence sensor | HID sensor hub in the camera, IIO `prox` device | `measured` |
| Touchscreen | `LXT2021:00` (`29BD:3102`), `i2c_hid_acpi` and `hid-multitouch` | `measured` |
| Touchpad | Goodix `GXTP7863:00` (`27C6:0D4C`), `hid-multitouch`; no HID haptics page | `measured` |
| Ambient-light sensor (ISH) | linux-firmware's image fails ("cmd 2 failed 10"); Dell's 581.7785.0 image loads, and illuminance and colour sensors appear | `measured` |
| Keyboard backlight | No LED class device | `measured` |
| Battery charge limits | `charge_control_end_threshold` gives `ENXIO`, `charge_types` gives `EIO` | `measured` |
| Suspend (s2idle) | A 60 s RTC-woken suspend slept 58.4 s in hardware and resumed cleanly | `measured` |
| Thermal and power daemons | `thermald`, `intel_lpmd` and `power-profiles-daemon` active | `measured` |
| Watchdog | `iTCO_wdt` | `measured` |
| NPU | `intel_vpu` with `vpu_50xx_v1.bin`, `/dev/accel/accel0` | `measured` |
| Thunderbolt / USB4 | `thunderbolt` binds both DMA controllers; a USB4 host at the other end of a cable links at 10 Gb/s on each of two lanes, and `thunderbolt_net` moved 10.5 Gb/s in and 11.4 to 12.4 Gb/s out with `iperf3` ([how-to](../how-to/share-the-network-over-thunderbolt.md)) | `measured` |
| Firmware updates | fwupd sees an ESRT System Firmware entry (1.6.0) and other updatable devices; LVFS offers nothing | `measured` |

The sections below give the evidence for each row.

### Kernel and firmware baseline

The Fedora 45 release kernel already knows the platform: `xe` lists the Panther Lake graphics IDs `0xB080`–`0xB0B0` without `force_probe`, `iwlwifi` lists `0xE440` and `0xE340`, and `btintel_pcie` lists `0xE476` and `0xE376` (`source`, v7.2.11 `drivers/gpu/drm/xe/xe_pci.c`, `include/drm/intel/pciids.h`, `drivers/net/wireless/intel/iwlwifi/pcie/drv.c`, `drivers/bluetooth/btintel_pcie.c`). The installer should therefore have graphics, Wi-Fi and Bluetooth on day one. The 7.3.6 update adds the speaker-ID quirk below, so install updates before judging audio.

The CPU is family 6, model 204 (`0xCC`), stepping 3, from the CPUID `000C06C3` that selects the Panther Lake image (`source`, `platform.ini` in the BIOS package). Dell documents 8 cores, 4 P-cores and 4 LP E-cores, 12 MB cache and a 49 TOPS NPU (`documented`, *Specifications*). On this unit the CPU names itself `Intel(R) Core(TM) Ultra 7 355` with 8 threads, and DMI gives the product name `XPS 13 DX13260` (`measured`, `/proc/cpuinfo`, `/sys/class/dmi/id/product_name`).

### Graphics and display

- **Driver.** `xe` binds Panther Lake; `ptl_desc` covers both Panther Lake and Wildcat Lake IDs (`source`, v7.3.6 `drivers/gpu/drm/xe/xe_pci.c`). The graphics IP is Xe3 (`Xe3_LPG`, IP versions 30.00–30.05, same file). Fedora 45's firmware has `xe/ptl_guc_70.bin`, `xe/ptl_huc.bin`, `xe/ptl_gsc_1.bin` and the `i915/xe3lpd_dmc.bin` display microcontroller firmware (`source`, `linux-firmware` 20261124 file list and [WHENCE](https://gitlab.com/kernel-firmware/linux-firmware/-/raw/20261124/WHENCE)).
- **Panel.** Sharp `LQ134Z1`, EDID manufacturer `SHP` product `15DD`, one detailed mode 2560×1600 at 120 Hz (`measured`, `/sys/class/drm/card0-eDP-1/edid`), as an owner of another Panther Lake unit also reports (`report`, [omarchy discussion #14719](https://github.com/omacom/omarchy/discussions/14719)).
- **HDR and colour.** The panel declares HDR, in a DisplayID 2.0 extension rather than a CTA-861 block (`measured`, `edid-decode -c` 1.32.0 on the EDID above, which passes its conformity check):
  - Display Interface Features: RGB at 8 and 10 bpc, and two colour space and EOTF pairs, sRGB and BT.2020 with SMPTE ST 2084 (PQ). The base block gives 10 bits per primary.
  - Display Parameters: an active-matrix LCD with native depth 12 bpc and gamma 2.2; 500 cd/m² at full and at 10% coverage; 0.25 cd/m² minimum; primaries (0.680, 0.320), (0.265, 0.690), (0.150, 0.060) with a (0.313, 0.329) white, which are DCI-P3's primaries on D65.
  - Brightness Luminance Range: SDR from 25 to 500 cd/m², with no boost above SDR's 500.
  - Adaptive sync over 30–120 Hz, seamless.

  Whether Dell certifies the panel for a DisplayHDR tier is not established. Hyprland 0.57.2 reports `hdr: false` and `bt2020: false` for it, because libdisplay-info reads HDR from CTA-861 blocks only ([upstream issues](../upstream-issues.md#libdisplay-info--9f6f48a-hdr-declared-only-in-a-displayid-20-block-goes-undetected)); it drives the panel at `XRGB2101010` with the `srgb` preset (`measured`, `hyprctl monitors all`). The panel shows black while the connector's `Colorspace` is BT.2020 (kiln#155), so kiln keeps HDR off.
- **Firmware loaded.** DMC `i915/xe3lpd_dmc.bin` v2.36, GuC `xe/ptl_guc_70.bin` 70.83.0 on both GTs, HuC 10.3.3, GSC 105.0.2.1397 (`measured`, kernel log). `mei_gsc_proxy` bound the GSC proxy at 15 s on one boot; on the first boot `xe` logged "GSC proxy component not bound!" at 23 s (`measured`).
- **Self-refresh flicker.** The same owner saw jitter with stock settings; `xe.enable_panel_replay=0` stopped the jitter but left a purple bar (`report`, #14719). A proposed fix disabled PSR2 selective fetch and Panel Replay for this panel (`report`, [omarchy#12297](https://github.com/omacom/omarchy/pull/12297), closed). Upstream v7.3.6 disables eDP Panel Replay only for the XPS 14 (`0x0db9`) and XPS 16 (`0x0dba`), not for `0x0e54` (`source`, `drivers/gpu/drm/i915/display/intel_quirks.c`). Omarchy's kernel carries its own patch that disables PSR2 and Panel Replay for subsystem `1028:0e54` (`source`, [`0405-drm-i915-quirk-dell-xps13-dx13260-ptl-psr1-only.patch`](https://github.com/omacom/omarchy-pkgs/blob/master/pkgbuilds/linux-omarchy/0405-drm-i915-quirk-dell-xps13-dx13260-ptl-psr1-only.patch), last changed in commit `75d6d5497f`). Fedora's kernel has no such quirk. Under Fedora's default `xe` logs "Selective fetch area calculation failed in pipe A" at boot (`measured`), the selective-fetch path Omarchy's patch turns off. kiln applies the module-wide equivalent on the command line ([kernel page](dell-xps-13-dx13260-kernel.md#panel-self-refresh)):

  ```bash
  xe.enable_psr=1 xe.enable_panel_replay=0
  ```

  `enable_psr=1` limits self-refresh to PSR1 and `enable_panel_replay=0` turns Panel Replay off (`source`, `modinfo -p xe`). On the XPS 14, Panel Replay was measured to save about 5 W, so turning it off costs battery (`report`, [omarchy#11076](https://github.com/omacom/omarchy/pull/11076); a different model).
- **Self-refresh on this unit.** With Fedora's kernel and default parameters, the panel runs Panel Replay with Selective Update and Early Transport, not PSR1. The sink reports PSR with Early Transport, Panel Replay, and Panel Replay Selective Update with DSC support; the source was in `SLEEP` while the screen was static. FBC is off because Selective Update is on (`measured`, `i915_edp_psr_status` and `i915_fbc_status` in `/sys/kernel/debug/dri/0000:00:02.0/`). DMC reached DC6 840 times in the first 20 minutes (`measured`, `i915_dmc_info`). In that mode the screen flickers while Plymouth asks for the disk passphrase, and not at the desktop (`measured`, the operator's eyes). Under PSR1 the flicker is gone and the source enters self-refresh (`SRDENT`) when the screen is static (`measured`, 45.20261207.0). What PSR1 costs in battery against Panel Replay is not yet measured.
- **Night light tint.** On a Panther Lake unit running Omarchy's kernel, redrawn regions show a rose tint with night light on, which the reporter links to PSR (`report`, [omarchy#15882](https://github.com/omacom/omarchy/issues/15882)).
- **Touch.** Dell documents a touch panel (`documented`, *Specifications*). See [Input](#input).
- **Media.** Fedora ships `libva-intel-media-driver`, `intel-vpl-gpu-rt` and Mesa's Vulkan driver (`source`, Fedora 45 repositories). Through VA-API with Fedora's iHD driver 26.3.5 (`measured`, `ffmpeg` with `-hwaccel vaapi` and the `*_vaapi` encoders):
  - AV1 and VP9 decode on the GPU, and AV1 encodes at 1080p at about 8× real time.
  - H.264 and HEVC encoding fail with "not supported by driver". Fedora's build turns off H.264, HEVC, VVC and VC-1 for decode and encode alike (`source`, Fedora's `intel-media-driver` spec, which sets `AVC_Decode_Supported` and the rest to `no`).
  - `ffmpeg-free` decodes H.264 in software with OpenH264.
  - kiln now installs RPM Fusion's `intel-media-driver` and full `ffmpeg` instead ([ADR 0001](../adrs/0001-proprietary-drivers-and-firmware.md)). GPU decode and encode of H.264 and HEVC with them is not yet measured on this unit.
  - Flatpak apps use Flathub's `org.freedesktop.Platform.VAAPI.Intel` 26.08, whose iHD 26.3.5 decodes HEVC on the GPU: Moonfin 3.2.0 played a 3840×2160 HEVC Main 10 PQ stream at 23.976 fps with `hwdec-current=vaapi` and no dropped frames, at about 15% of one CPU, against about 63% decoding in software (`measured`, mpv's IPC properties). Moonfin decodes in software until its hardware decoding setting is turned on.

### Wi-Fi and Bluetooth

- **Wi-Fi.** Dell fits the BE211 to Core Ultra models (`documented`, *Specifications*). `iwlwifi` maps `0xE440`/`0xE340` to the `sc` MAC and names the WH radio "BE211" (`source`, v7.3.6 `drivers/net/wireless/intel/iwlwifi/pcie/drv.c`). Fedora 45 ships `iwlwifi-sc-a0-wh-b0-c101` through `c109` (`source`, `linux-firmware` 20261124). On this unit it is `8086:e440`, and `iwlwifi` loads `sc-a0-wh-b0-c107.ucode` (version 107.1b444747.0) with the `iwlmld` op mode (`measured`). On a 6 GHz access point that offers HE but not EHT, it associated at 160 MHz with a receive rate of 960 Mbit/s (HE-MCS 9, one stream) (`measured`, `iw dev wlp0s20f3 link`); the phy advertises EHT capabilities (`measured`, `iw phy`).
- **Wi-Fi 7 (EHT) receive bug.** Omarchy disables 802.11be on `8086:e440` and `8086:272b` because "iwlwifi's EHT RX path is broken", citing the XPS 14 and 16 (`source`, Omarchy v4.0.4 `install/hardware/intel/fix-wifi7-eht.sh`). On this model on kernel 7.3.8 the receive path works: on a 6 GHz access point offering EHT at 160 MHz, `iperf3` received 966 Mbit/s (`measured`, 2026-12-08; see Throughput). kiln doesn't run Omarchy's install-time hardware fixes, and on this unit `iwlwifi`'s `disable_11be` is `N` and the phy advertises EHT, so 802.11be is on (`measured`, `/sys/module/iwlwifi/parameters`, `iw phy`).
- **Transmit power and SAR.** Dell supplies Intel's Wi-Fi power tables as UEFI variables (`UefiCnvWlan*`), not ACPI methods, and `iwlmld` reads them from there (`measured`, `/sys/firmware/efi/efivars`, `tas_get_status` in debugfs). Decoded against `drivers/net/wireless/intel/iwlwifi/fw/uefi.h` (v7.3): the static SAR table `WRDS` is enabled, with per-chain limits of 72 to 100 in its units; `EWRD`'s extra profiles are disabled; `WGDS` sets no geographic limit; per-platform antenna gain `PPAG` has gains but `ppag_modes` 0, so it is off; time-averaged SAR `WTAS` is off (`tas_selection` 0, and the driver reports "Static Disabled Due To BIOS"); `SPLC` sets no platform limit (`measured`). These are the device's RF-exposure certification limits, so kiln leaves them as Dell set them. The laptop's transmit MCS sits below the access point's under the same signal, which the static SAR limit on its uplink would explain (`inferred`).
- **Throughput.** On a 6 GHz Wi-Fi 6E access point (HE only, 160 MHz, signal −59 to −60 dBm), the link received at HE-MCS 6 to 8 with two streams (1297 to 1730 Mbit/s) and transmitted at HE-MCS 3 to 4 (576 to 865 Mbit/s) (`measured`, `iw dev wlp0s20f3 link`, 2026-12-07). Over a gigabit WAN, four parallel HTTPS downloads moved 751 to 805 Mbit/s, while the round-trip time to 1.1.1.1 rose from 13 ms idle to an average of 21 to 23 ms and a maximum of 52 ms; four parallel uploads moved 195 Mbit/s, averaging 16 ms with a maximum of 34 ms (`measured`, commands below). Power save was off and the regulatory domain was US (`measured`, `iw dev wlp0s20f3 get power_save`, `iw reg get`). At home on 2026-12-08, on another 6 GHz access point that also offers HE only (160 MHz, −59 dBm; receive HE-MCS 7 to 8 with two streams, transmit HE-MCS 4 to 6), `iperf3` against the access point itself, which is wired to the LAN, moved 1049 Mbit/s received and 684 to 692 Mbit/s transmitted over four parallel streams, and 688 Mbit/s transmitted over one (`measured`, commands below). The round-trip time to the access point rose from 1.2 ms idle to an average of 26 ms (maximum 70 ms) while receiving and 34 ms (maximum 74 ms) while transmitting. Transmit is slower than receive because the laptop transmits at a lower MCS than the access point (`measured`, `iw dev wlp0s20f3 link`), and the 195 Mbit/s upload above is the WAN's limit, not the Wi-Fi's. On the same access point once it offered EHT beside HE (160 MHz, −63 dBm), the laptop associated with EHT, receiving at EHT-MCS 7 with two streams (1441 Mbit/s) and transmitting at EHT-MCS 3 with one or two streams (34 to 576 Mbit/s) (`measured`, `iw dev wlp0s20f3 link`). `iperf3` moved 966 Mbit/s received and 454 Mbit/s transmitted over four parallel streams, with the round-trip time averaging 22 ms (maximum 77 ms) while receiving and 31 ms (maximum 91 ms) while transmitting (`measured`, commands below). The signal was 4 dB weaker than in the HE runs and the transmit MCS lower, so this does not show EHT to be slower: at the same 160 MHz width, EHT's gains are 4096-QAM close to the access point and 320 MHz channels, neither available here (`inferred`).

```bash
iw dev wlp0s20f3 link
ping -i 0.2 1.1.1.1    # alongside each transfer, for latency under load
# Four of these in parallel, each four times in a row:
curl -s -o /dev/null -w '%{http_code} %{size_download}\n' 'https://speed.cloudflare.com/__down?bytes=25000000'
# Four of these in parallel, each sending 50 MB from /dev/urandom:
curl -s -o /dev/null --data-binary @up.bin 'https://speed.cloudflare.com/__up'
# On the LAN, against iperf3 -s on the access point:
iperf3 -c ACCESS_POINT -R -P 4 -t 15   # receive
iperf3 -c ACCESS_POINT -P 4 -t 15      # transmit
ping -c 80 -i 0.1 ACCESS_POINT         # alongside each, for latency under load
```

- **Bluetooth.** Dell documents Bluetooth 6.0 (`documented`, *Specifications*). `btintel_pcie` binds `0xE476` (PTL-H404) and `0xE376` (PTL-H484) (`source`, v7.3.6 `drivers/bluetooth/btintel_pcie.c`). It loads `intel/ibt-00a0-01a1-iml.sfi` and `ibt-00a0-01a1-pci.sfi`, firmware version 110-44.26, build 2026.44, with DDC parameters from `ibt-00a0-01a1-pci.ddc` (`measured`, kernel log). On Wildcat Lake, `btintel_pcie` fails to enter D2 on every s2idle suspend with Omarchy's kernel (`report`, [omarchy#21216](https://github.com/omacom/omarchy/issues/21216); other platform).

### Audio

Dell documents a Cirrus Logic CS42L43 codec on SoundWire, Cirrus smart amplifiers, two woofers, two tweeters and dual array microphones (`documented`, *Specifications*). Owners of Panther Lake units see two CS35L56 Rev B2 amplifiers on SPI behind the CS42L43 (`report`, #14719, [omarchy#11356](https://github.com/omacom/omarchy/issues/11356)).

What Fedora 45 provides:

- **SOF DSP.** `snd-sof-pci-intel-ptl` binds `0x4D28`, `0xE328` and `0xE428` (`source`, `modinfo` on Fedora's 7.3.6). `alsa-sof-firmware` 2026.09.2 ships `intel/sof-ipc4/ptl/sof-ptl.ri`, the Panther Lake libraries, SDCA function topologies and `sof-ptl-cs42l43-agg-l3-cs35l56-l2*` topologies (`source`, Fedora 45 file list).
- **Machine quirk.** `sof_sdw.c` marks `1028:0e54` "Dell XPS PTL" with `SOC_SDW_SIDECAR_AMPS` in both 7.2.11 and 7.3.6 (`source`).
- **Speaker ID.** The amplifiers' tuning depends on a speaker ID read from GPIOs. ACPI on this model describes two ID pins through one GPIO resource, so a stock driver reads one bit and lands on speaker ID 0, for which no tuning exists. `spi-cs42l43.c` has a DMI quirk that reads both bits; in 7.2.11 it lists only SKU `0E53`, and in 7.3.6 it lists `0E53` and `0E54` (`source`, `drivers/spi/spi-cs42l43.c` at both tags; patch on [linux-spi](https://lore.kernel.org/linux-spi/20260919134730.895381-1-rf@opensource.cirrus.com/), [kernel bug 221956](https://bugzilla.kernel.org/show_bug.cgi?id=221956)). Fedora 45's release kernel therefore needs the update for working speakers on this SKU.
- **Amplifier firmware.** `linux-firmware` 20261124 links `cirrus/cs35l56-b2-dsp1-misc-10280e54-spkid{1,2,3}` (`.wmfw`, `-ampl.bin`, `-ampr.bin`) to the `10280e53` tunings; there is no `spkid0` file (`source`, [WHENCE](https://gitlab.com/kernel-firmware/linux-firmware/-/raw/20261124/WHENCE)). Before those links existed, Panther Lake owners heard silent speakers with `FIRMWARE_MISSING` (`report`, #11356).
- **Status.** Omarchy retired its DX13260 audio workarounds on 2026-11-27 as obsolete once kernel and firmware caught up (`report`, [omarchy#20466](https://github.com/omacom/omarchy/pull/20466)). Which speaker ID a given unit reads varies; a Wildcat Lake unit read `spkid2` with the quirk and `spkid3` on another (`report`, [omarchy#9687](https://github.com/omacom/omarchy/issues/9687), [thesofproject/linux#5918](https://github.com/thesofproject/linux/issues/5918)).
- **On this unit.** Both amplifiers load `cirrus/cs35l56-b2-dsp1-misc-10280e54-spkid2.wmfw` and log "Calibration applied"; SOF firmware 2.15.0.1 boots (`measured`, kernel log). The card `sof-soundwire` offers Speaker, Deepbuffer Speaker, Microphone and three HDMI/DP playback devices, and PipeWire shows the speaker sink and a microphone source (`measured`, `aplay -l`, `wpctl status`). Playback and recording are untested. `sof_sdw` logs "no PCM in topology for HDMI converter 3" (`measured`).
- **Open problem.** A Panther Lake owner sees the `sof_sdw` card fail to probe intermittently with error `-16` (`report`, #14719). It hasn't happened on this unit in two boots (`measured`).
- **Headphone jack.** The card has no jack PCM (`measured`); whether the chassis has a 3.5 mm jack at all is unconfirmed here.

### Cameras

Dell documents an "FHD MIPI RGB and IR camera": RGB 1920×1080 at 30 fps, IR 360×360 at 15 fps, with IR emitters for Windows Hello (`documented`, *Specifications*). **This unit's camera is not MIPI.** It is a USB device on the standalone xHCI controller, Realtek `0bda:55bc` "Integrated_Webcam_FHD", and there is no IPU on the PCI bus (`measured`, `lsusb`, `lspci`).

- **Driver.** `uvcvideo` finds two UVC 1.50 functions (`measured`, kernel log). `/dev/video0` offers MJPEG and YUYV at up to 1920×1080; `/dev/video2` offers 8-bit greyscale at 360×360, the IR camera (`measured`, `ffmpeg -f v4l2 -list_formats all`). No out-of-tree driver is needed, and the IR camera is usable by face-recognition software that reads V4L2, such as Howdy; whether the IR emitters light is `unknown`.
- **Presence sensor.** The same USB device has a HID sensor-hub interface; `hid-sensor-hub` binds it and exposes an IIO device named `prox` (`measured`, `/sys/bus/hid/devices/0003:0BDA:55BC.0003`, `/sys/bus/iio/devices/iio:device0/name`). Its HID descriptor is a Sensor collection (usage page `0x20`). It could drive locking when the owner walks away; what it reports is untested.
- **Firmware.** fwupd lists the camera as updatable over DFU, version 61.81 (`measured`, `fwupdmgr get-devices`); LVFS has no release for it.
- **Earlier research.** The IPU7, USB-IO bridge and HM1092 findings in reports (`report`, [CachyOS/linux-cachyos#804](https://github.com/CachyOS/linux-cachyos/issues/804), [omarchy-pkgs#1213](https://github.com/omacom/omarchy-pkgs/pull/1213)) describe other configurations of the 2026 XPS family, not this unit.

### Input

- **Touchscreen.** `LXT2021:00`, HID `29BD:3102`, at ACPI `\_SB_.PC00.I2C4.TPL1`, on the I²C controller `00:19.0`, bound by `i2c_hid_acpi` and `hid-multitouch` (`measured`). Its HID descriptor is a Touch Screen collection (Digitizer `0x04`) plus a vendor collection (`0xFF01`), which the kernel lists as a second input device named "UNKNOWN" (`measured`). The Elan names in the BIOS image are for other panels.
- **Touchpad.** Goodix `GXTP7863:00`, HID `27C6:0D4C`, on I²C controller `00:19.1`, bound by `hid-multitouch` (`measured`). Its descriptor has Mouse, Touch Pad, Device Configuration and vendor (`0xFF00`) collections and no Haptics usage page (`0x0E`) (`measured`), so the kernel's HID haptic support (`CONFIG_HID_HAPTIC=y` in Fedora, `source`) doesn't apply. It isn't the Synaptics device at `i2c-VEN_06CB:00` that Omarchy's haptics daemon looks for (`source`, Omarchy v4.0.4 `bin/omarchy-hw-dell-xps-haptic-touchpad`). Dell documents haptic touchpad settings (`documented`, *Specifications*); whether click feedback works is untested. fwupd's `goodixtp` plugin lists its firmware, 0.393732, as updatable (`measured`).
- **Keyboard.** Backlit, with a Copilot key and a capacitive touch function row (`documented`, *Specifications*); Setup has a Keyboard Illumination setting (`documented`, *Service Manual*). The keyboard is the i8042 "AT Translated Set 2 keyboard"; `intel-hid`, "Dell WMI hotkeys" and "Dell Privacy Driver" add event devices (`measured`, `/proc/bus/input/devices`). `intel-hid` logs "failed to enable HID power button" (`measured`). There is no keyboard-backlight LED device, only the lock-key LEDs, `platform::micmute` and the Wi-Fi LED (`measured`, `/sys/class/leds`), so the backlight is controlled by firmware alone for now. The firmware's Dell SMBIOS token table, which `dell-smbios` reads, has none of the keyboard-backlight tokens `dell-laptop` looks for (`0x01E1`–`0x01E3`, `0x02EA`–`0x02EC`) (`measured`, `/sys/devices/platform/dell-smbios.0/tokens`). Function-row and Copilot-key behaviour are untested.
- **Fingerprint reader.** None documented (`documented` absence, *Specifications*), and none on the USB bus (`measured`).

### Sensors (ISH)

The ambient-light sensor sits behind Intel's Integrated Sensor Hub, ISH `8086:e445` (`documented` sensor, *Specifications*; PCI ID `measured`). `linux-firmware` 20261124 links `intel/ish/ish_ptl_39ceeaf8.bin` to Dell's `ish_ptl_39ceeaf8_581.7783.0.bin` (`source`, WHENCE). The kernel picks that name because `39ceeaf8` matches the system vendor and no more specific file exists (`measured`, the loader's log line). With it, this unit fails three times with "ISH loader: cmd 2 failed 10", and no ISHTP device appears (`measured`).

**Dell's newer image works.** Dell's Windows driver package [8T0WN](https://www.dell.com/support/home/en-us/drivers/driversdetails?driverid=8t0wn), version 3.20.7785.0, is listed for this model in Dell's catalog (`source`, `FOLDER14626827M/1/Intel-Integrated-Sensor-Solution-Driver_8T0WN_WIN64_3.20.7785.0_A00.EXE` in the 0E54 catalog). Its INF maps SKU `0E54` (Panther Lake) to `FwImage/0004/ishS_SI_581.7785.0.bin` (SHA-256 `47dd738c…74fa1b`) and `0E53` (Wildcat Lake) to `FwImage/0007/ishS_SI_584.7785.0.bin` (`source`, `IshHeciExtensionTemplate.inf`). Tested without changing `/usr`, by writing a directory to `/sys/module/firmware_class/parameters/path` that held the 7785 image as `intel/ish/ish_ptl_39ceeaf8.bin`, then reloading `intel_ish_ipc` (`measured`):

- The loader reports "FW base version: 5.8.1.7785", and `ish-hid` enumerates two HID sensor hubs (`8087:0AC2`).
- Two IIO devices named `als` appear. One reports illuminance and intensity. The other also reports chromaticity x/y and colour temperature (3644 K in a lit room).
- A 60-second s2idle suspend with the ISH running slept 57.9 s in hardware and resumed with the sensors present. One illuminance read after resume returned 0; whether that reflects darkness or a stalled sensor is untested.

Another `1028:0e54` owner reports the same fix (`report`, [omarchy#18281](https://github.com/omacom/omarchy/issues/18281)). The ISH's runtime PM stays `on` whether or not its firmware loads (`measured`). `iio-sensor-proxy` isn't in kiln's image, so nothing reads the sensors yet; Fedora ships 3.9 (`source`, Fedora 45 repositories), and Omarchy has no automatic brightness of its own.

### Power, suspend and thermal

- **s2idle.** `/sys/power/mem_sleep` offers `[s2idle] deep` (`measured`). A 60-second `rtcwake -m freeze` suspend worked on mains power with the lid open: the hardware slept for 58.4 of the 60 seconds (`/sys/power/suspend_stats/last_hw_sleep`), suspending devices took 0.44 s and resuming them 1.24 s, and Wi-Fi reassociated within 4 s (`measured`, kernel log). Lid-close suspend, a long suspend on battery, and drain per hour are untested.
- **Idle residency.** At idle with the screen on, the package spent most of its time in PC10 and the PMC reported 697 s in substate S0i2.1 within the first 20 minutes (`measured`, `/sys/kernel/debug/pmc_core/package_cstate_show` and `substate_residencies`). Panther Lake reaches its S0i2 substates at runtime, not only in suspend.
- **Profiles.** `intel_pstate` drives all eight CPUs; `platform_profile` offers `low-power balanced performance`, and on the first boot both it and the energy-performance preference were `performance`, with `power-profiles-daemon`, `thermald` and `intel_lpmd` all active (`measured`).
- **Runtime power management.** Every device with a driver that allows it suspends at idle except the ISH, whose runtime PM is `on` (`measured`, `power/control` under `/sys/bus/pci/devices`). The CPU spends most idle time in C10 (`measured`, `cpuidle` statistics). On Wildcat Lake, Omarchy's kernel hung entering suspend where the stock kernel did not (`report`, [omarchy#12190](https://github.com/omacom/omarchy/issues/12190)), and hibernation aborted once with `ENOMEM` in `suspend_nvs_save()` (`report`, [omarchy#17824](https://github.com/omacom/omarchy/issues/17824)). Neither result transfers.
- **thermald.** 2.5.13 lists family 6 model `0xcc` as "Panther Lake L" (`source`, `src/thd_platform_intel.cpp` line 83 at v2.5.13).
- **intel-lpmd.** Fedora 45 ships `/etc/intel_lpmd/intel_lpmd_config_F6_M204.xml` for this CPU model (`source`, package file list).
- **Platform drivers.** Fedora builds `intel_hfi`, the INT340x thermal drivers, `intel_pmc_core`, `dell-wmi-sysman` and `dell-pc` (`source`, kernel configuration). A Panther Lake owner sees `ucsi_acpi` PPM init timeouts (`report`, #14719); this unit logged none (`measured`). `dell_laptop`, `dell_wmi`, `dell_smbios` and `dell_smm_hwmon` load; `dell_smm_hwmon` reads one fan (0 RPM at idle, maximum 8000) and four temperatures (`measured`, `sensors`).
- **ACPI warnings at boot.** These are firmware-table defects, not driver failures (`measured`, by searching the AML in `/sys/firmware/acpi/tables`):
  - `\_SB.BGNV`, `BGMA`, `BGMS` and `BGIA` are defined in both `CpuSsdt` and `BigSsdt`, and `\_SB.PC00.PTMA`, `PTMS` and `PTIA` in both the DSDT and `BigSsdt`. The kernel reports these as `AE_ALREADY_EXISTS` and keeps the first definition.
  - `PDatTabl` refers to `\_SB_.IETM.TFN1`, a fan that `DptfTabl` never defines. In `DptfTabl`, `_ART` holds invalid packages and `_TRT` is empty. thermald therefore gets no adaptive or passive cooling tables from ACPI.
- **Battery charge limits.** On this unit, reading `charge_control_end_threshold` fails with `ENXIO` and `charge_types` with `EIO`, and `/sys/class/firmware-attributes` doesn't exist (`measured`). The battery charge-mode tokens (`0x0341`–`0x034A`) are in the token table, all with location `0xFFFF` (`measured`), which is why the attributes exist. The firmware still refuses the calls behind them. The battery is a 52 Wh "DELL RG0NJ67U" (`measured`). On Wildcat Lake with BIOS 1.6.0, writes to the charge thresholds also fail with `ENXIO` and `dell-wmi-sysman` does not bind (`report`, [omarchy#17137](https://github.com/omacom/omarchy/issues/17137); other platform). Dell documents a Battery Charge Configuration setting in Setup (`documented`, *Service Manual*), which works regardless of Linux.
- **Underpowered chargers stop the boot.**
  - *Symptom.* On a charger below 65 W the firmware shows an adapter warning before the boot loader and waits there for a key, however long that takes. An unattended reboot never reaches the disk unlock, and the device stays off the network until someone presses a key. On 2026-12-07 two reboots spent 6 min 48 s and 32 min 46 s in firmware, against 7 to 9 s on the usual charger (`measured`, `systemd-analyze`; the owner saw the warning). On 2026-12-08, with a 60 W charger, three reboots spent 7 min 22 s, 4 min 16 s and 2 min 10 s. On 2026-12-24, with a 45 W charger, one spent 37 min 12 s (`measured`).
  - *Cause.* Dell's preboot log on the EFI system partition, `EFI/dell/logs/diags_current.xml`, records each one as `POWER_SUPPLY`, for example "WARNING: A 45W AC power adapter has been detected, which is less than the recommended 65W adapter originally shipped", with `TimeOutSeconds` 0 (`measured`). The 60 W charger gave the same message with "60W". The warning comes from Setup's "Adapter Warnings" option, which "enables or disables the warning messages during boot when the adapters with less power capacity are detected" and is on by default (`documented`, *Service Manual*, Advanced menu, Table 5).
  - *Fix.* In Setup (F2), Advanced, turn "Adapter Warnings" off, before the setup password is set ([install step 2](../how-to/install-on-bare-metal.md#2-set-up-the-firmware)). Until a boot on a small charger is measured with it off, reboot unattended only on a 65 W or larger charger.
  - *Not from Linux.* kiln can't turn the warning off from the device. `dell-wmi-sysman` doesn't bind (`modprobe: No such device`), because the firmware publishes none of the WMI GUIDs it needs, such as `F1DDEE52-…-9BF4` for BIOS attributes or `70FE8229-…` for passwords (`measured`, `/sys/bus/wmi/devices`), so `/sys/class/firmware-attributes` never appears. The SMBIOS token table has a "Power Warning" pair, `0x010E` (enable) and `0x010F` (disable), at location `0x800B`. Just after the 45 W warning, the firmware reported `0x010F` as active (`measured`, libsmbios 2.4.3), the same reading that matches Secure Boot's state for its tokens. The pair therefore isn't shown to be "Adapter Warnings", and kiln doesn't write it. Once the setup password is set, any write from the OS would need it.
- **FRED.** Fedora's kernel has `CONFIG_X86_FRED=y`, and at v7.3.6 the documented default for `fred=` is `on`, so FRED is active on Panther Lake without a parameter (`source`, `Documentation/admin-guide/kernel-parameters.txt` at v7.3.6).

### Boot time

A boot with no pending update, unlocked by TPM so the passphrase prompt costs nothing, on release 45.20261209.0: 8.4 s (firmware) + 1.2 s (loader) + 0.59 s (kernel) + 3.2 s (initrd) + 3.9 s (userspace), `graphical.target` reached 3.9 s into userspace (`measured`, `systemd-analyze`, 2026-12-08). Releases 45.20261208.0 and .1 took 4.6–4.7 s in userspace on the same boot path; the difference is the font caches below.

- **Font caches.** Until 45.20261209.0 every fontconfig cache in the image was stale on a device: rechunking clamps the font directories' mtimes (`bin/kiln-build`), and fontconfig accepts a cache only when it matches its directory's mtime (`source`, fontconfig 2.18.4 `src/fccache.c`, `FcCacheTimeValid`). Each process's first font lookup scanned every font. At boot that was Plymouth's: `plymouth --ping` waited 1.04–1.16 s for plymouthd while Pango's fontconfig thread scanned, `plymouth-read-write.service` took 1.1 s, and `sysinit.target` waited for it (`measured`, a timing drop-in on the unit; plymouthd's main thread sat in `futex_do_wait` and mapped `FiraCodeNerdFontMono-Regular.ttf` meanwhile). The image now gives font directories and caches mtime 0; the ping takes 6 ms and `sysinit.target` comes at 2.1 s instead of 2.9 s (`measured`).
- **The network gates logins.** NetworkManager takes 1.06 s to start, about half of it setting a random MAC address for Wi-Fi scanning (`set-hw-addr` in its log), and then starts `wpa_supplicant`; `network.target` follows at 3.7 s (`measured`). `systemd-user-sessions.service` is ordered after `network.target`, so that at shutdown sessions stop before the network does, and SDDM waits for it because it removes `/run/nologin` (`source`, the units' `After=`). Both orderings stay.
- **The first boot after an update** runs `ldconfig.service` (2.1 s) and `atomic-update-ca-trust.service` (1.4 s) once, before `sysinit.target`; both have `ConditionNeedsUpdate=/etc`. The second regenerates the CA trust store before `systemd-resolved` can read it for DNS-over-TLS (`source`, the unit's comments), so it stays on the path.

### Watchdog

`i2c-i801` registers the TCO watchdog for Panther Lake-H (`0xe322`) and -P (`0xe422`) SMBus controllers, but skips it when ACPI provides a WDAT table or when TCO is disabled in hardware (`source`, v7.3.6 `drivers/i2c/busses/i2c-i801.c`, `i801_add_tco`). Fedora builds both `iTCO_wdt` and `wdat_wdt` (`source`). On this unit it is `iTCO_wdt` (`measured`, `/sys/class/watchdog/watchdog0/identity`).

### Lockdown and out-of-tree modules

Under integrity lockdown the kernel loads only signed modules. Fedora's kernel modules are signed by Fedora; anything built locally, such as Omarchy's IPU7 or HM1092 DKMS stacks, must be signed by a key the kernel trusts, in practice a Machine Owner Key enrolled through shim (`source`, kernel configuration above). kiln's image-based design would build and sign such modules at image build time; for this machine none is needed unless the camera work below goes that way.

## Omarchy v4.0.4

What Omarchy v4.0.4 (commit `c668141`) runs for Intel and Dell hardware, and what applies here (`source`, `git -C omacom/omarchy show v4.0.4:<path>`). kiln uses Fedora's kernel, so Omarchy's kernel patches (`linux-omarchy`) do not carry over; the display quirk above is the one that matters.

| Script | What it does | Matches this machine | On kiln |
|---|---|---|---|
| `install/hardware/intel/video-acceleration.sh` | Installs `intel-media-driver`, `libvpl`, `vpl-gpu-rt` | Yes | Fedora packages: `libva-intel-media-driver`, `libvpl`, `intel-vpl-gpu-rt` |
| `install/hardware/vulkan.sh` | Installs `vulkan-intel` | Yes | `mesa-vulkan-drivers` |
| `install/hardware/intel/lpmd.sh` | Installs and enables `intel-lpmd` on CPU models 151, 154, 170, 172, 183, 186, 189, 191, 204 with a battery | Yes (model 204) | Fedora `intel-lpmd` |
| `install/hardware/intel/thermald.sh` | Installs and enables `thermald` on CPU model ≥ 42 with a battery | Yes | Fedora `thermald` |
| `install/hardware/intel/sof-firmware.sh` | Installs `sof-firmware` when an Intel SOF audio device exists | Yes | Fedora `alsa-sof-firmware` |
| `install/hardware/intel/fred.sh` | Adds `fred=on` through a Limine drop-in on Panther Lake graphics | Yes | Not needed: FRED is on by default in 7.3 |
| `install/hardware/intel/fix-wifi7-eht.sh` | Writes `options iwlwifi disable_11be=Y` for `8086:e440`/`8086:272b` | Yes: the card is `8086:e440` (`measured`, `lspci -nn`) | Not set. 802.11be is on (`disable_11be=N`), and on an access point without it the link is 802.11ax, 160 MHz on 6 GHz, with no drop or iwlwifi error over five hours (`measured`, `iw dev link` and the journal, 2026-12-07). Revisit on an 802.11be access point |
| `install/hardware/intel/ipu7-camera.sh` | Installs `intel-ipu7-camera` if ACPI `OVTI08F4` exists | No (FHD sensor, not OV08X40) | Not applicable |
| `install/hardware/dell-xps-touchpad-haptics.sh` | Installs `dell-xps-touchpad-haptics` on an XPS with `i2c-VEN_06CB:00` (Synaptics) | No: the touchpad is Goodix `27C6:0D4C`, with no HID haptics page (`measured`, [Input](#input)) | Not applicable |
| `install/hardware/speaker-tuning.sh` | Installs `lsp-plugins-lv2` when a speaker tuning matches; `dell-xps-2026` matches SKUs `0DB9`/`0DBA` only | No (XPS 14/16 only) | Not applicable |
| `install/user/hardware/dell/xps13-text-scaling.sh` | Sets text size 11 when the product name matches `DX13260` | Yes | Desktop preference, not hardware |
| `install/hardware/fix-synaptic-touchpad.sh` | Loads `psmouse synaptics_intertouch=1` for PS/2 Synaptics touchpads | Probably not (I²C touchpad) | Not applicable |
| `install/hardware/bluetooth.sh`, `network.sh`, `set-wireless-regdom.sh` | Enable Bluetooth; disable `iwd` and `systemd-networkd`; set the regulatory domain from the timezone | Generic | Generic |
| `install/hardware/fix-fkeys.sh` | Sets `hid_apple fnmode=2` | No (Apple keyboards) | Not applicable |

`bin/omarchy-hw-dell-xps-oled` matches an XPS with Panther Lake graphics and EDID panel ID `30e4`; the reported DX13260 panel is a Sharp LCD, so it does not match (`source`, `report`). v4.0.4 has no DX13260 audio or display workaround; those arrived later and have since been retired or moved into Omarchy's kernel ([omarchy#20466](https://github.com/omacom/omarchy/pull/20466), [omarchy#15698](https://github.com/omacom/omarchy/pull/15698)).

The `intel-ipu7-camera` package (omarchy-pkgs `1.0.6-2`) builds Intel's out-of-tree IPU7 driver, vision driver, camera HAL, `icamerasrc`, `v4l2loopback` and `v4l2-relayd` as DKMS modules tuned for the OV08X40. It is the wrong stack for this machine's sensor and would need module signing under lockdown (`source`, [omarchy-pkgs](https://github.com/omacom/omarchy-pkgs) recipe at `5fe23673`).

## Install-day checklist

Run these in order on the hardware and record the answers back into this page.

Identity:

- [x] Confirm the platform: `cat /sys/class/dmi/id/product_sku` reads `0E54`, and `cat /sys/class/dmi/id/bios_version` gives the BIOS version. Update to the latest BIOS before testing anything else, through whichever path below works. Done: `0E54`, BIOS 1.6.0, the latest.
- [x] Record PCI IDs: `lspci -nn` for graphics (`8086:b0xx`), Wi-Fi (`8086:e440`?), Bluetooth (`8086:e476`?), ISH (`8086:e445`), IPU (`8086:b05d`) and the SOF audio device. Done: see the [support matrix](#support-matrix); there is no IPU.

Firmware Setup (F2):

- [ ] Advanced: enable "IPv4 HTTP Support" (and IPv6 if wanted). Look for any field that accepts a URL; record its location if one exists.
- [ ] Advanced: turn "Adapter Warnings" off, then reboot on a 45 W charger and confirm `systemd-analyze` shows seconds in firmware, not minutes. Read tokens `0x010E` and `0x010F` again to learn whether they follow the option.
- [ ] Thunderbolt: record the defaults of "Thunderbolt Boot Support" and "Pre-boot Modules".
- [ ] Look for any Wi-Fi network or SSID setting in pre-boot.
- [ ] Security, Secure Boot, Expert Key Management: record every item under Custom Mode. Is there "Append from File", "Enroll KEK Using File" or a per-key delete? Which file types does the file browser list, and does it read only FAT?
- [ ] Confirm the Camera, Microphone and Audio toggles in Setup are on before testing those devices.
- [ ] Security: record what the admin password protects and whether "UEFI Firmware Capsule Updates" stays on.

HTTP boot:

- [ ] With a Realtek RTL8153 or RTL8156 USB-C adapter and DHCP serving an HTTP boot URL, does F12 offer an HTTP boot entry, and does Fedora's shim load?
- [ ] Repeat with an ASIX AX88179 adapter to confirm it is not supported.
- [ ] Try an `https://` URL to see whether TLS works.
- [ ] Try pointing the URL at the installer ISO (RAM disk boot) and at `EFI/BOOT/BOOTX64.EFI`; record which works.
- [ ] Check whether F12 lists any Wi-Fi HTTP boot entry.

Secure Boot:

- [x] Before changing anything, save the factory variables: `efi-readvar` or copies of `PK`, `KEK`, `db`, `dbx` from efivarfs. Record which Microsoft certificates are present, in particular whether the 2011 KEK is. Done; see [Secure Boot](#secure-boot).
- [ ] If Setup can append to db and KEK, try that first: it keeps Dell's PK and Microsoft's KEK without clearing anything.
- [ ] Otherwise, clear keys and check the state: `SetupMode` variable present or absent, `AuditMode` and `DeployedMode` values, `SecureBoot` value.
- [ ] Record the key size that enrols successfully (start with RSA-2048).
- [ ] After enrolment: Microsoft UEFI CA 2011 and 2023 in db, dbx restored, Secure Boot enabled, `cat /sys/kernel/security/lockdown` shows `[integrity]`, `mokutil --sb-state` reports enabled.
- [ ] Confirm "Reset All Keys" restores the factory state, so the experiment is reversible.

Firmware updates:

- [x] `fwupdmgr get-devices`: does a System Firmware device with an ESRT entry appear? Does `fwupdmgr get-updates` offer anything? Done: System Firmware 1.6.0 has an ESRT entry; LVFS offers nothing.
- [ ] Does F12 show "BIOS Flash Update"? If so, does it accept Dell's `.exe` from the ESP?
- [ ] With an admin password set, does each working update path still work, and does it prompt?

Hardware under Fedora 45 (kernel 7.3.6; measured on 7.3.7):

- [x] Display: flicker with defaults, on the boot passphrase screen only; gone under `xe.enable_psr=1 xe.enable_panel_replay=0`.
- [ ] Display: compare battery draw under PSR1 and Panel Replay with `powertop` or `upower`.
- [ ] Wi-Fi: associate on a Wi-Fi 7 access point; watch for receive stalls in EHT mode; record the firmware file `iwlwifi` loads. Partly: firmware `c107`; associated with EHT at 160 MHz and received 966 Mbit/s without a stall over a 15-second `iperf3` run; a stall over hours of use is unwatched, and 320 MHz is untested.
- [ ] Bluetooth: record the firmware file from `dmesg`; pair a device; suspend and resume. Partly: firmware `ibt-00a0-01a1`; pairing untested.
- [ ] Audio: `dmesg | grep -i spkid` shows a speaker ID of 1, 2 or 3 and `Calibration applied`; reboot ten times and count `sof_sdw` probe failures with `-16`; test the headset jack and the internal microphones.
- [x] Cameras: `ls /sys/bus/acpi/devices/` and `cat /sys/bus/acpi/devices/*/hid` for sensor IDs (`OVTI*`, `HIMX*`, `INTC10*`); check that `intel_ipu7`, `intel_cvs` and `usbio` bind; run `cam -l` and capture a frame with `cam -c 1 --capture=1`. Superseded: the camera is USB UVC; see [Cameras](#cameras).
- [x] Touchscreen: `libinput list-devices` shows it; record the driver (`intel_quicki2c`, `intel_quickspi` or `i2c_hid_acpi`). Done: `i2c_hid_acpi`.
- [x] Touchpad: check whether `/sys/bus/i2c/devices/i2c-VEN_06CB:00` exists and whether clicks give haptic feedback without a daemon. Done: Goodix, not Synaptics; no HID haptics.
- [ ] Keyboard backlight and function row: brightness keys, `/sys/class/leds/*kbd_backlight*`, function-row keys under `wev` or `evtest`.
- [x] Ambient light: `ls /sys/bus/ishtp/devices/` and `monitor-sensor`; if ISH fails with `cmd 2 failed 10`, test Dell's 8T0WN image. Done: linux-firmware's fails, and Dell's 7785 image works.
- [ ] Suspend: `cat /sys/power/mem_sleep`; suspend for 30 minutes; read `/sys/kernel/debug/pmc_core/slp_s0_residency_usec` before and after. Partly: a 60 s suspend slept 58.4 s in hardware.
- [x] Power daemons: `systemctl status thermald intel_lpmd` both active without errors. Done.
- [x] Charge limits: check whether `/sys/class/power_supply/BAT0/charge_control_end_threshold` exists and accepts a write. Done: it exists and reads fail with `ENXIO`.
- [x] Watchdog: `cat /sys/class/watchdog/watchdog0/identity`. Done: `iTCO_wdt`.
- [ ] Thunderbolt: `boltctl list` with a dock or USB4 device attached. Partly: a USB4 host at the other end of a cable isn't a bolt device, so `boltctl list` stays empty and the link needs no authorisation; no dock yet.

## Where Dell's documentation differs from the order's description

- **Touch.** The order describes the panel as 13.4" 2560×1600 at 30–120 Hz; Dell documents it as a touch panel ("13.4", Touch, Eyesafe", 500 nits, anti-glare) (`documented`, *Specifications*).
- **IR camera.** Reported but unconfirmed in the order; Dell documents an RGB plus IR camera with IR emitters (`documented`).
- **Fingerprint reader.** Absent in the order and absent from Dell's documentation (`documented`).
- **Wi-Fi.** BE211 matches Dell's documentation for Core Ultra models; the Core 5 320 model gets the BE213 instead (`documented`).
- **Thunderbolt 4.** Dell documents two Thunderbolt 4 (USB4) ports on Core Ultra models and USB 3.2 Gen 2 on the Core 5 320 model (`documented`).
- **Graphics.** Dell documents only "Intel Graphics"; Linux identifies the graphics as Xe3 (`source`).
- **Operating system.** Dell supports Windows 11 only (`documented`, *Specifications*).
