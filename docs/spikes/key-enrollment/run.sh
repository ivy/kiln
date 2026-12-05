#!/usr/bin/env bash
# Enroll a kiln key hierarchy into firmware in setup mode, from a running OS,
# and check the result: Secure Boot on, kiln's and Microsoft's certificates
# in KEK and db, and Fedora's shim still booting. With --rotate, then run
# docs/how-to/rotate-keys.md's db rotation against the enrolled keys.
#
#   docs/spikes/key-enrollment/run.sh [--rotate] KEYS
#
# KEYS holds auth/{PK,KEK,db}.auth as bin/kiln-keys writes them: keys/release
# for the release set, or ~/.cache/kiln/test-keys. --rotate needs the KEK's
# private key, so only a test set (bin/kiln-keys test KEYS) will do; it adds a
# db-next key to KEYS and swaps it in as KEYS's db.
#
# The guest is the Fedora Cloud image the sealed-composefs spike downloads,
# booted on blank firmware variables (bin/kiln-vm-x86 create --setup-mode).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly CACHE="${HOME}/.cache/kiln"
readonly CLOUD="${CACHE}/images/Fedora-Cloud-Base-Generic-45-1.4.x86_64.qcow2"
readonly SEED="${CACHE}/spike/seed"
readonly GLOBAL=8be4df61-93ca-11d2-aa0d-00e098032b8c
readonly SECURITY_DB=d719b2cb-3d3a-4596-a3bc-dad00e67656f
export KILN_VM=kiln-enroll

log() { echo "run.sh: $*" >&2; }
die() { log "$*"; exit 1; }

rotate=""
if [[ "${1:-}" == --rotate ]]; then rotate=1; shift; fi
KEYS="$(realpath "${1:?usage: run.sh [--rotate] KEYS}")"
readonly KEYS
[[ -f "${KEYS}/auth/PK.auth" && -f "${KEYS}/auth/KEK.auth" && -f "${KEYS}/auth/db.auth" ]] ||
  die "no auth/{PK,KEK,db}.auth in ${KEYS}"
[[ -z "${rotate}" || -r "${KEYS}/kek.key" ]] || die "--rotate needs a readable kek.key in ${KEYS}"
[[ -f "${CLOUD}" && -d "${SEED}" ]] ||
  die "no cloud image or seed: run docs/spikes/sealed-composefs/run.sh install once"

guest() {
  ssh -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -i "${CACHE}/vm-ssh-key" -p 2222 ivy@127.0.0.1 "$@"
}

wait_for_guest() {
  local tries=60
  until guest true; do
    ((--tries)) || die "guest never answered SSH"
    sleep 5
  done
}

reboot_guest() {
  guest sudo systemctl reboot || true
  sleep 10
  wait_for_guest
}

# The value byte of a one-byte global variable, after efivarfs's 4-byte
# attribute header.
global_var() {
  guest "od -A n -t u1 -j 4 -N 1 /sys/firmware/efi/efivars/$1-${GLOBAL}" | tr -d ' '
}

# Write an authenticated update to a variable through efivarfs: the 4-byte
# attribute header, then the .auth file. sbvarsign signs with
# TIME_BASED_AUTHENTICATED_WRITE_ACCESS always set, so a replacement is 0x27
# and an append 0x67, and the header has to match what was signed. efivarfs
# takes a variable in a single write(), so the bytes are staged in a file
# first: cat from a pipe writes each read on its own.
write_var() {
  local file="$1" var="$2" header="$3"
  { printf "${header}"; cat "${file}"; } | guest "cat > /tmp/update.var"
  guest "sudo sh -c 'f=/sys/firmware/efi/efivars/${var}; if [ -e \$f ]; then chattr -i \$f; fi; cat /tmp/update.var > \$f'"
}

