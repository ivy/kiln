# Crypto inventory

Every point in kiln where something is signed, verified, hashed for integrity or encrypted: the algorithm, who verifies it, how it rotates, and where it stands on post-quantum cryptography. The principles behind the choices are in [architecture.md](../architecture.md#cryptography). Rotation procedures are in [rotate-keys.md](../how-to/rotate-keys.md).

Versions are Fedora 45's as of 2026-12-05: OpenSSH 10.6p1, cryptsetup 2.8.9, podman 6.2.1 (Go 1.27), containers-common 0.70, RPM 6.1, systemd 262, bootc 1.17.1.

## Keys kiln holds

`bin/kiln-keys` makes both sets in the same shapes. Release keys are in `/var/lib/kiln/keys` on the build host (root, mode 0700), backed up encrypted in the owner's Ansible Vault. Their public halves are in [keys/release/](../../keys/release). Test keys are in `~/.cache/kiln/test-keys` and only ever enrolled in VMs.

| Key | Algorithm | Signs | Verified by |
|-----|-----------|-------|-------------|
| PK | RSA-4096, SHA-256 self-signed certificate | KEK updates, its own replacement | Firmware, on writes to PK and KEK |
| KEK | RSA-4096, SHA-256 | db and dbx updates | Firmware, on writes to db and dbx |
| db | RSA-4096, SHA-256 | systemd-boot and the UKIs (Authenticode) | Firmware, at every boot |
| image | ECDSA P-256, SHA-256 (sigstore, encrypted with a passphrase) | OCI image manifests | containers/image on the device, at pull |

The Secure Boot key type is `KILN_SB_KEY` (an `openssl req -newkey` spec, default `rsa:4096`). The image key's type is whatever `skopeo generate-sigstore-key` makes, which is P-256 only. sigstore verification also accepts other key types, but kiln would have to make and encrypt those keys itself.

## Boot chain

| Point | Algorithm | Verifier | Rotation | Post-quantum |
|-------|-----------|----------|----------|--------------|
| systemd-boot and UKI signatures | Authenticode, RSA-4096 db key, SHA-256 digest | UEFI firmware against db, with dbx | Add the new db certificate (KEK-signed update), sign with both during overlap, remove the old one | None. UEFI defines no post-quantum signature type; this waits on the UEFI specification and firmware |
| Firmware trust store (PK, KEK, db) | RSA, SHA-256 time-based authenticated variables (`auth/*.auth`) | UEFI firmware | KEK-signed db update from the running OS; KEK and PK through Setup | None |
| Microsoft's certificates kept in KEK and db | RSA-2048 (2011 and 2023 generations) | UEFI firmware | Microsoft's own KEK- and PK-signed updates | None |
| Kernel command line, initramfs, kernel | Covered by the UKI's Authenticode signature | UEFI firmware | With the db key | As above |
| Root filesystem (composefs) | SHA-512 fs-verity digests; the image's digest is on the signed command line (`composefs.digest=v1-sha512-12:…`) | Kernel overlayfs (`verity=require`) and the initramfs | Every build computes a new digest; nothing to rotate | Hash-based; SHA-512 keeps a wide margin against quantum search |

**RSA size.** OVMF accepts RSA-4096 for PK, KEK and db. The release hierarchy's own `auth/*.auth` updates enroll through efivarfs into OVMF in setup mode, ending with Secure Boot on and Fedora's Microsoft-signed shim still booting ([key-enrollment/run.sh](../spikes/key-enrollment/run.sh)), and the sealed image's systemd-boot and UKI, signed with the 4096-bit test db key, boot with Secure Boot enforced under the 4096-bit test hierarchy ([sealed-composefs.md](../spikes/sealed-composefs.md), [composefs-lifecycle.md](../spikes/composefs-lifecycle.md)). Larger sizes weren't tried: 4096 is the largest size firmware broadly accepts. **Whether the XPS 13 DX13260's firmware accepts 4096-bit KEK and db keys is unknown** ([hardware page](../hardware/dell-xps-13-dx13260.md#secure-boot)). If it refuses them, make the release hierarchy again with `KILN_SB_KEY=rsa:3072`, or `rsa:2048`, before anything is enrolled.

## Updates

| Point | Algorithm | Verifier | Rotation | Post-quantum |
|-------|-----------|----------|----------|--------------|
| kiln image signatures | sigstore, ECDSA P-256 over the manifest digest (SHA-256) | containers/image `sigstoreSigned` in `/etc/containers/policy.json`, with `keyPaths` listing every trusted key | Add the new public key to `keyPaths` in an image, sign with both, remove the old one in a later image ([rotate-keys.md](../how-to/rotate-keys.md)) | None. sigstore has no post-quantum key type yet; `keyPaths` is where one would be added |
| Image content | SHA-256 layer and manifest digests | containers/image, on pull | None | Hash-based |
| Transport to `ghcr.io` | TLS 1.3 from Go's `crypto/tls` | WebPKI certificates | GitHub's | Go has offered the hybrid `X25519MLKEM768` key exchange by default since Go 1.24. Whether `ghcr.io` accepts it hasn't been checked. Integrity doesn't depend on TLS: the signature and digests are checked regardless |
| RPMs at image build | OpenPGP signatures. Fedora 45's primary key is RSA-4096. RPM Fusion's free and nonfree keys for Fedora 33 to 46 are RSA-4096 (`E9A4 91A3 DE24 7814 E7E0 67EA E06F 8ECD D651 FF2E` and `79BD B88F 9BBF 7391 0FD4 095B 6A2A F961 9484 3C65`), imported from Fedora's signed `distribution-gpg-keys` and matching [rpmfusion.org/keys](https://rpmfusion.org/keys) on 2026-12-06. The COPR and Tailscale keys are whatever their repositories publish | dnf and RPM 6.1 on the build host, during `bin/kiln-build`. Devices never install RPMs | Fedora rotates per release; RPM Fusion names a new key by year; the COPR and Tailscale keys are theirs | RPM 6 verifies through Sequoia and accepts OpenPGP v6 keys. Whether Fedora's build verifies post-quantum algorithms hasn't been checked, and Fedora doesn't sign with them |
| Base image | Pinned by manifest digest (SHA-256) in the `Containerfile` | podman at build | Change the pin | Hash-based |
| Firmware updates | Dell capsules signed by Dell; LVFS metadata signed by LVFS | Firmware, and fwupd | Dell's and LVFS's | Theirs |

**The image trust policy.** kiln's `/etc/containers/policy.json` is Fedora's default with one scope added: `ghcr.io/ivy/kiln` requires `sigstoreSigned` with `keyPaths` listing the keys in `/usr/share/kiln/keys/`, and `/etc/containers/registries.d/kiln.yaml` reads the signatures as sigstore attachments in the registry. Every other registry keeps Fedora's defaults, which accept anything. `bootc switch` and `bootc upgrade` pull through containers/image, which applies the policy: in the VM, an unsigned image under a scope shaped like kiln's was refused ("A signature was required, but no signature exists"), an image signed by an unlisted key was refused, and images signed by either of two listed keys were accepted ([trust-policy/run.sh](../spikes/trust-policy/run.sh)).

Two properties follow from how sigstore attaches signatures, and the release process relies on both:

- **A signature belongs to a manifest digest, not a tag.** Every tag that points at a signed digest verifies, which is how `stable` verifies once it points at a signed release. Signing a digest therefore approves it under every tag, so only what is meant to be released gets signed.
- **`signedIdentity` is `matchRepository`.** A signature made for any tag of `ghcr.io/ivy/kiln` is accepted under every tag of it, because releases are signed under their immutable tags and devices pull `stable`. So every image kiln has ever signed stays acceptable: the policy doesn't stop a downgrade to an older release. Retiring an image key is what retires everything it signed.

## Data and access

| Point | Algorithm | Verifier | Rotation | Post-quantum |
|-------|-----------|----------|----------|--------------|
| Disk encryption | LUKS2, `aes-xts-plain64` with a 512-bit key (AES-256), argon2id keyslots | The initramfs (systemd-cryptsetup) | `cryptsetup luksAddKey` then `luksKillSlot` for passphrases; `cryptsetup reencrypt` for the volume key | AES-256 keeps 128-bit security against quantum search; argon2id resists brute force; nothing to change |
| SSH key exchange | OpenSSH 10.6 defaults: `mlkem768x25519-sha256` first, classical algorithms after it | Both ends | Not applicable | Hybrid post-quantum by default. kiln doesn't make it mandatory, because some mobile clients may not offer it |
| SSH host keys | Generated on the device at first boot (OpenSSH's defaults) | Clients' `known_hosts` | Regenerate, then update `known_hosts` | None: OpenSSH has no post-quantum signatures yet |
| SSH user keys | Whatever the owner pins at bootstrap | `sshd`, through `authorized_keys`, which holds a list | Add the new key, then remove the old | Depends on the key; none today |
| Tailscale (WireGuard data plane) | Curve25519, ChaCha20-Poly1305, BLAKE2s; Noise IK to the control plane | Peers and the control plane | Tailscale rotates node keys on key expiry | None: WireGuard's pre-shared key option isn't used by Tailscale |
| Release-key backup | Ansible Vault 1.1: AES-256-CTR, HMAC-SHA256, PBKDF2 from the vault password | Ansible, when decrypting | Re-encrypt under a new vault password | AES-256 is fine; the vault password's strength is the limit |
| Owner secrets (firmware password, LUKS recovery key) | Kept in the owner's password manager, never on the build host | Not applicable | Not applicable | The password manager's |

## Not used

- **TPM-bound unlock** and **measured boot policies.** The LUKS2 passphrase is typed at the console, and no secret is sealed to PCRs.
- **Shim and MOK.** The firmware trusts kiln's db directly, so shim has no place in the chain.
- **Keyless sigstore (Fulcio and Rekor).** policy.json can't express a CI identity ([architecture.md](../architecture.md)).
