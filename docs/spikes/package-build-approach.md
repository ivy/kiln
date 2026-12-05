# Spike: how kiln builds the packages Fedora lacks

Omarchy installs a handful of its own tools (ttfx, gliff, owe, aether, omacalc, ...) and a few AUR packages that Fedora does not carry. kiln has to produce them somehow, and the choice decides reproducibility, provenance, the cost of a second architecture, how an update lands, and whether an account outside this repository is involved. This spike compares three ways and proves one with ttfx, the smallest of them.

## Options

| | (a) spec in this repo, built in a BlueBuild stage | (b) Fedora COPR | (c) binaries straight into the image |
|---|---|---|---|
| What is committed | a spec, a `sources` checksum file, patches | a spec, plus the COPR project's settings outside git | a build snippet per package in the recipe |
| Reproducibility | the upstream tag is pinned by checksum; Rust and Go dependencies are vendored from the lockfile, so rpmbuild runs offline and a rebuild of the same commit yields the same inputs | the same spec gives the same inputs, but the build runs on Copr's builders, against whatever the Fedora mirrors hold that day; Copr keeps the SRPM | whatever the toolchain fetches at build time; nothing pins the dependency tree unless each snippet does it by hand |
| Signing and provenance | the SRPM (spec, tarball, vendor tarball) is a build output and can be published next to the RPM; the image's own signature (cosign, when kiln publishes) covers the installed files; RPM-level signing is possible with a key in the repo's CI later | Copr signs every RPM with a per-project GPG key and keeps build logs and SRPMs public | the image signature only; no package record (`rpm -q` knows nothing about the file), no SRPM |
| Multi-arch | the stage builds for the image's `--platform`, so arm64 and amd64 come from one recipe; on the build host arm64 runs under qemu (numbers below) | Copr has native aarch64 and x86_64 builders, so the second architecture is free and fast | same as (a): built in the image's platform under qemu, but once per package snippet rather than in a cacheable stage |
| How an update lands | bump `Version` and `sources`, commit, rebuild the image; the RPM is rebuilt in the stage (podman caches the layer until the spec changes) | bump the spec, push to Copr, wait for the build, rebuild the image; two systems have to agree on the version | edit the snippet, rebuild the image |
| Account or secret | none: everything runs on the build host with podman | a Fedora account (FAS) and a Copr API token in whatever runs the builds; Copr's terms require the sources to be free software, which Omarchy's are | none |
| Effort per package | one spec (Rust: 40 lines with Fedora's cargo macros; Go: `go_rpm_macros`, the same shape); the harness is shared | the same spec, plus the Copr project and chroots | a snippet that installs the toolchain and runs `cargo install` or `go build`; cheaper for the first package, no cheaper for the tenth, and nothing checks what it produced |
| Image size and cleanliness | the toolchain never enters the image; the RPM is installed from a bind mount that leaves no layer | the same | the toolchain must be installed in the image and removed again, or run in a stage and copied, which is (a) without the RPM |

## Recommendation: (a), specs in this repo built in a stage

The deciding property is that a kiln commit describes the whole image, inputs included. With (a) a checkout and podman are all that is needed to rebuild an image whose packages match, and the same spec works for both architectures with no second system to keep in step. (b) is the right answer for software meant for other Fedora users and would be worth it if build time under emulation became the bottleneck; it is the better place for quickshell, which is large and which Fedora already packages (kiln's build of it is a version bump of Fedora's own spec, exactly what Copr is for). (c) gives up the package record and the dependency pin for a saving that is one spec per package, and makes the image's contents something `rpm -qa` cannot describe.

What would change the recommendation:

- Build time. ttfx, 29 packages in its `Cargo.lock`, compiles in 16 minutes under qemu against 1 minute natively (see the build record). gliff is a 12-crate workspace with Vulkan and VA-API bindings, and quickshell is a Qt build; if the stage for a package like those runs for hours under emulation, build that package on Copr (or on native aarch64 when kiln has it) and keep the small ones in the stage.
- A second consumer. If anything other than kiln wants these RPMs, publishing them (a Copr, or a channel like the build host's own) beats rebuilding them inside every image.
- Signing requirements. If kiln's images are to be installed from a registry with `gpgcheck=1` on the packages themselves, Copr's signing is free and (a) would need its own key management.

## What the proof does

- `packages/ttfx/ttfx.spec` packages ttfx 0.5.0, the release Omarchy v4.0.4 ships, with Fedora's cargo macros; `packages/ttfx/sources` pins the upstream tarball by sha256.
- `packages/rpmbuild` runs inside any Fedora 44 container: installs the build tools and the spec's BuildRequires, fetches the tarball from the spec's URL, checks it against `sources`, runs `cargo vendor --locked` and tars the result as the spec's `Source1`, runs `rpmbuild -ba`, copies the RPMs to `<out>/RPMS` with `createrepo_c` metadata and the SRPM to `<out>/SRPMS`.
- `packages/build <name> [platform]` runs that script in a throwaway `docker.io/library/fedora:44` for the platform, writing `out/packages/<arch>/`. It is how a spec is developed and checked without building an image.
- `docs/spikes/package-build-approach/recipe.yml` is a minimal BlueBuild recipe: a stage `rpms` from `fedora:44` that copies `packages/` in and runs the same script, and one `containerfile` snippet in the image that bind-mounts the stage's `RPMS` directory as a dnf repository for one `dnf5 install`. Nothing of the stage persists in the image.
- `docs/spikes/package-build-approach/build` is `bin/kiln-build` pointed at that recipe. The real recipe and script are untouched.

## Omarchy's PKGBUILDs are the source of each spec

Every Omarchy-only tool kiln must build has a `pkgbuilds/<name>/PKGBUILD` in [omacom/omarchy-pkgs](https://github.com/omacom/omarchy-pkgs), with the upstream tag and its sha256 pinned, and that repository's `bin/build --arch aarch64` builds it in a container under makepkg. Translating each PKGBUILD into a spec is the per-package method under option (a), not a fourth mechanism: makepkg's output is an Arch package, and there is no honest way to turn one into an RPM with its dependencies intact, so the PKGBUILD is read, not run. The spec is written by hand from it (the shapes below are mechanical, but the dependency names are not), and the PKGBUILD's pins are what the spec carries. Of the eighteen, ttfx, gliff, herdr and hyprland-preview-share-picker are `cargo build`; cliamp is `go build`; owe is meson; owe-lockfeed, omasnap and quickshell are cmake; the rest install prebuilt files or scripts.

| PKGBUILD | spec | note |
|---|---|---|
| `pkgname`, `pkgver`, `pkgrel`, `pkgdesc`, `url`, `license` | `Name`, `Version`, `Release: N.kiln%{?dist}`, `Summary`, `URL`, `License` | `pkgrel` restarts at 1 in kiln; the changelog names the Omarchy release it mirrors |
| `source=("$pkgname-$pkgver.tar.gz::$url/archive/refs/tags/v$pkgver.tar.gz")` and `sha256sums` | `Source0: %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz` and the same hash in `packages/<name>/sources` | the same bytes; `rpmbuild` verifies the hash before it unpacks |
| extra `source=` entries (patches, hooks, helper scripts) | `Patch0`, `Source2`...: patches as files in `packages/<name>/`, applied by `%autosetup -p1`; libalpm hooks have no RPM counterpart and become `%post`/`%posttrans` scriptlets or systemd units | owe carries a patch, a pacman hook and a restart helper |
| `depends=` | `Requires:` only for what rpm's automatic dependency generator cannot see (dlopened libraries, runtime tools such as `socat`, `mpv`); shared libraries are found from the binary | Arch names differ from Fedora's; the package map (kiln#3) is the lookup |
| `makedepends=`, `checkdepends=` | `BuildRequires:`; a Rust crate needs only `cargo-rpm-macros` and `%cargo_generate_buildrequires` reads the rest from the lockfile; Go uses `go-rpm-macros` | |
| `prepare()`: `cargo fetch --locked` | `%prep`: `%autosetup -a1` and `%cargo_prep -v vendor`; `packages/rpmbuild` makes the vendor tarball from the lockfile before `rpmbuild` runs | the PKGBUILD downloads at build time; the spec builds offline |
| `build()`: `cargo build --frozen --release` / `go build` / `meson setup; ninja` / `cmake` | `%cargo_build` / `%gobuild` / `%meson; %meson_build` / `%cmake; %cmake_build` | Fedora's macros set the distro flags and `-j` |
| `check()` | `%check`, keeping the PKGBUILD's architecture exceptions (owe skips a test under QEMU on aarch64) | |
| `package()`: `install -Dm755 target/release/x "$pkgdir/usr/bin/x"` | `%cargo_install`, or `install -Dpm0755 ... %{buildroot}%{_bindir}/x`; `%files` lists what landed | ttfx's completion generation is copied line for line |
| `options=('!debug' '!lto')` | debuginfo is on in RPM and costs nothing to keep; `!lto` becomes `%global _lto_cflags %{nil}` | gliff disables LTO |
| `arch=('x86_64' 'aarch64')` | nothing: the spec builds for the image's platform; `ExclusiveArch` only for a package the PKGBUILD restricts | |

The aarch64 overlay, [omarchy-mac/omarchy-pkgs-aarch64](https://github.com/omarchy-mac/omarchy-pkgs-aarch64), patches four recipes before build (omarchy, omarchy-settings, hermes-desktop, hyprland-preview-share-picker) and carries its own PKGBUILDs for software upstream does not build on arm64. For the tools kiln builds only hyprland-preview-share-picker is touched, so its patch goes into `packages/hyprland-preview-share-picker/` as a `Patch` when that spec is written.

`packages/ttfx/ttfx.spec` is `pkgbuilds/ttfx/PKGBUILD` under this table: the same tarball and hash, `cargo fetch --locked` replaced by the vendor tarball and `%cargo_prep -v vendor`, `cargo build --frozen --release` by `%cargo_build`, and the four `install` lines by `%cargo_install` plus the two completion files.

## Not reused: the build host's package channel

The build host's configuration management keeps a package channel: a directory of RPMs with `createrepo_c` metadata, served to the host's own dnf as a `file://` repository. It solves a different problem: putting one host's own service in service from GitHub main, on that host. kiln's packages are consumed inside an image build, for another architecture, and must be rebuildable from the kiln repository alone. What kiln does reuse is the shape: RPMs plus `createrepo_c` metadata in a directory, installed by dnf from a path, with `gpgcheck=0` because the trust is in the build that made them. If a second consumer appears, the stage's output directory is already a channel and could be published to one.

## Build record

All on the build host (16 cores, amd64, podman 5.8.9), arm64 under `qemu-user-static` 10.2.2, with `docker.io/library/fedora:44` as the builder; `registry.fedoraproject.org` is rejected by the build host's `/etc/containers/policy.json`, and the docker.io image is Fedora's official one. The first arm64 RPM build and the first spike image build ran at the same time, so each had half the machine.

```bash
rsync -a --exclude .git --exclude out ./ "${BUILD_HOST}:build/kiln/"
ssh "${BUILD_HOST}" 'cd ~/build/kiln && time packages/build ttfx linux/arm64'
ssh "${BUILD_HOST}" 'cd ~/build/kiln && time docs/spikes/package-build-approach/build linux/arm64'
```

The RPM on its own, `packages/build ttfx linux/arm64`:

```text
ttfx-0.5.0.tar.gz: OK
    Finished `rpm` profile [optimized + debuginfo] target(s) in 16m 24s
Wrote: /root/rpmbuild/SRPMS/ttfx-0.5.0-1.kiln.fc44.src.rpm
Wrote: /root/rpmbuild/RPMS/aarch64/ttfx-0.5.0-1.kiln.fc44.aarch64.rpm
Wrote: /root/rpmbuild/RPMS/aarch64/ttfx-debugsource-0.5.0-1.kiln.fc44.aarch64.rpm
Wrote: /root/rpmbuild/RPMS/aarch64/ttfx-debuginfo-0.5.0-1.kiln.fc44.aarch64.rpm
packages/build ttfx linux/arm64  0.55s user 0.33s system 0% cpu 20:56.10 total
```

The package holds `/usr/bin/ttfx`, the bash and zsh completions, `README.md`, `LICENSE` and `NOTICE`; its requirements are glibc, libm and libgcc_s, found by rpm from the binary. The SRPM holds `ttfx-0.5.0.tar.gz`, `ttfx-0.5.0-vendor.tar.xz` and `ttfx.spec`, which is everything needed to rebuild it with the network off.

The image, `docs/spikes/package-build-approach/build linux/arm64`, which builds the same RPM again in the `rpms` stage:

```text
[5/6] STEP 9/9: RUN /packages/rpmbuild ttfx /out
    Finished `rpm` profile [optimized + debuginfo] target(s) in 16m 11s
[6/6] STEP 13/22: RUN --mount=type=bind,from=rpms,src=/out/RPMS,dst=/tmp/kiln-rpms dnf5 --assumeyes --repofrompath kiln,/tmp/kiln-rpms --setopt=kiln.gpgcheck=0 --repo kiln install ttfx
 ttfx   aarch64 0:0.5.0-1.kiln.fc44 kiln         2.6 MiB
[6/6] COMMIT localhost/kiln-spike-packages:latest
docs/spikes/package-build-approach/build linux/arm64  1576.40s user 44.37s system 126% cpu 21:17.98 total
```

In the image:

```text
$ podman run --rm --platform linux/arm64 localhost/kiln-spike-packages:latest bash -c '...'
ttfx-0.5.0-1.kiln.fc44.aarch64
Source RPM  : ttfx-0.5.0-1.kiln.fc44.src.rpm
aarch64
ttfx 0.5.0
/usr/share/bash-completion/completions/ttfx
/usr/share/zsh/site-functions/_ttfx
ls: cannot access '/tmp/kiln-rpms': No such file or directory
```

and no `cargo` or `rust` package is installed: the toolchain stayed in the stage.

The first attempt failed at packaging, not building: `%cargo_install` also installs a crate's library target as a registry source under `/usr/share/cargo/registry/`, which a binary-only package does not want. `%global cargo_install_lib 0` turns that off; a Rust spec for any of Omarchy's tools with a `lib.rs` needs the same line.

Native amd64 for comparison, `packages/build ttfx linux/amd64`, with the build host otherwise idle:

```text
ttfx-0.5.0.tar.gz: OK
    Finished `rpm` profile [optimized + debuginfo] target(s) in 1m 07s
packages/build ttfx linux/amd64  0.07s user 0.14s system 0% cpu 1:43.49 total
```

Rebuilding the spike image with nothing changed took 7.8 s: every step, the `rpms` stage included, came from podman's layer cache.

| Build | Compile | Total |
|---|---|---|
| ttfx RPM, arm64 under qemu (sharing the build host with the image build) | 16m 24s | 20m 56s |
| spike image, arm64 under qemu, RPM built in its stage | 16m 11s | 21m 18s |
| ttfx RPM, amd64 native | 1m 07s | 1m 43s |
| spike image again, unchanged | cached | 7.8 s |

Emulation costs about fifteen times native for a Rust compile. The stage is cached on its `COPY packages` layer, so a change to any file under `packages/` rebuilds every package in that stage. The real recipe should give each package its own stage, copying only `packages/rpmbuild` and `packages/<name>/`, so a version bump rebuilds one package; the image's install step then bind-mounts each stage's `RPMS`.
