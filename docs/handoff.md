# Handoff: picking kiln back up

Where kiln stands and what to do next, for whoever continues it. The plan lives in skift project `kiln` (`skift ready --project kiln`); this page says what the graph cannot. The design kiln is moving to, a sealed, network-installed workstation, is in [architecture.md](architecture.md).

## State as of 2026-10-18 10:55 UTC

- **The desktop is Omarchy v4.0.4** (`c668141`), installed the way its own `omarchy` and `omarchy-settings` packages lay it out (`files/scripts/omarchy.sh`), with its system setup at image build (`files/scripts/omarchy-system.sh`) and its user setup at first login (`kiln-omarchy-provision.service`). Differences from vanilla Omarchy: [differences-from-omarchy.md](differences-from-omarchy.md).
- **Omarchy's packages** are mapped to Fedora's in [omarchy-packages.md](omarchy-packages.md). The 16 that Fedora lacks and v4.0.4 uses have RPM specs under `packages/`, translated from Omarchy's PKGBUILDs (omarchy-pkgs `5fe23673`), each built in its own stage of the `Containerfile`. All 16 install together into the image.
- **Last verified end to end**: commit `391673a`, with all 16 kiln-built packages, installed from an image and install volume built natively on the kiln VM (`~/.cache/kiln/iso/kiln-oemdrv-391673a.iso`, sha256 `44f9602d8bcaa90336dc1de3e366b89e3eca3d5e64370bb309be0260309e377e`) into a fresh VM: `bin/kiln-reproduce` 16/16 checks, all 16 packages installed, ufw-docker's rules in `/etc/ufw/after.rules`; Omarchy's own suites, `test/cli` pass and `test/shell` 232/237 files (the 5 failures are documented differences).
- **The running VM** (`kiln` in Parallels on the operator's Mac) is that install. It is disposable.

## Next steps, in order

The work continues in the workstation epic, kiln#40, which follows [architecture.md](architecture.md). The Parallels parity work (kiln#1) is closed. Moving the package builds to a COPR (kiln#36, kiln#37) is parked until the workstation work is done.

One open choice from the parity work: ttfx's pin. The spec packages 0.5.0, what Omarchy's stable channel served at the time; the 4.0.4 package snapshot pinned 0.3.2. Every other package follows the snapshot.

## How to work on kiln

- **Builds**: `bin/kiln-build --sign test|release|none [platform] [tag]` builds the image where it runs, for linux/amd64 by default, one stage at a time under a memory and CPU cap. `--sign test` seals it with the test db key for VMs, `sudo … --sign release` with the release key for devices, and `--sign none` builds the unsealed rootfs stage, which is how arm64 is built. `bin/kiln-reproduce` builds arm64 on the build host (`KILN_BUILD_HOST`) unless `KILN_ISO` names a volume built elsewhere. Build arm64 on an arm64 host: the whole image took about 35 minutes natively on the kiln VM, against hours under qemu on the build host. A build that fails or is interrupted removes the working containers podman left in the image store; `bin/kiln-build clean` removes those of a build that was killed outright, which would otherwise keep their images from being pruned.
- **Image stores**: builds use two. The calling user's (`~/.local/share/containers/storage`) holds test builds, rehearsals and `localhost/kiln:quick`; root's (`/var/lib/containers/storage`) holds release and dev builds. Each keeps the build cache as `localhost/kiln-cache:STAGE-ARCH` tags and the pinned bases. A successful build removes the images its tags named before it, and the cache tags of stages it no longer tags; a release removes its own image when it ends, released or not. Neither prunes the whole store, which other projects share. To free space by hand without losing the cache, `podman image prune` (with `sudo` for root's store) removes untagged images that nothing is built on; `--all` also removes the cache, and the next build compiles every package again.
- **Releases**: `sudo bin/kiln-release` builds with the release keys and publishes `ghcr.io/ivy/kiln` as `candidate`, signed and with an SBOM and provenance; `bin/kiln-release --rehearse` runs the same steps against the local test registry with the test keys ([publish-a-release.md](how-to/publish-a-release.md)).
- **Updates**: Renovate ([renovate.json5](../renovate.json5)) proposes the Fedora base images' digest bumps, as one change, and Omarchy's release; nothing merges itself. Build and check an update in the VM before releasing it. The kiln-built packages follow the Omarchy pin and aren't tracked one by one.
- **The build host is shared**: it runs the operator's services and other agents' work. On 2026-10-18 about nine concurrent qemu builds there made it stop responding. Run heavy builds elsewhere when possible, and never several at once on it.
- **Reaching the VM**: SSH as `ivy` with the operator's key. Omarchy's firewall rate-limits new SSH connections (`ufw limit 22/tcp`), so reuse one connection (`-o ControlMaster=auto -o ControlPath=~/.cache/kiln/ssh-%C`). When SSH is unavailable, `bin/kiln-console` logs in over the VM's serial socket and runs commands, sudo included; `--put` copies a file. The console password is `~/.cache/kiln/console-password` on the Mac.
- **What the image is made of**: the `Containerfile` builds on `fedora-bootc` (pinned by digest). Its package stages build the RPMs from `packages/`; the final stage installs the packages listed in `image/packages.txt` from Fedora, the COPRs and Tailscale, then the kiln-built RPMs, then `files/system/`, then runs `files/scripts/`, then enables services.
- **Iterating on image scripts**: a change under `files/` rebuilds only the steps from `COPY files/system/` on, because the package installs before it stay cached. Test a script first in a container from the last cached layer (`podman images -a --filter dangling=true`). To see a change on the installed desktop, `bin/kiln-desktop-check --build --only STEP` upgrades the VM `bin/kiln-acceptance` left instead of installing again ([test-an-image-in-the-vm.md](how-to/test-an-image-in-the-vm.md#iterate-on-a-change-to-the-image)); full acceptance gates a merge to main.
- **Bugs in other software** go in [upstream-issues.md](upstream-issues.md) as they are found.

## References

- Omarchy at v4.0.4: `~/src/github.com/omarchy/omarchy` (`git show v4.0.4:<path>`; the working tree is on another branch).
- Omarchy's PKGBUILDs: `~/src/github.com/omacom/omarchy-pkgs` (`git show 5fe23673:pkgbuilds/<name>/PKGBUILD`).
- What Omarchy's installer does, step by step: [omarchy-install-inventory.md](omarchy-install-inventory.md).
