# Spike: how kiln builds the packages Fedora lacks

Omarchy installs a handful of its own tools (ttfx, gliff, owe, aether, omacalc, ...) and a few AUR packages that Fedora does not carry. kiln has to produce them somehow, and the choice decides reproducibility, provenance, the cost of a second architecture, how an update lands, and whether an account outside this repository is involved. This spike compares three ways and proves one with ttfx, the smallest of them.

## Options

| | (a) spec in this repo, built in a BlueBuild stage | (b) Fedora COPR | (c) binaries straight into the image |
|---|---|---|---|
| What is committed | a spec, a `sources` checksum file, patches | a spec, plus the COPR project's settings outside git | a build snippet per package in the recipe |
| Reproducibility | the upstream tag is pinned by checksum; Rust and Go dependencies are vendored from the lockfile, so rpmbuild runs offline and a rebuild of the same commit yields the same inputs | the same spec gives the same inputs, but the build runs on Copr's builders, against whatever the Fedora mirrors hold that day; Copr keeps the SRPM | whatever the toolchain fetches at build time; nothing pins the dependency tree unless each snippet does it by hand |
| Signing and provenance | the SRPM (spec, tarball, vendor tarball) is a build output and can be published next to the RPM; the image's own signature (cosign, when kiln publishes) covers the installed files; RPM-level signing is possible with a key in the repo's CI later | Copr signs every RPM with a per-project GPG key and keeps build logs and SRPMs public | the image signature only; no package record (`rpm -q` knows nothing about the file), no SRPM |
| Multi-arch | the stage builds for the image's `--platform`, so arm64 and amd64 come from one recipe; on core arm64 runs under qemu (numbers below) | Copr has native aarch64 and x86_64 builders, so the second architecture is free and fast | same as (a): built in the image's platform under qemu, but once per package snippet rather than in a cacheable stage |
| How an update lands | bump `Version` and `sources`, commit, rebuild the image; the RPM is rebuilt in the stage (podman caches the layer until the spec changes) | bump the spec, push to Copr, wait for the build, rebuild the image; two systems have to agree on the version | edit the snippet, rebuild the image |
| Account or secret | none: everything runs on core with podman | a Fedora account (FAS) and a Copr API token in whatever runs the builds; Copr's terms require the sources to be free software, which Omarchy's are | none |
| Effort per package | one spec (Rust: 40 lines with Fedora's cargo macros; Go: `go_rpm_macros`, the same shape); the harness is shared | the same spec, plus the Copr project and chroots | a snippet that installs the toolchain and runs `cargo install` or `go build`; cheaper for the first package, no cheaper for the tenth, and nothing checks what it produced |
| Image size and cleanliness | the toolchain never enters the image; the RPM is installed from a bind mount that leaves no layer | the same | the toolchain must be installed in the image and removed again, or run in a stage and copied, which is (a) without the RPM |

## Recommendation: (a), specs in this repo built in a stage

The deciding property is that a kiln commit describes the whole image, inputs included. With (a) a checkout and podman are all that is needed to rebuild an image whose packages match, and the same spec works for both architectures with no second system to keep in step. (b) is the right answer for software meant for other Fedora users and would be worth it if build time under emulation became the bottleneck; it is the better place for quickshell, which is large and which Fedora already packages (kiln's build of it is a version bump of Fedora's own spec, exactly what Copr is for). (c) gives up the package record and the dependency pin for a saving that is one spec per package, and makes the image's contents something `rpm -qa` cannot describe.

What would change the recommendation:

- Build time. ttfx took the time recorded below under qemu. gliff is a 12-crate workspace with Vulkan and VA-API bindings, and quickshell is a Qt build; if the stage for a package like those runs for hours under emulation, build that package on Copr (or on native aarch64 when kiln has it) and keep the small ones in the stage.
- A second consumer. If anything other than kiln wants these RPMs, publishing them (a Copr, or a channel like homestead's) beats rebuilding them inside every image.
- Signing requirements. If kiln's images are to be installed from a registry with `gpgcheck=1` on the packages themselves, Copr's signing is free and (a) would need its own key management.

## What the proof does

- `packages/ttfx/ttfx.spec` packages ttfx 0.5.0, the release Omarchy v4.0.4 ships, with Fedora's cargo macros; `packages/ttfx/sources` pins the upstream tarball by sha256.
- `packages/rpmbuild` runs inside any Fedora 44 container: installs the build tools and the spec's BuildRequires, fetches the tarball from the spec's URL, checks it against `sources`, runs `cargo vendor --locked` and tars the result as the spec's `Source1`, runs `rpmbuild -ba`, copies the RPMs to `<out>/RPMS` with `createrepo_c` metadata and the SRPM to `<out>/SRPMS`.
- `packages/build <name> [platform]` runs that script in a throwaway `docker.io/library/fedora:44` for the platform, writing `out/packages/<arch>/`. It is how a spec is developed and checked without building an image.
- `docs/spikes/package-build-approach/recipe.yml` is a minimal BlueBuild recipe: a stage `rpms` from `fedora:44` that copies `packages/` in and runs the same script, and one `containerfile` snippet in the image that bind-mounts the stage's `RPMS` directory as a dnf repository for one `dnf5 install`. Nothing of the stage persists in the image.
- `docs/spikes/package-build-approach/build` is `bin/kiln-build` pointed at that recipe. The real recipe and script are untouched.

## Not reused: homestead's package channel

homestead's channel (`/var/lib/homestead/channel`, `bin/skift-deploy`, `ansible/roles/skift`) is a directory of RPMs with `createrepo_c` metadata, served to core's own dnf as a `file://` repository. It solves a different problem: putting one host's own service in service from GitHub main, on that host. kiln's packages are consumed inside an image build, for another architecture, and must be rebuildable from the kiln repository alone. What kiln does reuse is the shape: RPMs plus `createrepo_c` metadata in a directory, installed by dnf from a path, with `gpgcheck=0` because the trust is in the build that made them. If a second consumer appears, the stage's output directory is already a channel and could be published to one.

## Build record
