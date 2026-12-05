# Rotate kiln's signing keys

Replace the db key that signs systemd-boot and the UKIs, or the key that signs images, without a reinstall and without a window where a device refuses an update. Both rotations are add-then-remove: devices learn to trust the new key, then releases switch to it, then the old key is dropped. Which key signs what is in [crypto-inventory.md](../reference/crypto-inventory.md). The db rotation below runs end to end against a test hierarchy in [key-enrollment/run.sh](../spikes/key-enrollment/run.sh) `--rotate`.

Release keys are in `/var/lib/kiln/keys` on the build host and readable only by root, so the build-host steps run with `sudo`. Commands run from the checkout.

## Rotate the db key

The firmware accepts a db update from the running OS when kiln's KEK signs it. The old key keeps signing releases until every device trusts the new one.

1. **Make the new key** next to the old one:

   ```bash
   sudo bin/kiln-tools openssl req -quiet -new -x509 -sha256 -days 3650 \
     -newkey rsa:4096 -nodes -subj "/CN=kiln release db $(date +%Y)/" \
     -keyout /var/lib/kiln/keys/db-next.key -out /var/lib/kiln/keys/db-next.pem
   ```

   `KILN_TOOLS_VOLUMES=/var/lib/kiln/keys` has to be set for `bin/kiln-tools` to see the directory; with `sudo`, pass it as `sudo KILN_TOOLS_VOLUMES=/var/lib/kiln/keys bin/kiln-tools …`.

2. **Make an append update**, signed by the KEK, that adds the new certificate to db and leaves the rest of db alone:

   ```bash
   sudo KILN_TOOLS_VOLUMES=/var/lib/kiln/keys bin/kiln-tools sh -c '
     cd /var/lib/kiln/keys
     openssl x509 -in db-next.pem -outform DER -out db-next.der
     sbsiglist --owner "$(cat owner.guid)" --type x509 --output db-next.esl db-next.der
     sbvarsign --include-attrs \
       --attr NON_VOLATILE,BOOTSERVICE_ACCESS,RUNTIME_ACCESS,APPEND_WRITE \
       --key kek.key --cert kek.pem --output auth/db-append-next.auth db db-next.esl'
   ```

   The file holds only public data and a signature, so it can be copied anywhere.

3. **Apply it on every device**, as root. efivarfs expects a 4-byte attribute header before the update, which `--include-attrs` wrote (`0x67`: non-volatile, boot-service and runtime access, time-based authenticated, append), and takes the whole variable in a single `write()`, which `cat` from a regular file of this size does:

   ```bash
   var=/sys/firmware/efi/efivars/db-d719b2cb-3d3a-4596-a3bc-dad00e67656f
   chattr -i "$var"
   cat db-append-next.auth > "$var"
   ```

   Check that `mokutil --db` lists the new certificate next to the old one.

4. **Switch signing to the new key.** Once every device has it, move the old key aside and the new one into place, then remake the full-replacement updates:

   ```bash
   sudo mv /var/lib/kiln/keys/db.key /var/lib/kiln/keys/db-retired.key
   sudo mv /var/lib/kiln/keys/db.pem /var/lib/kiln/keys/db-retired.pem
   sudo mv /var/lib/kiln/keys/db-next.key /var/lib/kiln/keys/db.key
   sudo mv /var/lib/kiln/keys/db-next.pem /var/lib/kiln/keys/db.pem
   sudo bin/kiln-keys release
   ```

   `bin/kiln-keys release` keeps the existing keys, writes `auth/db.auth` for the new db (kiln's new certificate and Microsoft's), and copies the public halves to `keys/release/`. Commit those, and update the vault backup.

5. **Remove the old certificate.** After every device has booted a release signed with the new key, apply the full-replacement `auth/db.auth` on each device the same way as step 3. `auth/db.auth` has no attribute header, so build the variable in a file first and then write it in one go; piping the header and the file straight into `$var` writes them separately, and the firmware rejects both halves:

   ```bash
   { printf '\x27\x00\x00\x00'; cat db.auth; } > /tmp/db.var
   cat /tmp/db.var > "$var"
   ```

   `0x27` is the attributes `sbvarsign` signed with: non-volatile, boot-service and runtime access, time-based authenticated. A header that doesn't match them fails the signature check.

If the old key was compromised, don't wait out step 5: also add its certificate to dbx with a KEK-signed update, so the firmware refuses anything it signed.

## Rotate the image-signing key

Devices verify images against every key in `keyPaths` in `/etc/containers/policy.json`, which the image itself ships. A device on release N trusts only the keys in release N.

1. **Make the new key pair**:

   ```bash
   sudo sh -c 'cd /var/lib/kiln/keys && umask 077 && openssl rand -base64 32 > image-next.passphrase'
   sudo KILN_TOOLS_VOLUMES=/var/lib/kiln/keys bin/kiln-tools skopeo generate-sigstore-key \
     --output-prefix /var/lib/kiln/keys/image-next --passphrase-file /var/lib/kiln/keys/image-next.passphrase
   ```

2. **Release N trusts both keys and is signed with the old one.** Add the new public key to the image and to `keyPaths`, after the old one.

3. **Release N+1 is signed with the new key.** Publish it only once devices have release N, which is when they can verify it. Rename the files as in the db rotation, so the release scripts keep reading `image.private`.

4. **A later release drops the old key** from `keyPaths` and the image.

Update the vault backup and `keys/release/image.pub` after step 3.

## Rotate KEK or PK

These don't change from the OS in normal use. A new KEK needs a PK-signed KEK update; a new PK needs either a PK-signed PK update or the firmware's Setup. Remake the hierarchy with `bin/kiln-keys release` in a fresh directory, and enroll it from Setup, as on a first install.
