# Spike: rechunking for small updates

How much does a kiln update download, and does rechunking make it smaller without breaking the seal? Measured on 2026-12-05 on the build host and in kiln's Secure Boot VM, with real `bootc switch` upgrades from the local test registry. The harness is [rechunking/run.sh](rechunking/run.sh); it seals a chunked image with the repository's [Containerfile.seal](../../Containerfile.seal).

## Answer

**Rechunk with chunkah, then seal.** A kiln image built as it was is one 4.8 GB root filesystem layer plus a 121 MB layer for the UKI, so every update downloads about 4.95 GB, whatever changed. Split into 64 layers by chunkah, an update downloads only the layers it changed: 174 MB for a changed configuration file, 664–700 MB for a new package or a new kernel. That is 7 to 28 times less.

The composefs digest has to be computed after rechunking, from the chunked image. So the pipeline builds the root filesystem, rechunks it, and then makes and signs the UKI. `bin/kiln-build` does this now; [sealed-build.md](../reference/sealed-build.md#rechunking) describes it.

## Candidates

Fedora 45 has two rechunkers. `bootc-base-imagectl rechunk`, in the fedora-bootc base image, wraps both.

- **rpm-ostree** (`rpm-ostree compose build-chunked-oci`, rpm-ostree 2026.3): its output is an OSTree commit in OCI form. kiln uses the composefs backend and no OSTree, so this would bring back the OSTree data #60 says the final image mustn't carry. Not measured.
- **chunkah** 0.7.1 (`chunkah build`): reads a root filesystem, groups files by the RPM that owns them (and large unowned files by themselves), packs the groups into at most 64 layers by default, and writes an OCI image. `--prune /sysroot/` leaves out the base image's OSTree repository. It's in the fedora-bootc base image, so kiln runs the image's own copy, as it already does with bootc.

## Results

The four variants are cumulative, each one change on top of the last:
- **v0** is kiln as committed
- **v1** adds one package, `hexyl`
- **v2** changes one configuration file, a comment in `/etc/ssh/sshd_config.d/10-kiln.conf`
- **v3** replaces the kernel, 7.3.6-300 with 7.3.4-300 from Fedora 45, through `dnf downgrade`

Each variant was built flat, as `bin/kiln-build` did, and chunked, then pushed. The VM installed v0 of each and then upgraded through v1, v2 and v3, rebooting into each one. "Downloaded" is the sum of the blob GETs the registry logged during each `bootc switch`.

| | Flat | Chunked |
|---|---|---|
| Image, compressed | 4,946,671,743 B in 2 layers | 4,753,245,956 B in 65 layers |
| OSTree data (`/sysroot/ostree`) | 2.0 GB uncompressed | none |
| (a) package added, downloaded | 4,946,330,801 B (4 blobs), 63 s | 700,320,356 B (10 blobs), 21 s |
| (b) config file changed, downloaded | 4,946,331,269 B (4 blobs), 51 s | 173,719,904 B (5 blobs), 13 s |
| (c) kernel replaced, downloaded | 5,093,298,448 B (4 blobs), 51 s | 663,695,097 B (9 blobs), 18 s |

Every upgrade booted. Each chunked variant came up with the composefs digest its own UKI carries, Secure Boot on and the system `running`.

Where the chunked bytes go:
- **121 MB of every update is the UKI.** It holds the composefs digest of the whole root, so any change to the root makes a new one.
- **The configuration change** also replaced the layer of files no package owns (34 MB: Omarchy's themes and kiln's own files, the changed file among them) and the layer holding `/etc/udev/hwdb.bin` (18 MB), which the build regenerates.
- **The new package** also replaced the RPM database (a 121 MB SQLite file, 42 MB compressed) and four layers whose packages chunkah packed differently once the package count changed (63–232 MB each).
- **The new kernel** replaced the layers holding the kernel's modules and firmware, the RPM database and the unowned files.

## Build time and cache

Times on the build host, one build at a time, capped at 8 CPUs and 12 GiB:

| Step | Seconds |
|---|---|
| Flat build after the package change, through the seal | 394 |
| Flat build after the configuration change | 211–216 |
| Flat build after the kernel change | 185 |
| chunkah, including loading its output | 35–63 |
| Sealing the chunked image (UKI and `sealed`) | 23–49 |

Rechunking and sealing again add about one and a half minutes to a build. The flat path's own seal is skipped once the pipeline seals the chunked image. With the pipeline in `bin/kiln-build`, a build that reran the package step took 416 s in all, and its 65-layer image carried the composefs digest `bin/kiln-build` recomputed.

**Timestamps decide whether layers repeat.** chunkah gives a file it can't date from a package `SOURCE_DATE_EPOCH` as its mtime, but only when the file is newer than that. Set to the commit's time, the cached build steps were older than the commit, so nothing was clamped: a no-op rebuild changed 18 of 65 layers (1.36 GB) through directory mtimes alone. Set to the base image's creation time, which every file kiln's build writes is newer than, unchanged files make byte-identical layers. A configuration change then touched three layers, as the table shows.

**Layers between equivalent builds.** v0 was built again five hours later with its root filesystem uncached. 9 of its 65 layers differed, 664 MB with the UKI. Two causes, and neither is chunking:
- **The repositories had moved on.** Hyprland's COPR had published new builds in between (libhyprgraphics 0.7 to 0.8), so the same package list installed different packages.
- **Caches are regenerated.** Package scriptlets rewrote the fontconfig caches, `ld.so.cache` and the SGML catalogs: 102 files' content in all ([sealed-build.md](../reference/sealed-build.md#reproducibility)). Along with them the RPM database and the layer of unowned files changed.

Every other layer, 56 of 65, was byte for byte the same.

## Caveats

- **podman's build cache can reuse a stale layer** (kiln#105, [containers/buildah#6609](https://github.com/containers/buildah/issues/6609)). The build host's podman 5.8.9 (buildah 1.43.5) leaves the content of a `--mount=type=bind,from=` mount out of a step's cache key. Here, after `hexyl` was removed from the package list again, a rebuild still installed it. A cached seal step also sealed the rebuilt v0 with v0's UKI, so its command line carried another image's digest. That happened even with the image's ID as the build argument: buildah never expands an argument in `from=`. So `bin/kiln-build` seals with `--no-cache`. The package and RPM stages remain exposed until the host's buildah is 1.44 or later.
- **The layer limit is chunkah's default of 64.** More layers would split the large mixed layers further, at the cost of more requests per pull. Not measured.
- **The UKI layer is the floor.** A smaller initramfs shrinks it, which is [sealed-build.md](../reference/sealed-build.md#initramfs)'s concern.
