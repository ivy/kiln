---
status: accepted
date: 2026-12-26
---

# The owner's dotfiles own the developer environment

## Context and Problem Statement

Omarchy ships a developer environment along with its desktop: a bash setup, a prompt, configuration for terminals, tmux, git, Neovim, herdr, lazygit and opencode, and stubs for a dozen AI tools written at first login. Its files reach a home from `/etc/skel` when the account is created.

The owner has dotfiles that cover the same ground, applied with chezmoi. The two collide in ways that don't announce themselves:
- Where both have a file, the dotfiles replace the seeded one. Where only Omarchy has it, the seeded file stays and takes effect: `~/.config/starship.toml` changed the prompt of an owner whose dotfiles rely on Starship's defaults.
- Seeded files are copied once. An image update never reaches them, so they age in every home they were copied to.

## Decision Drivers

- **One source for each behaviour** ([ADR 0003](0003-a-fedora-flavor-of-its-own.md)). A conflict that resolves silently is a reason to take a piece out.
- **Whoever builds on kiln brings dotfiles**, their own or [the owner's](https://github.com/ivy/dotfiles).
- **`/usr` is read-only**, so what dotfiles can't install per user has to be in the image.

## Considered Options

- The image leaves the developer environment to dotfiles
- The dotfiles take over the desktop's configuration too
- Both keep shipping it, and the dotfiles delete what Omarchy seeds

## Decision Outcome

Chosen: **the image leaves the developer environment to dotfiles**. The test for where a setting belongs: if it should be there on a kiln machine that isn't the owner's, it belongs in kiln; if it is the owner's taste, it belongs in the dotfiles.

- The image MUST NOT seed configuration for the shell, prompt, terminal emulator, multiplexer, editor, git or command-line tools, or install developer tools at first login. `install/policy-checks` checks `/etc/skel` and the package list.
- The image SHOULD NOT carry a tool that only a developer environment uses and that dotfiles can install per user.
- The image MUST carry what dotfiles need and can't install: chezmoi, mise, zsh, tmux, compilers, and the libraries tools build against.
- The image keeps command-line tools the desktop itself runs, with their configuration: btop on its key binding, foot as the terminal for the desktop's TUIs, Neovim as the default text editor, unconfigured.
- Desktop defaults stay in the image, under `/usr`. The owner's own key bindings, input preferences and monitor layout belong in the dotfiles, in the small files `~/.config/hypr/hyprland.lua` loads after the defaults.

### Consequences

- **Good:** nothing kiln seeds competes with the dotfiles, and there is one place to look for each setting.
- **Good:** the image loses three packages kiln built itself, two COPRs, and 88 MB of Neovim plugins copied into every home.
- **Bad:** an account without dotfiles gets Fedora's plain bash, and Ghostty and Neovim as they come. Ghostty then lacks the bindings that Super+C and Super+V send to terminals.
- **Bad:** Omarchy's key bindings for tmux and herdr do nothing useful until dotfiles supply the tools. The keymap audit decides whether they stay.
- **Neutral:** homes that already exist keep the files they were given.

## Rejected Options

### The dotfiles take over the desktop's configuration too

One repository would hold everything the owner sees. But the desktop's configuration depends on the versions in the image, so the two would have to change together, and the owner would maintain a copy of defaults that image updates improve today.

### Both keep shipping it, and the dotfiles delete what Omarchy seeds

The dotfiles would have to list every file Omarchy might seed, on every machine they are applied to, and follow each change to that list.
