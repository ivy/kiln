#!/usr/bin/env bash
# How much does a kiln update transfer, flat and rechunked with chunkah?
#
#   docs/spikes/rechunking/run.sh build N      # build variant N both ways and push it
#   docs/spikes/rechunking/run.sh chunk N      # only the chunked half
#   docs/spikes/rechunking/run.sh rebuild      # variant 0 again, rootfs uncached
#   docs/spikes/rechunking/run.sh install flat|chunk
#   docs/spikes/rechunking/run.sh upgrade flat|chunk N
#   docs/spikes/rechunking/run.sh layers IMAGE...
#
# Variants are cumulative, each one change on top of the last, built in a
# worktree of HEAD under ~/.cache/kiln/spike/rechunking/tree:
#   0  HEAD as it is
#   1  one more package (hexyl), standing in for a package update
#   2  one configuration file changed (a comment in sshd's drop-in)
#   3  a different kernel (dnf downgrade: Fedora 45's 7.3.4-300 in place of
#      7.3.6-300), standing in for a kernel update
#
# build makes each variant twice. Flat is bin/kiln-build as it is: the rootfs
# as one layer. Chunked is the Containerfile's rootfs-split stage split by
# chunkah into content-based layers, then sealed by the repository's
# Containerfile.seal, so the composefs digest is computed from the chunked
# image. They are pushed to the
# test registry as kiln-rc-flat:vN and kiln-rc-chunk:vN.
#
# install puts variant 0 into the Secure Boot VM (kiln-sealed) as
# docs/spikes/disk-layout/install.sh does; upgrade switches the VM to variant
# N and reports what the registry served for it: every blob GET, from its
# access log, by size.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly CACHE="${HOME}/.cache/kiln"
readonly WORK="${CACHE}/spike/rechunking"
readonly TREE="${WORK}/tree"
readonly REGISTRY=127.0.0.1:5050 GUEST_REGISTRY=10.0.2.2:5050
readonly MAX_LAYERS="${MAX_LAYERS:-64}"
export KILN_VM=kiln-sealed

log() { echo "run.sh: $(date +%T) $*" >&2; }
die() { log "$*"; exit 1; }

# The worktree at HEAD with variant N's changes on it.
prepare() {
  local n="$1"
  [[ -d "${TREE}" ]] || git -C "${ROOT}" worktree add --detach "${TREE}" HEAD >/dev/null
  git -C "${TREE}" checkout --quiet --detach "$(git -C "${ROOT}" rev-parse HEAD)"
  git -C "${TREE}" reset --quiet --hard
  # podman's build cache leaves a from=STAGE mount's content out of the key
  # (kiln#105), so a variant's package list differs from every other's, which
  # makes the package step run again rather than reuse another variant's.
  echo "# rechunking spike: variant ${n}" >>"${TREE}/image/packages.txt"
  ((n >= 1)) && echo hexyl >>"${TREE}/image/packages.txt"
  ((n >= 2)) && echo '# rechunking spike: one changed file' >>"${TREE}/files/system/etc/ssh/sshd_config.d/10-kiln.conf"
  if ((n >= 3)); then
    python3 - "${TREE}/Containerfile" <<'EOF'
import sys
p = sys.argv[1]; s = open(p).read()
anchor = "# The initramfs, regenerated"
swap = ("# rechunking spike: a different kernel\n"
        "RUN --mount=type=tmpfs,target=/var/cache --mount=type=tmpfs,target=/var/log \\\n"
        "    dnf -y downgrade kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra \\\n"
        "    && ls /usr/lib/modules\n\n")
assert s.count(anchor) == 1
open(p, "w").write(s.replace(anchor, swap + anchor))
EOF
  fi
}

# Builds a target of the worktree's Containerfile under bin/kiln-build's caps.
# A build one job at a time runs the stages before the target too, signed
# systemd-boot among them, so it gets the test keys.
stage() {
  local target="$1" tag="$2"
  nice podman build --quiet --jobs 1 --memory 12g --cpu-period 100000 --cpu-quota 800000 \
    --secret "id=db_key,src=${CACHE}/test-keys/db.key" --secret "id=db_cert,src=${CACHE}/test-keys/db.pem" \
    --file "${TREE}/Containerfile" --target "${target}" --tag "${tag}" "${TREE}" >/dev/null
}

