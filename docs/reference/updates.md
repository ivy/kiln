# Updates

How a kiln device finds, downloads and starts a newer release, and what it does on a metered network. The policy and its reasons are [ADR 0002](../adrs/0002-update-checks-and-metered-networks.md); what a release is and how one becomes `stable` is [releases.md](releases.md).

## What runs

| When | Unit | What it does |
|------|------|--------------|
| 10 minutes after boot, then every 6 hours | `kiln-update.timer` → `kiln-update.service` | `bootc upgrade --check` against the image the device follows, and `fwupdmgr refresh` on an unmetered link |
| After a check, on an unmetered link | `kiln-update-download.service` | `bootc upgrade` without `--apply`, which stages the release for the next boot, then installs and updates the Flathub apps |
| When the default route changes | `/usr/lib/NetworkManager/dispatcher.d/90-kiln-update` | stops a download when the link turns metered, and starts one on offer when it turns unmetered |
| When the state changes | `kiln-update-notify.path` (each user) | tells the owner what the check found |

Fedora's `bootc-fetch-apply-updates.timer` is masked: it would apply an update by rebooting.

Nothing reboots the device. A staged release starts at the next restart, and the one running now stays in the boot menu as the rollback ([device-lifecycle.md](device-lifecycle.md)).

The download runs at idle CPU and I/O priority. Nothing caps its bandwidth: bootc has no limit, and systemd can't throttle a unit's traffic.

## Metered links

NetworkManager decides whether the default route is metered (`Metered` on `org.freedesktop.NetworkManager`). kiln downloads only when it is `no` or `no (guessed)`; unknown counts as metered. Android hotspots say they're metered; iPhone hotspots don't, so mark one once:

```bash
nmcli connection modify "HOTSPOT" connection.metered yes
```

On a metered link the check still runs, since it fetches only the manifest, and the owner sees the release and its size with **Download now**. The size is what bootc reports the download adds: the layers the running image lacks.

A download stopped when the link turns metered starts over: bootc 1.17.5 on the composefs backend keeps nothing it fetched. In the VM, with 141.2 MB on offer, a download stopped after 24 MB was followed by one that moved 147 MB in one run and 174 MB in another, so nothing was reused (`install/test-update` logs both figures).

## The state

`/run/kiln-update/state` holds what the last check or download found, as `KEY=VALUE` lines:

| Key | Values |
|-----|--------|
| `status` | `current`, `available`, `downloading` or `staged` |
| `running` | the release running now |
| `version` | the release on offer or staged, from the image's `org.opencontainers.image.version` label |
| `size` | what the download adds, as bootc prints it, such as `1.4 GB` |
| `metered` | `yes` or `no`, for the default route when it was written |
| `firmware` | how many firmware updates fwupd offers |

`kiln-update` prints it. `kiln-update now`, which Omarchy's "Update System" notification runs as `omarchy-update`, checks and downloads at once, on any link, then offers to restart into the staged release. It needs 10 GiB free under `/sysroot`, as Omarchy does under `/`. `omarchy-update-available` says whether a release is on offer or staged. The owner may start both units without a password, at the keyboard ([50-kiln-update.rules](../../files/system/usr/share/polkit-1/rules.d/50-kiln-update.rules)).

## Notifications

Each finding is told once:

- **On offer, metered**: "kiln 45.YYYYMMDD.N is available", with the size and **Download now**.
- **Staged**: "kiln 45.YYYYMMDD.N will start at the next restart". It replaces the offer, as a later release replaces either.
- **Firmware**: fwupd offers an update. kiln never installs firmware on its own: it needs a restart on AC power, so the owner runs `fwupdmgr update`.

A notification follows a change to the state, so a finding made before the owner logged in is told at the next check.

## Flathub apps

kiln's Flathub apps, one file each in `/usr/share/flatpak/preinstall.d`, are installed by `flatpak preinstall` (`man flatpak-preinstall`), and every installed Flatpak is updated, after each check and at boot, on an unmetered link only. A missing one is also installed as soon as an unmetered link comes up, so a new install has them within minutes of its first connection. An app the owner uninstalls stays uninstalled, and one whose file leaves the image is uninstalled. Flathub is the only Flatpak remote kiln sets up: Fedora's registry, which Fedora adds as the remote `fedora`, is left out, and a device that had it has it disabled once, since `flatpak preinstall` would take an app from it as well and its sign-in needs a desktop session. Enabling it again (`flatpak remote-modify --system --enable fedora`) sticks, and stops the apps it also holds from installing at boot.
