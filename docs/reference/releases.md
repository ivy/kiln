# Releases

The repositories and tags kiln publishes, how a release becomes `stable`, and what the registry keeps. Publishing one is in [publish-a-release.md](../how-to/publish-a-release.md); the keys that sign them are in [crypto-inventory.md](crypto-inventory.md).

## Repositories

All three live on the private registry ([architecture.md](../architecture.md)), whose name the repository doesn't carry.

- **`kiln`** holds releases. Devices follow its `stable`, and check it for a newer release every six hours ([updates.md](updates.md)).
- **`kiln-dev`** holds spikes and trials, released from branches with the same keys. Its images are never promoted, and `bin/kiln-promote` refuses any repository whose name ends in `-dev`.
- **`kiln-base/<upstream repository>`**, such as `kiln-base/quay.io/fedora/fedora-bootc`, holds kiln's copies of its pinned base images, one tag per pin: `sha256-<digest>`, with the upstream digest preserved. `bin/kiln-bases copy` checks each copy against its pin and signs it with the image key. The build host's container policy accepts this namespace only with that signature, and builds pull a pin from here when the image store lacks it.

## Tags

| Tag | Names | Moves |
|-----|-------|-------|
| `FEDORA.YYYYMMDD.N` | a release's index, such as `45.20261207.5`: the Fedora major of its base, the date and a counter. The boot menu shows it as the entry's name | never |
| `git-SHA` | the same index, by the commit it was built from | never |
| `candidate` | the newest release | at each release |
| `stable` | the release devices follow | at each promotion |
| `stable-FEDORA.YYYYMMDD.N` | a release that was promoted, recorded when it was | never |
| `sha256-<digest>.sig` | the signature of the manifest with that digest, a sigstore attachment | never |

A release's SBOM and provenance are cosign attestations stored as OCI referrers of its image, not as tags. Signatures name the repository, not a tag, so moving `candidate` or `stable` needs no new signature.

## Promotion

`bin/kiln-promote REPO DIGEST --device HOST` moves `stable` to a release once a device has run it. kiln runs on one laptop, so that laptop is where a release is tested; VM tests grow alongside rather than gating it. It refuses, and moves nothing, when:

- `REPO` is a development repository, or a `dev-` tag names `DIGEST`
- no dated release tag names `DIGEST`
- `DIGEST`'s signature doesn't verify against `keys/release/image.pub`
- the release is older than the one `stable` names, comparing dated tags in version order: never a downgrade
- `HOST` didn't boot one of `DIGEST`'s images, booted without a composefs digest on its kernel command line, or isn't fully running: a failed unit, or no graphical session

Promoting the release `stable` names already changes nothing.

`--rehearse` runs the same checks against the local test registry's rehearsals (`bin/kiln-release --rehearse`), verifying signatures with the test image key, so a VM test can exercise them.

## Retention

- **`kiln` keeps everything**: every release, with its tags, signatures and attestations, and every `stable-` record. A release that shouldn't be installed is withdrawn by never promoting it.
- **`kiln-base` keeps every copy**, because rebuilding a kept release needs the bases its provenance names, and upstream no longer serves them.
- **`kiln-dev` keeps its 10 newest releases and the one `candidate` names.** An older release goes whole: its index and images, their tags, signatures and attestations.
- **The local test registry keeps its 5 newest rehearsals** and what `stable`, `candidate` and `quick` name. `bin/kiln-prune-rehearsals` deletes the rest after every rehearsal and every `--build` of the VM checks; `--dry-run` lists what would go.
- **Devices** keep their booted and rollback deployments, which bootc manages.

`bin/kiln-prune REPO [KEEP]` lists what this policy would delete from a repository, manifest by manifest with the tags that name each. It deletes nothing; deletion is by hand, against its list.
