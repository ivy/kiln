# Handoff: picking kiln back up

Where kiln stands and what to do next, for whoever continues it. The plan lives in skift project `kiln` (`skift ready --project kiln`); this page says what the graph cannot. The design kiln is moving to, a sealed, network-installed workstation, is in [architecture.md](architecture.md).

## State as of 2026-10-18 10:55 UTC

- **The desktop is Omarchy v4.0.4** (`c668141`), installed the way its own `omarchy` and `omarchy-settings` packages lay it out (`files/scripts/omarchy.sh`), with its system setup at image build (`files/scripts/omarchy-system.sh`) and its user setup at first login (`kiln-omarchy-provision.service`). Differences from vanilla Omarchy: [differences-from-omarchy.md](differences-from-omarchy.md).
- **Omarchy's packages** are mapped to Fedora 44 in [omarchy-packages.md](omarchy-packages.md). The 16 that Fedora lacks and v4.0.4 uses have RPM specs under `packages/`, translated from Omarchy's PKGBUILDs (omarchy-pkgs `5fe23673`), each built in its own BlueBuild stage. All 16 build for amd64 and natively for arm64, and install together into the image.
- **Last verified end to end**: commit `391673a`, with all 16 kiln-built packages, installed from an image and install volume built natively on the kiln VM (`~/.cache/kiln/iso/kiln-oemdrv-391673a.iso`, sha256 `44f9602d8bcaa90336dc1de3e366b89e3eca3d5e64370bb309be0260309e377e`) into a fresh VM: `bin/kiln-reproduce` 16/16 checks, all 16 packages installed, ufw-docker's rules in `/etc/ufw/after.rules`; Omarchy's own suites, `test/cli` pass and `test/shell` 232/237 files (the 5 failures are documented differences).
- **The running VM** (`kiln` in Parallels on the operator's Mac) is that install. It is disposable.

## Next steps, in order

The work continues in the workstation epic, kiln#40, which follows [architecture.md](architecture.md). The Parallels parity work (kiln#1) is closed. Moving the package builds to a COPR (kiln#36, kiln#37) is parked until the workstation work is done.

One open choice from the parity work: ttfx's pin. The spec packages 0.5.0, what Omarchy's stable channel served at the time; the 4.0.4 package snapshot pinned 0.3.2. Every other package follows the snapshot.

## How to work on kiln

- **Builds**: `bin/kiln-build` builds the image where it runs; `bin/kiln-reproduce` builds on the build host (`KILN_BUILD_HOST`) unless `KILN_ISO` names a volume built elsewhere. arm64 builds natively on the kiln VM in about 35 minutes for the whole image, against hours under qemu on the build host.
- **The build host is shared**: it runs the operator's services and other agents' work. On 2026-10-18 about nine concurrent qemu builds there made it stop responding. Run heavy builds elsewhere when possible, and never several at once on it.
- **Reaching the VM**: SSH as `ivy` with the operator's key. Omarchy's firewall rate-limits new SSH connections (`ufw limit 22/tcp`), so reuse one connection (`-o ControlMaster=auto -o ControlPath=~/.cache/kiln/ssh-%C`). When SSH is unavailable, `bin/kiln-console` logs in over the VM's serial socket and runs commands, sudo included; `--put` copies a file. The console password is `~/.cache/kiln/console-password` on the Mac.
- **Iterating on image scripts**: any change under `files/` makes BlueBuild redo the whole package install (about 30 minutes under qemu). Test scripts first in a container from the last cached layer before the script module (`podman images -a --filter dangling=true`).
- **Bugs in other software** go in [upstream-issues.md](upstream-issues.md) as they are found.

## References

- Omarchy at v4.0.4: `~/src/github.com/omarchy/omarchy` (`git show v4.0.4:<path>`; the working tree is on another branch).
- Omarchy's PKGBUILDs: `~/src/github.com/omacom/omarchy-pkgs` (`git show 5fe23673:pkgbuilds/<name>/PKGBUILD`).
- What Omarchy's installer does, step by step: [omarchy-install-inventory.md](omarchy-install-inventory.md).