# Every certificate in an EFI signature-list variable, as SHA-1 thumbprint and
# subject.
list_certs() {
  guest "sudo cat /sys/firmware/efi/efivars/$1" | python3 -c '
import sys, struct, hashlib, subprocess
d = sys.stdin.buffer.read()[4:]
while d:
    t, ls, hs, ss = struct.unpack("<16sIII", d[:28])
    body = d[28 + hs:ls]
    for i in range(0, len(body), ss):
        der = body[i + 16:i + ss]
        subj = subprocess.run(["openssl", "x509", "-inform", "DER", "-noout", "-subject"],
                              input=der, capture_output=True).stdout.decode().strip()
        print(hashlib.sha1(der).hexdigest(), subj)
    d = d[ls:]
'
}

state() {
  log "SetupMode=$(global_var SetupMode) SecureBoot=$(global_var SecureBoot)"
}

"${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
"${ROOT}/bin/kiln-vm-x86" create --setup-mode --disk-image "${CLOUD}" --disk-size 16G >/dev/null
"${ROOT}/bin/kiln-vm-x86" start --seed "${SEED}" >/dev/null
trap '"${ROOT}/bin/kiln-vm-x86" destroy >/dev/null' EXIT
wait_for_guest
log "## before enrollment"
state

# db and KEK first: writing PK ends setup mode, after which only KEK-signed
# db and PK-signed KEK updates are accepted.
log "## enrolling ${KEYS}/auth: db, KEK, PK"
write_var "${KEYS}/auth/db.auth" "db-${SECURITY_DB}" '\x27\x00\x00\x00'
write_var "${KEYS}/auth/KEK.auth" "KEK-${GLOBAL}" '\x27\x00\x00\x00'
write_var "${KEYS}/auth/PK.auth" "PK-${GLOBAL}" '\x27\x00\x00\x00'
state
reboot_guest
log "## after reboot (shim, Fedora's GRUB and kernel, under the enrolled keys)"
state
log "PK:";  list_certs "PK-${GLOBAL}"
log "KEK:"; list_certs "KEK-${GLOBAL}"
log "db:";  list_certs "db-${SECURITY_DB}"

[[ -n "${rotate}" ]] || exit 0

log "## rotation: append db-next, signed by the KEK"
KILN_TOOLS_VOLUMES="${KEYS}" "${ROOT}/bin/kiln-tools" sh -c "
  set -e; cd '${KEYS}'
  openssl req -quiet -new -x509 -sha256 -days 3650 -newkey rsa:4096 -nodes \
    -subj '/CN=kiln test db next/' -keyout db-next.key -out db-next.pem 2>/dev/null
  openssl x509 -in db-next.pem -outform DER -out db-next.der
  sbsiglist --owner \"\$(cat owner.guid)\" --type x509 --output db-next.esl db-next.der
  sbvarsign --include-attrs \
    --attr NON_VOLATILE,BOOTSERVICE_ACCESS,RUNTIME_ACCESS,APPEND_WRITE \
    --key kek.key --cert kek.pem --output auth/db-append-next.auth db db-next.esl >/dev/null"
# --include-attrs already wrote the header.
write_var "${KEYS}/auth/db-append-next.auth" "db-${SECURITY_DB}" ''
log "db after the append:"; list_certs "db-${SECURITY_DB}"

log "## rotation: switch to db-next and replace db, dropping the old key"
mv "${KEYS}/db.key" "${KEYS}/db-retired.key"
mv "${KEYS}/db.pem" "${KEYS}/db-retired.pem"
mv "${KEYS}/db-next.key" "${KEYS}/db.key"
mv "${KEYS}/db-next.pem" "${KEYS}/db.pem"
"${ROOT}/bin/kiln-keys" test "${KEYS}" >/dev/null
write_var "${KEYS}/auth/db.auth" "db-${SECURITY_DB}" '\x27\x00\x00\x00'
log "db after the replacement:"; list_certs "db-${SECURITY_DB}"
reboot_guest
log "## after reboot"
state
