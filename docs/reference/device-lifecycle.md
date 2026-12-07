# Device lifecycle

What a kiln device does across upgrades, rollback and a Fedora major, as [test-lifecycle](../../install/test-lifecycle) measures it in the Secure Boot VM ([test-an-image-in-the-vm.md](../how-to/test-an-image-in-the-vm.md#upgrade-it-roll-it-back-and-cross-a-fedora-major)). The figures are from 2026-12-07, on a VM installed by `bin/kiln-acceptance` from a rehearsal of `0aee988`, upgraded through three more rehearsals of it and one built from `fedora-bootc:44`. bootc's own behaviour on the composefs backend is in [composefs-lifecycle.md](../spikes/composefs-lifecycle.md).

## Upgrades

Each step moves `stable` in the local registry, runs `bootc upgrade` on the device and reboots with `systemctl reboot`.

| Step | Layers fetched | Compressed | `bootc upgrade` |
|------|----------------|------------|-----------------|
| A release of the same Fedora major | 3 of 65 | 175 of 5,239 MB | 10–14 s |
| Fedora 44 to 45 | 63 of 65 | 5,179 of 5,239 MB | 17 s, 10 s |
| Fedora 45 to 44 | 63 of 65 | 4,944 of 5,003 MB | 41–44 s |

- **A release fetches only the layers that changed.** The three same-major releases differ in one file, and the image's late layers carry it. A release with package updates moves the layers those packages are in.
- **A Fedora major is an ordinary release.** The device follows `stable`, which named a Fedora 44 build and then a Fedora 45 one; `bootc upgrade` took it across with nothing else done, and it booted with its local state intact. Nearly every layer is new, so it is a full download.
- Times are against a registry on the same host. Over the network the download dominates.

## Storage

| After | ESP used | UKIs | Loader entries | composefs images | `/sysroot/composefs` | State dirs |
|-------|----------|------|----------------|------------------|----------------------|------------|
| install | 118M | 1 | 1 | 4 | 11,028M | 1 |
| an upgrade, staged | 236–353M | 2–3 | 1–2 | 8–12 | 11,410–17,948M | 2–3 |
| an upgrade, booted (two Fedora 45 UKIs) | 236M | 2 | 2 | 12 | 11,791M | 3 |
| an upgrade, booted (one Fedora 44, one Fedora 45) | 230M | 2 | 2 | 12 | 17,948M | 3 |

- **The ESP holds the booted and rollback UKIs, and the staged one until reboot.** Usage after each reboot stays within the few MiB that UKIs from different builds differ by; nothing is cleaned by hand.
- **The composefs repository keeps what three deployments use** (booted, rollback and one more state directory) and collects the rest at the next upgrade. With a Fedora 44 build among them it holds two nearly disjoint sets of objects; once that build leaves the three, the repository returns to 11,791M.

## Rollback and local state

`bootc rollback` and a reboot boot the previous deployment, with the one it left as the rollback.

These survive every upgrade, the rollback and both Fedora majors:

- an edit to `/etc/hosts`, a file the image ships;
- a file created in `/etc`;
- a file in `/var/lib`;
- a file in the owner's home.

`/etc/issue` is a symlink into `/usr/lib`, which is read-only, so it can't be edited locally.

## Booting

- **The disk passphrase prompt waits as long as the owner takes.** In the VM a passphrase typed five minutes after the prompt unlocks and boots (`install/test-unlock`).
- **A second wrong passphrase powers the device off**, with no shell offered. systemd-cryptsetup makes three tries, and in a boot from a measured UKI the first goes to the TPM (systemd's `src/cryptsetup/cryptsetup.c`), so two are left for passphrases. The command line carries `rd.shell=0`, so any failure before the root is mounted does the same.
- **The boot menu reaches the previous deployment**: holding Space as the device starts shows systemd-boot's menu. Each entry names its release, such as `kiln 45.20261207.8`; the first is the default and the second boots the rollback. A local build reads `kiln dev.SHA`, its commit. The name lives only in the UKI's copy of os-release (`Containerfile.seal`), so the running system still reports Fedora.
- **Fedora 44's systemd-stub adds no serial `console=`**, unlike Fedora 45's, so a Fedora 44 build asks for the passphrase only on the screen; the VM tests type it on the keyboard then.
