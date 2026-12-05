#!/usr/bin/env bash
# Build the sealed spike image, install it onto a blank disk from a Fedora
# Cloud guest, and boot that disk in kiln's Secure Boot VM, all rootless.
#
#   docs/spikes/sealed-composefs/run.sh            build, install, boot
#   docs/spikes/sealed-composefs/run.sh install    install the last build, boot
#
# The VMs trust the PK/KEK/db in ~/.cache/kiln/test-keys (bin/kiln-keys test),
# and the image is signed with that db key. The console user's password is
# ~/.cache/kiln/console-password, as bin/kiln-console expects.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly CACHE="${HOME}/.cache/kiln"
readonly WORK="${CACHE}/spike"
readonly KEYS="${CACHE}/test-keys"
readonly IMAGE=localhost/kiln-sealed-spike:latest
readonly FEDORA=45 CLOUD_BUILD=1.4
readonly CLOUD_BASE="https://dl.fedoraproject.org/pub/fedora/linux/releases/${FEDORA}/Cloud/x86_64/images"
readonly CLOUD="Fedora-Cloud-Base-Generic-${FEDORA}-${CLOUD_BUILD}.x86_64.qcow2"
readonly HTTP_PORT=8088 SSH_PORT=2222

log() { echo "run.sh: $*" >&2; }

cloud_image() {
  # Fedora Cloud, verified against the CHECKSUM file Fedora's key signed.
  local dir="${CACHE}/images" sums="Fedora-Cloud-${FEDORA}-${CLOUD_BUILD}-x86_64-CHECKSUM"
  mkdir -p "${dir}"
  [[ -f "${dir}/${CLOUD}" ]] && return
  curl -fsSL -o "${dir}/${sums}" "${CLOUD_BASE}/${sums}"
  curl -fsSL -C - -o "${dir}/${CLOUD}.part" "${CLOUD_BASE}/${CLOUD}"
  "${ROOT}/bin/kiln-tools" bash -c "
    set -euo pipefail
    cd '${dir}'
    gpg --dearmor < /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-${FEDORA}-primary > /tmp/fedora.gpg
    gpgv --keyring /tmp/fedora.gpg '${sums}'
    grep -F '(${CLOUD}) = ' '${sums}' | sed 's/^SHA256 (.*) = \(.*\)/\1  ${CLOUD}.part/' | sha256sum -c"
  mv "${dir}/${CLOUD}.part" "${dir}/${CLOUD}"
}

seed() {
  # The installer guest is disposable: key-only SSH and passwordless sudo.
  [[ -f "${CACHE}/vm-ssh-key" ]] || ssh-keygen -q -t ed25519 -N '' -C kiln-vm -f "${CACHE}/vm-ssh-key"
  mkdir -p "${WORK}/seed"
  cat >"${WORK}/seed/user-data" <<EOF
#cloud-config
users:
  - name: ivy
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
      - $(cat "${CACHE}/vm-ssh-key.pub")
ssh_pwauth: false
EOF
  printf 'instance-id: kiln-installer\nlocal-hostname: kiln-installer\n' >"${WORK}/seed/meta-data"
}

guest() {
  ssh -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -i "${CACHE}/vm-ssh-key" -p "${SSH_PORT}" ivy@127.0.0.1 "$@"
}

build() {
  [[ -f "${KEYS}/db.key" ]] || "${ROOT}/bin/kiln-keys" test
  (umask 077 && "${ROOT}/bin/kiln-tools" openssl passwd -6 -stdin \
    <"${CACHE}/console-password" >"${CACHE}/console-hash")
  log "building ${IMAGE} (log: ${WORK}/build.log)"
  nice podman build --jobs 1 --memory 6g \
    --secret "id=db_key,src=${KEYS}/db.key" --secret "id=db_cert,src=${KEYS}/db.pem" \
    --secret "id=console_hash,src=${CACHE}/console-hash" \
    --build-context "system=${ROOT}/files/system" \
    -t "${IMAGE}" "${HERE}" >"${WORK}/build.log" 2>&1 || {
    tail -30 "${WORK}/build.log" >&2
    exit 1
  }
}

install() {
  cloud_image
  seed
  podman save -q --format oci-archive -o "${WORK}/sealed.ociarchive" "${IMAGE}"
  python3 -m http.server "${HTTP_PORT}" --bind 127.0.0.1 --directory "${WORK}" \
    >"${WORK}/http.log" 2>&1 &
  HTTP_PID=$!
  trap 'kill "${HTTP_PID}" 2>/dev/null || true' EXIT

  rm -f "${WORK}/target.qcow2"
  qemu-img create -q -f qcow2 "${WORK}/target.qcow2" 32G
  export KILN_VM=kiln-installer
  "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
  "${ROOT}/bin/kiln-vm-x86" create --disk-image "${CACHE}/images/${CLOUD}" --disk-size 32G
  "${ROOT}/bin/kiln-vm-x86" start --seed "${WORK}/seed" --extra-disk "${WORK}/target.qcow2"
  log "waiting for the installer guest"
  local tries=60
  until guest true; do
    ((--tries)) || { log "installer guest never answered SSH"; exit 1; }
    sleep 5
  done

  log "installing onto the target disk"
  # ssh joins its arguments into one command line, so the script goes on stdin.
  guest sudo sh -eu >"${WORK}/install.log" 2>&1 <<SCRIPT || {
curl -fsS -o /var/tmp/sealed.ociarchive http://10.0.2.2:${HTTP_PORT}/sealed.ociarchive
podman load -q -i /var/tmp/sealed.ociarchive
rm /var/tmp/sealed.ociarchive
podman run --rm --privileged --pid=host \
  -v /var/lib/containers:/var/lib/containers -v /dev:/dev \
  --security-opt label=type:unconfined_t ${IMAGE} \
  bootc install to-disk --wipe /dev/disk/by-id/virtio-kiln-extra
SCRIPT
    tail -30 "${WORK}/install.log" >&2
    exit 1
  }
  "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null

  export KILN_VM=kiln-sealed
  "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
  "${ROOT}/bin/kiln-vm-x86" create --disk-image "${WORK}/target.qcow2" --disk-size 32G
  "${ROOT}/bin/kiln-vm-x86" start
  log "booting; KILN_VM=kiln-sealed bin/kiln-console drives it"
}

mkdir -p "${WORK}"
case "${1:-all}" in
  all) build; install ;;
  install) install ;;
  *) echo "usage: run.sh [install]" >&2; exit 1 ;;
esac
