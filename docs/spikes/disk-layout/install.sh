#!/usr/bin/env bash
# Install the sealed spike image onto a blank disk with the layout in
# docs/reference/disk-layout.md, from a Fedora Cloud installer guest, then
# boot it in kiln's Secure Boot VM. The image makes its own swapfile at first
# boot (kiln-swapfile.service). The disk's LUKS passphrase is
# ~/.cache/kiln/spike/luks-test-passphrase, typed at the VM's console.
#
#   docs/spikes/disk-layout/install.sh IMAGE [START-OPTION...]
#
# START-OPTIONs go to bin/kiln-vm-x86 start for the installed system, such as
# --credential to give a test image an account.
#
# IMAGE is a reference the guest can pull, such as
# 10.0.2.2:5050/kiln-sealed-spike:20 from the lifecycle spike's registry
# (docs/spikes/composefs-lifecycle/publish.sh). The installer guest is the
# sealed-composefs spike's: run that once first for the cloud image and seed.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly CACHE="${HOME}/.cache/kiln"
readonly WORK="${CACHE}/spike"
readonly CLOUD="${CACHE}/images/Fedora-Cloud-Base-Generic-45-1.4.x86_64.qcow2"
readonly TARGET="${WORK}/target-layout.qcow2"
readonly PASSPHRASE="${WORK}/luks-test-passphrase"
readonly IMAGE="${1:?usage: install.sh IMAGE [START-OPTION...]}"
shift

log() { echo "install.sh: $*" >&2; }

guest() {
  ssh -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -i "${CACHE}/vm-ssh-key" -p 2222 ivy@127.0.0.1 "$@"
}

[[ -f "${CLOUD}" && -d "${WORK}/seed" ]] || {
  log "no installer cloud image or seed: run docs/spikes/sealed-composefs/run.sh install once"
  exit 1
}
[[ -s "${PASSPHRASE}" ]] || (umask 077 && openssl rand -hex 12 >"${PASSPHRASE}")

rm -f "${TARGET}"
qemu-img create -q -f qcow2 "${TARGET}" 64G
export KILN_VM=kiln-installer
"${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
"${ROOT}/bin/kiln-vm-x86" create --disk-image "${CLOUD}" --disk-size 32G >/dev/null
"${ROOT}/bin/kiln-vm-x86" start --seed "${WORK}/seed" --extra-disk "${TARGET}" >/dev/null
tries=60
until guest true; do
  ((--tries)) || { log "installer guest never answered SSH"; exit 1; }
  sleep 5
done

log "partitioning, encrypting and installing ${IMAGE}"
# ssh joins its arguments into one command line, so the script goes on stdin.
# bash -s reads it a line at a time, so the line after the read is what the
# read consumes: the passphrase.
{
  printf 'set -euo pipefail\nread -r pass\n'
  cat "${PASSPHRASE}"
  cat <<SCRIPT
disk=/dev/disk/by-id/virtio-kiln-extra
dnf -q -y install dosfstools cryptsetup btrfs-progs >/dev/null 2>&1

# Two partitions, found by type: the ESP and the x86-64 root.
sfdisk -q --wipe always --label gpt "\${disk}" <<'PT'
size=4GiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name=EFI-SYSTEM
type=4F68BCE3-E8CD-4DB1-96E7-FBCAF984B709, name=root
PT
udevadm settle
mkfs.vfat -F 32 -n EFI-SYSTEM "\${disk}-part1" >/dev/null

printf %s "\${pass}" | cryptsetup luksFormat --type luks2 --batch-mode \
  --cipher aes-xts-plain64 --key-size 512 --pbkdf argon2id --sector-size 4096 \
  --label root --key-file - "\${disk}-part2"
# Discard is a flag in the LUKS2 header, so it holds however the volume is
# unlocked; the gpt-auto root doesn't read rd.luks.options.
printf %s "\${pass}" | cryptsetup open --allow-discards --persistent --key-file - "\${disk}-part2" root
# The recovery key goes to the owner's password manager; here it is thrown away.
printf %s "\${pass}" > /run/pass && chmod 600 /run/pass
systemd-cryptenroll --unlock-key-file=/run/pass --recovery-key "\${disk}-part2" >/dev/null
rm /run/pass

mkfs.btrfs -q -L root /dev/mapper/root
mkdir -p /var/mnt/target
mount -o compress=zstd:1 /dev/mapper/root /var/mnt/target
mkdir -p /var/mnt/target/boot
mount "\${disk}-part1" /var/mnt/target/boot

podman pull -q --tls-verify=false ${IMAGE} >/dev/null
podman run --rm --privileged --pid=host -v /var/lib/containers:/var/lib/containers -v /dev:/dev \
  -v /var/mnt/target:/target --security-opt label=type:unconfined_t ${IMAGE} \
  bootc install to-filesystem --root-mount-spec="" /target

echo "## layout"
lsblk -o NAME,SIZE,TYPE,FSTYPE,PARTTYPENAME,LABEL "\${disk}"
cryptsetup luksDump "\${disk}-part2" | grep -E '^(Version|Label|Flags)|^\s+(Cipher|Key|PBKDF|Memory|Time cost|Threads)|^\s+[0-9]+: luks2|sector|systemd-recovery'
btrfs subvolume list /var/mnt/target
df -h /var/mnt/target/boot /var/mnt/target
umount -R /var/mnt/target
cryptsetup close root
SCRIPT
} | guest sudo bash -s 2>&1 | tee "${WORK}/layout-install.log" | sed -n '/^## layout/,$p'
"${ROOT}/bin/kiln-vm-x86" destroy >/dev/null

export KILN_VM=kiln-sealed
"${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
"${ROOT}/bin/kiln-vm-x86" create --disk-image "${TARGET}" --disk-size 64G >/dev/null
"${ROOT}/bin/kiln-vm-x86" start "$@" >/dev/null
log "booting; type the passphrase at the console (KILN_VM=kiln-sealed)"
