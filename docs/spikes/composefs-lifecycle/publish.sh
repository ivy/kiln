#!/usr/bin/env bash
# Build generation N of the sealed spike image and push it to the local test
# registry as :N and :latest, for the guest to upgrade to.
#
#   docs/spikes/composefs-lifecycle/publish.sh N
#
# The registry is a plain registry:2 container on 127.0.0.1:5050, which the
# Secure Boot VM reaches as 10.0.2.2:5050 (see composefs-lifecycle.md).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly CACHE="${HOME}/.cache/kiln"
readonly KEYS="${CACHE}/test-keys"
readonly REPO=127.0.0.1:5050/kiln-sealed-spike
readonly GEN="${1:?usage: publish.sh N}"

nice podman build --jobs 1 --memory 6g --build-arg "generation=${GEN}" \
  --secret "id=db_key,src=${KEYS}/db.key" --secret "id=db_cert,src=${KEYS}/db.pem" \
  --secret "id=console_hash,src=${CACHE}/console-hash" \
  --build-context "system=${ROOT}/files/system" \
  -t "${REPO}:${GEN}" "${HERE}/../sealed-composefs" >"${CACHE}/spike/build-${GEN}.log" 2>&1 || {
  tail -30 "${CACHE}/spike/build-${GEN}.log" >&2
  exit 1
}
podman tag "${REPO}:${GEN}" "${REPO}:latest"
for tag in "${GEN}" latest; do
  podman push -q --tls-verify=false "${REPO}:${tag}"
done
echo "publish.sh: generation ${GEN} at ${REPO}:latest ($(podman image inspect "${REPO}:${GEN}" --format '{{.Digest}}'))"