# Splits the rootfs-split image with chunkah. Everything in the rootfs is
# readable only to its root, so chunkah runs as the container's root, not as
# the calling user. chunkah clamps the mtime of whatever it can't date from a
# package to SOURCE_DATE_EPOCH, and kiln's build writes after the base image
# was made, so the base image's creation time clamps every file and directory
# the build touched: unchanged content then makes identical layers.
chunk() {
  local split="$1" out="$2" base epoch
  base="$(sed -n 's/^ARG BASE=//p' "${TREE}/Containerfile")"
  epoch="$(podman image inspect --format '{{.Created.Unix}}' "${base}")"
  rm -rf "${WORK}/oci"
  podman run --rm --security-opt label=disable \
    --mount "type=image,src=${split},dst=/chunkah" --volume "${WORK}:/work" \
    --env "CHUNKAH_CONFIG_STR=$(podman inspect "${split}")" --env "SOURCE_DATE_EPOCH=${epoch}" \
    localhost/kiln-rc:tools chunkah build --rootfs /chunkah --max-layers "${MAX_LAYERS}" --prune /sysroot/ \
    --label ostree.commit- --label ostree.final-diffid- --label ostree.linux- \
    --label rpmostree.inputhash- --label org.opencontainers.image.version- \
    --label containers.bootc=1 --label ostree.bootable=true \
    --label org.opencontainers.image.source=https://github.com/ivy/kiln --label org.opencontainers.image.licenses=ISC \
    --output oci:/work/oci
  # The host's policy has no rule for local OCI layouts; this one is the
  # spike's own output.
  echo '{"default":[{"type":"insecureAcceptAnything"}]}' >"${WORK}/accept.json"
  podman tag "$(podman pull --quiet --signature-policy "${WORK}/accept.json" "oci:${WORK}/oci")" "${out}"
}

# Seals the chunked image, uncached: podman's build cache leaves the content
# of a from= mount out of a step's key, even with the image's ID as a build
# argument, so a cached seal can carry another image's UKI (kiln#105).
seal() {
  local split kernel tools out="$3"
  split="$(podman image inspect --format '{{.Id}}' "$1")"
  kernel="$(podman image inspect --format '{{.Id}}' "$2")"
  tools="$(podman image inspect --format '{{.Id}}' localhost/kiln-rc:tools)"
  nice podman build --quiet --no-cache --jobs 1 --memory 8g --file "${ROOT}/Containerfile.seal" \
    --build-arg "SPLIT=${split}" --build-arg "TOOLS=${tools}" --build-arg "KERNEL=${kernel}" \
    --secret "id=db_key,src=${CACHE}/test-keys/db.key" --secret "id=db_cert,src=${CACHE}/test-keys/db.pem" \
    --tag "${out}" "${HERE}" >/dev/null
}

timed() {
  local label="$1" start; shift
  start="$(date +%s)"
  "$@"
  echo "${label} $(($(date +%s) - start))" >>"${WORK}/times"
  log "${label}: $(($(date +%s) - start)) s"
}

build() {
  local n="$1" tag="v$1"
  mkdir -p "${WORK}"
  prepare "${n}"
  timed "flat-${tag}" "${TREE}/bin/kiln-build" --sign test linux/amd64 "localhost/kiln-rc:flat-${tag}" \
    >"${WORK}/build-${tag}.log" 2>&1
  podman push --quiet --tls-verify=false "localhost/kiln-rc:flat-${tag}" "${REGISTRY}/kiln-rc-flat:${tag}"
  chunked "${n}"
}

# The chunked half of build, from the stages the flat build left cached.
chunked() {
  local n="$1" tag="v$1"
  prepare "${n}"
  stage rootfs-split "localhost/kiln-rc:split-${tag}"
  stage tools localhost/kiln-rc:tools
  stage kernel "localhost/kiln-rc:kernel-${tag}"
  timed "chunk-${tag}" chunk "localhost/kiln-rc:split-${tag}" "localhost/kiln-rc:chunked-${tag}"
  timed "seal-${tag}" seal "localhost/kiln-rc:chunked-${tag}" "localhost/kiln-rc:kernel-${tag}" \
    "localhost/kiln-rc:chunk-${tag}"
  podman push --quiet --tls-verify=false "localhost/kiln-rc:chunk-${tag}" "${REGISTRY}/kiln-rc-chunk:${tag}"
  layers "${REGISTRY}/kiln-rc-flat:${tag}" "${REGISTRY}/kiln-rc-chunk:${tag}"
}

