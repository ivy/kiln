#!/usr/bin/env bash
# Check that a kiln device refuses images its trust policy doesn't accept.
#
#   docs/spikes/trust-policy/run.sh
#
# Runs against the kiln-sealed VM, installed from a kiln image as in
# docs/how-to/test-an-image-in-the-vm.md. It pushes four generations of the
# small sealed spike image (docs/spikes/composefs-lifecycle/publish.sh, 13 to
# 16) to the local registry as 127.0.0.1:5050/kiln-test: unsigned, and signed
# by keys a, b and c. Each tag has to be a different image: a sigstore
# signature is attached to a manifest digest, so tags sharing a digest share
# its signatures.
# In the guest it adds a scope for that repository to kiln's
# /etc/containers/policy.json, shaped like the shipped ghcr.io/ivy/kiln entry
# with keyPaths [a, b], then runs `bootc switch` to each. Expected: unsigned
# and c refused, a and b accepted. Test keys live in
# ~/.cache/kiln/spike/policy-keys.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly KEYS="${HOME}/.cache/kiln/spike/policy-keys"
readonly SOURCE=127.0.0.1:5050/kiln-sealed-spike
readonly PUSH=127.0.0.1:5050/kiln-test
readonly PULL=10.0.2.2:5050/kiln-test
export KILN_VM=kiln-sealed

log() { echo "run.sh: $*" >&2; }

con() { "${ROOT}/bin/kiln-console" --sudo "$@" 2>&1 | grep -v -E 'audit:|^\s*$|#[123]\)|password you type|Administrator|lecture'; }

mkdir -p "${KEYS}"
chmod 700 "${KEYS}"
for k in a b c; do
  [[ -s "${KEYS}/${k}.pub" ]] && continue
  (umask 077 && openssl rand -base64 32 >"${KEYS}/${k}.passphrase")
  skopeo generate-sigstore-key --output-prefix "${KEYS}/${k}" --passphrase-file "${KEYS}/${k}.passphrase" >/dev/null
done

# skopeo writes sigstore signatures as attachments when registries.d says so.
regd="$(mktemp -d)"
trap 'rm -rf "${regd}"' EXIT
printf 'docker:\n  127.0.0.1:5050:\n    use-sigstore-attachments: true\n' >"${regd}/local.yaml"

log "pushing ${PUSH}: unsigned, a, b, c"
skopeo copy -q --dest-tls-verify=false --dest-no-creds "containers-storage:${SOURCE}:13" "docker://${PUSH}:unsigned"
gen=14
for k in a b c; do
  skopeo copy -q --dest-tls-verify=false --dest-no-creds --registries.d "${regd}" \
    --sign-by-sigstore-private-key "${KEYS}/${k}.private" --sign-passphrase-file "${KEYS}/${k}.passphrase" \
    --sign-identity "${PULL}:${k}" "containers-storage:${SOURCE}:${gen}" "docker://${PUSH}:${k}"
  gen=$((gen + 1))
done

log "adding a ${PULL} scope to the guest's policy, accepting keys a and b"
for k in a b; do
  "${ROOT}/bin/kiln-console" --put "${KEYS}/${k}.pub" "/tmp/${k}.pub" >/dev/null
done
con "install -d /etc/pki/kiln-test && install -m 0644 /tmp/a.pub /tmp/b.pub /etc/pki/kiln-test/" \
  "printf '[[registry]]\nlocation = \"10.0.2.2:5050\"\ninsecure = true\n' > /etc/containers/registries.conf.d/50-kiln-test.conf" \
  "printf 'docker:\n  10.0.2.2:5050:\n    use-sigstore-attachments: true\n' > /etc/containers/registries.d/kiln-test.yaml" \
  "python3 -c 'import json; f=\"/etc/containers/policy.json\"; p=json.load(open(f)); e=dict(p[\"transports\"][\"docker\"][\"ghcr.io/ivy/kiln\"][0]); e[\"keyPaths\"]=[\"/etc/pki/kiln-test/a.pub\", \"/etc/pki/kiln-test/b.pub\"]; p[\"transports\"][\"docker\"][\"${PULL}\"]=[e]; json.dump(p, open(f, \"w\"), indent=4)'" \
  "podman image trust show | grep -E 'ghcr.io/ivy/kiln|${PULL}'"

for tag in unsigned a b c; do
  log "## bootc switch ${PULL}:${tag}"
  con "bootc switch ${PULL}:${tag} 2>&1 | tail -2"
done
con 'bootc status 2>&1 | head -12'
