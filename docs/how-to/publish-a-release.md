# Publish a release

Build kiln's sealed image with the release keys and push it, signed so devices accept it, to the repository devices pull from, as `candidate`. Moving `candidate` to `stable` is a separate step, after the release is tested.

kiln's own devices pull from a private registry on the build host's tailnet, and images carry software kiln can't redistribute, such as 1Password, so `kiln-release` refuses public registries such as `ghcr.io`. The repository is an argument, `REPO` below, and nothing in this repository names the private one: keep its name in a file outside the checkout.

Commands run from a clean checkout on the build host, one build at a time.

## Before the first release

**Give root a login for REPO's registry.** The release runs as root, because the release keys are root's alone, so it pushes with root's login: podman login's default file (`/run/containers/0/auth.json`, which doesn't survive a reboot), or a file named by `REGISTRY_AUTH_FILE`.

**Devices trust REPO.** A device verifies the signatures through a `policy.json` scope and a `registries.d` entry for REPO. The image carries both for `ghcr.io/ivy/kiln`, its public name. For the private repository, run on the device, as root, before switching it over:

```bash
/usr/libexec/kiln/trust-registry --reject-others REPO
bootc switch REPO:candidate
```

`--reject-others` refuses every other repository on REPO's registry, so one that nothing trusted fails closed rather than falling to Fedora's default policy, which accepts anything. Leave it out for a public registry, such as `ghcr.io`, that the device pulls other images from. Trust each repository on the registry that the device pulls, a dev image's included, before switching to it.

## Release

1. **Rehearse** against the local test registry, signed with the test keys, to catch a broken step before anything leaves the host:

   ```bash
   podman start kiln-registry
   bin/kiln-release --rehearse
   ```

   Given a local image already built with `bin/kiln-build --sign test`, `bin/kiln-release --rehearse IMAGE` skips the build.

2. **Release:**

   ```bash
   sudo REGISTRY_AUTH_FILE=/path/to/auth.json bin/kiln-release REPO
   ```

   It copies the pinned base images into `REPO`'s registry under `kiln-base/` (`bin/kiln-bases copy`): each is pulled from upstream by its pinned digest, checked against the pin and signed with the image key, so the build host's policy can require that signature when a later build pulls it. A pin already copied is only checked. A pin upstream has dropped and that was never copied can't be copied: pin the current digest. It then builds with `bin/kiln-build --sign release`, which pulls any pin missing from the image store from that copy, then:
   - pushes the image by digest, and an OCI index holding it under `FEDORA.YYYYMMDD.N`
   - signs the index and the image with the image key, as sigstore attachments
   - attaches a CycloneDX SBOM (syft, packages without their file lists) and SLSA provenance (the commit and the pinned base images) to the image as cosign attestations
   - verifies the signatures and attestations against `image.pub`
   - tags the index `git-SHA`, then `candidate`

   It refuses a commit that is released already, and a checkout with uncommitted changes.

3. **Check it from outside**, without credentials:

   ```bash
   skopeo inspect --raw --no-creds docker://REPO:candidate
   ```

4. **Run it on a device.** On the laptop, `sudo bootc switch REPO:candidate` (or `bootc upgrade`, if it follows `candidate` already), reboot, and use it.

5. **Promote it** once it has run well there:

   ```bash
   sudo REGISTRY_AUTH_FILE=/path/to/auth.json bin/kiln-promote REPO sha256:INDEX --device HOST
   ```

   `INDEX` is the digest the release printed. It verifies the signature, refuses a release older than `stable` and any development repository's image, and asks `HOST` over ssh, as the user who ran sudo, whether it booted that image sealed with its system and desktop session running. Only then does it tag the index `stable-FEDORA.YYYYMMDD.N`, which never moves, and move `stable`. `KILN_SSH` names a command to use instead of `ssh`.

   The device that ran the release keeps following `candidate`. `bootc switch REPO:stable` there fails with "Target image has the same fs-verity digest as the existing Booted deployment": bootc's composefs backend refuses to switch to the image a device already runs, under any name. `stable` is for the devices that don't test releases.

## Notes

- Nothing is recorded in a transparency log: the signing configuration names no Fulcio or Rekor service. A device trusts the keys in its own `policy.json` and nothing else ([crypto-inventory.md](../reference/crypto-inventory.md)).
- Only amd64 is released: arm64 isn't sealed yet.
- The build host's container policy accepts `REGISTRY/kiln-base` only signed with kiln's image key. That scope, and the copy of `image.pub` it names, are part of the build host's own configuration, so rotating the image key means updating it there too.
- Every image ever signed stays acceptable to a device under the policy. A release that shouldn't be installed is withdrawn by never promoting it, and by retiring the image key if it must be refused outright.
