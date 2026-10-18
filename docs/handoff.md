# Handoff: picking kiln back up

Where kiln stands and what to do next, for whoever continues it. The plan lives in skift project `kiln` on core (`ssh core skift ready --project kiln`); this page says what the graph cannot.

## State as of 2026-10-18 03:30 PDT

- **The desktop is Omarchy v4.0.4** (`c668141`), installed the way its own `omarchy` and `omarchy-settings` packages lay it out (`files/scripts/omarchy.sh`), with its system setup at image build (`files/scripts/omarchy-system.sh`) and its user setup at first login (`kiln-omarchy-provision.service`). Differences from vanilla Omarchy: [differences-from-omarchy.md](differences-from-omarchy.md).
- **Omarchy's packages** are mapped to Fedora 44 in [omarchy-packages.md](omarchy-packages.md). The 16 that Fedora lacks and v4.0.4 uses have RPM specs under `packages/`, translated from Omarchy's PKGBUILDs (omarchy-pkgs `5fe23673`), each built in its own BlueBuild stage. All 16 build for amd64 and natively for arm64, and install together into the image.
- **Last verified end to end**: commit `41e4050` (before the kiln-built packages), from a clean checkout: `bin/kiln-reproduce` 16/16 checks; Omarchy's own suites on the VM, `test/cli` pass and `test/shell` 232/237 files (the 5 failures are documented differences).
- **Built but not yet installed and checked**: commit `391673a`, which adds the 16 packages. Its image was built natively on the kiln VM, and its install volume is on the Mac at `~/.cache/kiln/iso/kiln-oemdrv-391673a.iso` (sha256 `44f9602d8bcaa90336dc1de3e366b89e3eca3d5e64370bb309be0260309e377e`).
- **The running VM** (`kiln` in Parallels, 10.211.55.12) is the 41e4050 install with the 16 RPMs, skopeo and xorriso layered on live, and holds the native build of 391673a (`~/kiln`, podman storage). It is disposable.

## Next steps, in order

1. **Reinstall from the built volume and check it** (kiln#7): `KILN_ISO=~/.cache/kiln/iso/kiln-oemdrv-391673a.iso bin/kiln-reproduce`, then `bin/kiln-omarchy-tests`. About 20 minutes; replaces the VM; needs nothing from core.
2. **Close the package nodes.** Ivy chose the build approach (RPM specs in the repo); kiln#5 records it and waits for her to close it (`skift complete kiln#5 --result "RPM specs in repo"`). Then each package node under kiln#6 can be completed from the comment on it, then kiln#6, kiln#10 and kiln#7.
3. **Decide ttfx's pin.** The spec packages 0.5.0, what Omarchy's stable channel serves today; the 4.0.4 package snapshot pinned 0.3.2. Every other package follows the snapshot.
4. **Later, gated on Ivy**: kiln#36 (set up a COPR), then kiln#37 (move the package builds there); kiln#11 (where the repo is hosted, and whether public).

## How to work on kiln

- **Builds**: `bin/kiln-build` builds the image where it runs; `bin/kiln-reproduce` builds on core (`KILN_BUILD_HOST`) unless `KILN_ISO` names a volume built elsewhere. arm64 builds natively on the kiln VM in about 35 minutes for the whole image, against hours under qemu on core.
- **core is shared**: it runs Ivy's services and other agents' work. On 2026-10-18 about nine concurrent qemu builds there made it stop responding (`core:/tmp/root-cause.md`). Run heavy builds elsewhere when possible, and never several at once on core.
- **Reaching the VM**: SSH as `ivy` with the operator's key. Omarchy's firewall rate-limits new SSH connections (`ufw limit 22/tcp`), so reuse one connection (`-o ControlMaster=auto -o ControlPath=~/.cache/kiln/ssh-%C`). When SSH is unavailable, `bin/kiln-console` logs in over the VM's serial socket and runs commands, sudo included; `--put` copies a file. The console password is `~/.cache/kiln/console-password` on the Mac.
- **Iterating on image scripts**: any change under `files/` makes BlueBuild redo the whole package install (about 30 minutes under qemu). Test scripts first in a container from the last cached layer before the script module (`podman images -a --filter dangling=true`).
- **Bugs in other software** go in [upstream-issues.md](upstream-issues.md) as they are found.

## References

- Omarchy at v4.0.4: `~/src/github.com/basecamp/omarchy` (`git show v4.0.4:<path>`; the working tree is on another branch).
- Omarchy's PKGBUILDs: `~/src/github.com/omacom/omarchy-pkgs` (`git show 5fe23673:pkgbuilds/<name>/PKGBUILD`).
- What Omarchy's installer does, step by step: [omarchy-install-inventory.md](omarchy-install-inventory.md).
