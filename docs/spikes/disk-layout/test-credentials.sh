#!/usr/bin/env bash
# Write the systemd credentials that give an installed kiln image a test
# account in the Secure Boot VM, as files for bin/kiln-vm-x86 start
# --credential NAME=FILE (or install.sh's START-OPTIONs). A real install's
# account comes from the installer; these stand in for it:
#
#   sysusers.extra, passwd.hashed-password.ivy  the account, wheel, its password
#   systemd.unit-dropin.systemd-sysusers.service  lets sysusers read that
#                                password: its unit imports only root's
#   tmpfiles.extra               a home copied from /etc/skel, as useradd -m
#                                makes it, and SDDM's last user, which
#                                Omarchy's greeter needs: it has no user field
#   systemd.unit-dropin.multi-user.target  a getty on the serial console, for
#                                bin/kiln-console
#   cryptsetup.passphrase        unlocks the root without typing
#
#   docs/spikes/disk-layout/test-credentials.sh DIR
#   docs/spikes/disk-layout/install.sh IMAGE $(for f in DIR/*; do
#     printf -- '--credential %s=%s ' "${f##*/}" "$f"; done)
#
# The password is ~/.cache/kiln/console-password, whose hash is
# ~/.cache/kiln/console-hash; the passphrase is the disk-layout spike's.
set -euo pipefail

readonly CACHE="${HOME}/.cache/kiln"
readonly DIR="${1:?usage: test-credentials.sh DIR}"

[[ -s "${CACHE}/console-hash" && -s "${CACHE}/spike/luks-test-passphrase" ]] || {
  echo "test-credentials.sh: needs ${CACHE}/console-hash and ${CACHE}/spike/luks-test-passphrase" >&2
  exit 1
}
mkdir -p "${DIR}"
chmod 700 "${DIR}"
cd "${DIR}"
umask 077

printf 'u ivy 1000 "kiln test" /var/home/ivy /bin/bash\nm ivy wheel\n' >sysusers.extra
tr -d '\n' <"${CACHE}/console-hash" >passwd.hashed-password.ivy
printf '[Service]\nImportCredential=passwd.hashed-password.ivy\n' >systemd.unit-dropin.systemd-sysusers.service
printf '%s\n' \
  'C /var/home/ivy - - - - /etc/skel' \
  'Z /var/home/ivy - ivy ivy -' \
  'z /var/home/ivy 0700 ivy ivy -' \
  'f /var/lib/sddm/state.conf 0600 sddm sddm - [Last]\nUser=ivy\n' >tmpfiles.extra
printf '[Unit]\nWants=serial-getty@ttyS0.service\n' >systemd.unit-dropin.multi-user.target
tr -d '\n' <"${CACHE}/spike/luks-test-passphrase" >cryptsetup.passphrase
ls
