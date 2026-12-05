# Publish a release

Build kiln's sealed image with the release keys and publish it to `ghcr.io/ivy/kiln` as `candidate`, signed so devices accept it. Moving `candidate` to `stable` is a separate step, after the release is tested.

Commands run from a clean checkout on the build host, one build at a time.

## Before the first release

1. **Log root in to GHCR** with a token that has `write:packages`. The release runs as root, because the release keys are root's alone, so it pushes with root's login:

   ```bash
   sudo podman login ghcr.io --username ivy
   ```

   The token stays in root's registry login (`/run/containers/0/auth.json`, which doesn't survive a reboot): log in again before a release after one.

2. **Make the package public** once the first release is pushed: in the package's settings on GitHub, set its visibility to public. Devices and the installer pull anonymously. The image's `org.opencontainers.image.source` label links the package to the repository.

## Release

1. **Rehearse** against the local test registry, signed with the test keys, to catch a broken step before anything leaves the host:

   ```bash
   podman start kiln-registry
   bin/kiln-release --rehearse
   ```

   Given a local image already built with `bin/kiln-build --sign test`, `bin/kiln-release --rehearse IMAGE` skips the build.

2. **Release:**

   ```bash
   sudo bin/kiln-release
   ```

   It builds with `bin/kiln-build --sign release`, then:
   - pushes the image by digest, and an OCI index holding it under `FEDORA.YYYYMMDD.N`
   - signs the index and the image with the image key, as sigstore attachments
   - attaches a CycloneDX SBOM (syft, packages without their file lists) and SLSA provenance (the commit and the pinned base images) to the image as cosign attestations
   - verifies the signatures and attestations against `image.pub`
   - tags the index `git-SHA`, then `candidate`

   It refuses a commit that is released already, and a checkout with uncommitted changes.

3. **Check it from outside**, without credentials:

   ```bash
   skopeo inspect --raw --no-creds docker://ghcr.io/ivy/kiln:candidate
   ```

## Notes

- Nothing is recorded in a transparency log: the signing configuration names no Fulcio or Rekor service. A device trusts the keys in its own `policy.json` and nothing else ([crypto-inventory.md](../reference/crypto-inventory.md)).
- Only amd64 is released: arm64 isn't sealed yet.
- Every image ever signed stays acceptable to a device under the policy. A release that shouldn't be installed is withdrawn by never promoting it, and by retiring the image key if it must be refused outright.