# Variant 0 again with the rootfs stage's cache busted: what an equivalent
# build reuses.
rebuild() {
  prepare 0
  sed -i 's|^FROM ${BASE} AS rootfs$|FROM ${BASE} AS rootfs\nRUN echo "rechunking spike: uncached rebuild" >/dev/null|' "${TREE}/Containerfile"
  grep -q 'uncached rebuild' "${TREE}/Containerfile" || die "rebuild: couldn't bust the rootfs cache"
  timed flat-v0r "${TREE}/bin/kiln-build" --sign test linux/amd64 localhost/kiln-rc:flat-v0r >"${WORK}/build-v0r.log" 2>&1
  stage rootfs-split localhost/kiln-rc:split-v0r
  stage kernel localhost/kiln-rc:kernel-v0r
  timed chunk-v0r chunk localhost/kiln-rc:split-v0r localhost/kiln-rc:chunked-v0r
  timed seal-v0r seal localhost/kiln-rc:chunked-v0r localhost/kiln-rc:kernel-v0r localhost/kiln-rc:chunk-v0r
  podman push --quiet --tls-verify=false localhost/kiln-rc:flat-v0r "${REGISTRY}/kiln-rc-flat:v0r"
  podman push --quiet --tls-verify=false localhost/kiln-rc:chunk-v0r "${REGISTRY}/kiln-rc-chunk:v0r"
}

# Each image's layers as the registry stores them: digest and compressed size.
layers() {
  local image
  for image in "$@"; do
    "${ROOT}/bin/kiln-tools" skopeo inspect --tls-verify=false --raw "docker://${image}" |
      jq -r --arg image "${image}" '.layers[] | "\($image) \(.digest) \(.size)"'
  done
}

install() {
  local kind="$1"
  local creds=() f
  for f in "${CACHE}"/spike/creds/*; do creds+=(--credential "${f##*/}=${f}"); done
  "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
  "${ROOT}/docs/spikes/disk-layout/install.sh" "${GUEST_REGISTRY}/kiln-rc-${kind}:v0" "${creds[@]}"
  wait_login 0
  sleep 20
  "${ROOT}/bin/kiln-console" --sudo \
    "printf '[[registry]]\nlocation = \"${GUEST_REGISTRY}\"\ninsecure = true\n' >/etc/containers/registries.conf.d/50-spike.conf" \
    'bootc status --format=json | jq -r .status.booted.image.image.image'
}

# Waits for a login prompt on the serial console after byte OFFSET of its log.
wait_login() {
  local offset="$1" serial="${CACHE}/vm/${KILN_VM}/serial.log"
  for _ in $(seq 120); do
    tail -c "+$((offset + 1))" "${serial}" | tr -d '\r' | grep -a -q 'login:' && return
    sleep 5
  done
  die "no login prompt"
}

# Switches the VM to variant N, sums the blob bytes the registry served while
# it did, and reboots into it.
upgrade() {
  local kind="$1" n="$2" since start seconds offset
  since="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  sleep 1
  start="$(date +%s)"
  "${ROOT}/bin/kiln-console" --sudo "bootc switch ${GUEST_REGISTRY}/kiln-rc-${kind}:v${n} 2>&1 | tail -3"
  seconds=$(($(date +%s) - start))
  podman logs --since "${since}" kiln-registry 2>&1 |
    grep -E '"GET /v2/kiln-rc-[a-z]+/blobs/sha256:[0-9a-f]+ HTTP/1.1" 200 ' |
    awk -v label="${kind}-v${n}" -v s="${seconds}" '{n++; b+=$10} END {printf "%s blobs=%d bytes=%d seconds=%d\n", label, n, b, s}' |
    tee -a "${WORK}/transfers"
  offset="$(stat -c %s "${CACHE}/vm/${KILN_VM}/serial.log")"
  "${ROOT}/bin/kiln-console" --sudo 'systemctl reboot' >/dev/null 2>&1 || true
  wait_login "${offset}"
  sleep 20
  "${ROOT}/bin/kiln-console" --sudo 'bootc status --format=json | jq -r .status.booted.image.image.image' \
    'systemctl is-system-running'
}

case "${1:-}" in
  build) build "${2:?usage: run.sh build N}" ;;
  chunk) chunked "${2:?usage: run.sh chunk N}" ;;
  rebuild) rebuild ;;
  install) install "${2:?usage: run.sh install flat|chunk}" ;;
  upgrade) upgrade "${2:?}" "${3:?usage: run.sh upgrade flat|chunk N}" ;;
  layers) shift; layers "$@" ;;
  *) die "usage: run.sh build N | rebuild | install flat|chunk | upgrade flat|chunk N | layers IMAGE..." ;;
esac
