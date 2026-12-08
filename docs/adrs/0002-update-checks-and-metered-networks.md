---
status: accepted
date: 2026-12-07
---

# Check for updates on any network, and download them only on unmetered ones

## Context and Problem Statement

kiln's laptop goes onto phone hotspots and slow public Wi-Fi, where an update shouldn't use up hotspot data or crowd the link. Today nothing updates it on its own, but only by accident:

- Fedora's `bootc-fetch-apply-updates.timer` is enabled. It runs `bootc upgrade --apply --quiet`, which downloads, stages and **reboots**. It never fires, because the timer and its service both carry `ConditionPathExists=/run/ostree-booted`, and the composefs backend doesn't create that file (checked on the XPS 13: the timer has never elapsed).
- `fwupd-refresh.timer` is disabled, and Flatpak has no update timer. Four Flatpak apps are installed.
- Omarchy's "Update System" runs `omarchy-update`, which uses pacman and does nothing useful on kiln ([differences-from-omarchy.md](../differences-from-omarchy.md)).

Devices follow `stable`, which moves only when a release is promoted ([releases.md](../reference/releases.md)), so an update is one promotion's worth of change.

**What an update costs.** bootc downloads only the layers the booted image lacks. Measured between consecutive releases, compressed, out of an image of 5.0–5.3 GB in 65 layers:

| From | To | New layers | Download |
|------|----|-----------:|---------:|
| kiln 45.20261207.3 | .4 | 5 | 485 MB |
| kiln-dev 45.20261207.2 | .3 | 5 | 517 MB |
| kiln 45.20261207.0 | .1 | 18 | 1.5 GB |
| kiln 45.20261207.4 | .5 | 15 | 1.4 GB |
| kiln-dev 45.20261207.5 | .6, a new Fedora base | 19 | 1.6 GB |

So an update is 0.5–1.6 GB, and 1.4 GB even without a base change: layers churn between builds of similar content. That churn is worth cutting separately; this decision has to hold at today's sizes.

**What tells kiln a link is expensive.** NetworkManager's metered flag (`GENERAL.METERED`): `yes` or `no`, set on the connection, or guessed. Android hotspots advertise metering over DHCP, so NetworkManager guesses `yes`. iPhone hotspots don't, so they read `no (guessed)`, the same as home Wi-Fi: the XPS 13 on home Wi-Fi reads `no (guessed)`. An iPhone hotspot has to be marked once, by hand: `nmcli connection modify SSID connection.metered yes`. `bootc upgrade --check` fetches only the manifests, a few kilobytes.

## Decision Drivers

- **No surprise data use** on a hotspot.
- **No surprise reboots.** The laptop asks for the disk passphrase at boot, and a reboot mid-work loses work.
- **Stay current** when that's cheap: security fixes shouldn't wait for the owner to remember.
- **Tell the owner what's pending**: the version, and the download size before it's spent.
- **Little machinery**: kiln is one person's workstation.

## Considered Options

1. Manual only.
2. Check automatically and notify; download on request.
3. Check automatically; download automatically only on unmetered links, and apply at the next reboot.
4. Fedora's apply-and-reboot timer, with the condition fixed.

| Option | Data on a metered link | Data on an unmetered link |
|--------|------------------------|---------------------------|
| 1 | none | none until asked; then 0.5–1.6 GB |
| 2 | a few KB per check | a few KB per check; 0.5–1.6 GB when asked |
| 3 | a few KB per check | 0.5–1.6 GB per promotion, unasked |
| 4 | 0.5–1.6 GB per promotion, and a reboot | the same |

## Decision Outcome

Chosen: **option 3**, by the owner on 2026-12-07.

- **A `kiln-update.timer` MUST replace Fedora's**, and the image MUST mask `bootc-fetch-apply-updates.timer`, so a future bootc that creates `/run/ostree-booted` can't start rebooting the laptop.
- **Check every 6 hours** while online, on any link: `bootc upgrade --check`.
- **Download only when `GENERAL.METERED` on the default route is `no` or `no (guessed)`.** Then `bootc upgrade` without `--apply`: it stages the update for the next boot and never reboots. The download runs at idle CPU and I/O priority. A NetworkManager dispatcher script stops it when the default route changes to a metered link. Whether the next try reuses the layers already fetched on the composefs backend has to be checked before this is built.
- **On a metered link, notify instead**: "kiln 45.YYYYMMDD.N is available, 1.4 GB. Download now?" The size is the sum of the layers the booted image lacks. Accepting runs the same download.
- **After staging, notify once**: "kiln 45.YYYYMMDD.N will start at the next restart." There is no countdown and no reboot.
- **Flatpak follows the same rule**: `flatpak preinstall` and `flatpak update --noninteractive` after a check, only on an unmetered link.
- **fwupd refreshes its metadata on unmetered links** and notifies about firmware updates. It never installs them on its own: a firmware update needs a reboot on AC power, and the owner chooses when.
- **Marking a hotspot is one step**, from the network menu or with `nmcli`, and the docs say so. Without it, an iPhone hotspot looks unmetered and gets the download.
- Omarchy's "Update System" action runs the same check and download, so the menu does something real.

### Consequences

- Good: on home Wi-Fi the laptop stays current with no action, and a restart is all an update needs.
- Good: on an Android hotspot or a marked one, nothing large moves without a yes.
- Bad: **an unmarked iPhone hotspot gets the download.** That's the main risk. It's mitigated only by marking it once, and by stopping the download when the link turns metered, which an unmarked hotspot never does.
- Bad: there is no bandwidth cap. bootc has none, and systemd has no setting that throttles a unit's network traffic. On slow public Wi-Fi the download competes with the owner's traffic until it finishes, so it runs at idle priority and can be stopped from the notification.
- Neutral: a staged update waits for the next restart however long that takes. Pending updates are named in the notification, so they aren't forgotten.

## Rejected Options

### Manual only

No data surprises, but security fixes wait for the owner to remember. That defeats a promoted, tested `stable`.

### Check and notify, download on request

This is safe everywhere, but every update needs a click even on home Wi-Fi. Option 3 keeps this as its metered-link behaviour.

### Fedora's apply-and-reboot timer

It downloads on any link, hotspots included, and reboots on its own. A reboot stops at the disk passphrase, and work in progress is lost. It suits servers, not a laptop.

## More Information

- `man bootc-upgrade` on a device (bootc 1.17.1): `--check`, and `--apply`, which reboots.
- [NetworkManager's `connection.metered`](https://networkmanager.dev/docs/api/latest/nm-settings-nmcli.html).
- Measured with `skopeo inspect --raw` on consecutive releases, summing the compressed sizes of layers the newer image's manifest has and the older one's lacks.
