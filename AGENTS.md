# Working on kiln

kiln is a sealed Fedora Atomic desktop image, built from `Containerfile` and booted with bootc. Read [docs/vision.md](docs/vision.md) and [docs/architecture.md](docs/architecture.md) before changing how it behaves; decisions are in [docs/adrs](docs/adrs).

## Where things go

- `image/packages.txt`: packages from Fedora and the enabled repositories
- `packages/`: RPM specs kiln builds itself, one `Containerfile` stage each
- `files/system/`: files copied into the image as they are
- `files/scripts/`: how Omarchy is installed; kiln's changes to it are patches in `omarchy-patches/`
- `install/`: the installer, its tests and the checks on an installed device

Desktop defaults belong here. Shell, editor, terminal and personal preferences belong in the owner's dotfiles ([ADR 0004](docs/adrs/0004-dotfiles-own-the-developer-environment.md)).

## Trying a change

- On a kiln device: `bin/kiln-local` builds the checkout and stages it ([how-to](docs/how-to/build-on-the-laptop.md)). Ask before rebooting a device someone is using.
- For this boot only: `sudo bootc usr-overlay`, then edit `/usr`.
- `/usr` is read-only, so programs in the image call system interpreters by absolute path: the owner's PATH may put other versions first.
- Restart Noctalia with `/usr/libexec/kiln/launch-shell`, started through Hyprland, not by killing it.

There is no CI. Releases are built, signed and tested on the build host: [publish-a-release.md](docs/how-to/publish-a-release.md) and [test-an-image-in-the-vm.md](docs/how-to/test-an-image-in-the-vm.md). Don't edit scripts in `bin/` or `install/` while one of them runs.

## Rules

- The repository is public. No hostnames, addresses, network names, registry names or credentials in files or commit messages.
- Private keys never enter the repository, an image layer, a build argument or a log.
- Never push an unsigned image.
- Update the docs a change makes wrong in the same commit. Documents say how things are, not how they came to be.
- Commits follow Conventional Commits and say why.
