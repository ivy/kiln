#!/usr/bin/env bash
# Install the sealed spike image with Fedora 45's installer and a Kickstart,
# onto the blank disk of kiln's Secure Boot VM, then boot what it installed.
#
#   docs/spikes/installer/run.sh install native|pre [IMAGE]
#   docs/spikes/installer/run.sh boot
#
# native  Anaconda's own bootc payload: `bootc --composefs
#         --bootloader=systemd`, with Anaconda partitioning and encrypting.
# pre     The Kickstart's %pre lays out the disk as docs/reference/disk-layout.md
#         says and runs the image's own `bootc install to-filesystem`, then
#         powers off before Anaconda does anything else.
#
# IMAGE defaults to the sealed-composefs spike's
# 10.0.2.2:5050/kiln-sealed-spike:latest (docs/spikes/composefs-lifecycle/
# publish.sh). The installer is Fedora's netinstall ISO with its boot menu
# changed to start at once, on the serial console, with the installer's sshd
# on (root, ~/.cache/kiln/vm-ssh-key); the Kickstart is ks.cfg on a disk
# labelled OEMDRV, which Anaconda reads without being asked. Install powers
# the VM off; boot starts it from its disk and types the LUKS passphrase
# (~/.cache/kiln/spike/luks-test-passphrase) at the prompt on the serial
# console, with the test account from docs/spikes/disk-layout/
# test-credentials.sh but not its passphrase credential.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly CACHE="${HOME}/.cache/kiln"
readonly WORK="${CACHE}/spike/installer"
readonly ISO="${CACHE}/images/Fedora-Everything-netinst-x86_64-45-1.4.iso"
readonly PASSPHRASE="${CACHE}/spike/luks-test-passphrase"
export KILN_VM=kiln-sealed

log() { echo "run.sh: $*" >&2; }
die() { log "$*"; exit 1; }

# Fedora's installer ISO with its boot menu changed: boot the installer at
# once, on the serial console, with sshd. GRUB reads /EFI/BOOT/grub.cfg from
# the ISO 9660 filesystem; xorriso replaces it and replays the ISO's boot
# setup, the EFI partition appended after the filesystem included.
installer_iso() {
  local out="${WORK}/installer.iso"
  [[ -s "${out}" ]] && return
  [[ -s "${ISO}" ]] || die "no ${ISO}: download it and check its signed CHECKSUM"
  local tools=(env KILN_TOOLS_VOLUMES="${WORK} $(dirname "${ISO}")" "${ROOT}/bin/kiln-tools")
  "${tools[@]}" xorriso -osirrox on -indev "${ISO}" -extract /EFI/BOOT/grub.cfg "${WORK}/grub.cfg" 2>/dev/null
  chmod u+w "${WORK}/grub.cfg"
  sed -i -e 's/^set default=.*/set default="0"/' -e 's/^set timeout=.*/set timeout=1/' \
    -e '0,/ quiet$/s// inst.text inst.sshd console=tty0 console=ttyS0,115200/' "${WORK}/grub.cfg"
  rm -f "${out}.new"
  "${tools[@]}" xorriso -indev "${ISO}" -outdev "${out}.new" -map "${WORK}/grub.cfg" /EFI/BOOT/grub.cfg \
    -boot_image any replay 2>/dev/null
  mv "${out}.new" "${out}"
}

# Kickstart commands both modes share: a text install that leaves only the
# target disk, vda, to Anaconda, and lets root in to the installer over SSH.
ks_common() {
  cat <<EOF
text
lang en_US.UTF-8
keyboard us
timezone Etc/UTC --utc
network --bootproto=dhcp --activate
ignoredisk --only-use=vda
rootpw --lock
sshpw --username=root --sshkey "$(cat "${CACHE}/vm-ssh-key.pub")"
poweroff

# The image comes from the spike's plain-HTTP registry on the host.
%pre --erroronfail
mkdir -p /etc/containers/registries.conf.d
printf '[[registry]]\nlocation = "10.0.2.2:5050"\ninsecure = true\n' >/etc/containers/registries.conf.d/50-spike.conf
%end
EOF
}

ks_native() {
  local image="$1"
  ks_common
  cat <<EOF
zerombr
clearpart --all --initlabel --disklabel=gpt
# Anaconda's own encrypted Btrfs layout: an ESP at /boot/efi, an unencrypted
# ext4 /boot (it lays disks out for GRUB, which reads the kernel there, and
# refuses an encrypted root without one), and Btrfs subvolumes on LUKS2.
autopart --type=btrfs --encrypted --luks-version=luks2 --passphrase=$(cat "${PASSPHRASE}")
bootc --source-imgref=registry:${image} --composefs --bootloader=systemd
EOF
}

# The disk-layout spike's install (docs/spikes/disk-layout/install.sh), as a
# %pre script in the installer: two partitions found by type, the root
# LUKS2-encrypted with discards on in its header, Btrfs on it, and the image's
# own bootc writing the sealed deployment with no root= on the command line.
# Then the VM powers off before Anaconda's storage and payload steps run.
#
# The installer's root is in RAM, so podman keeps the image on the target
# disk: in a subvolume mounted at its own path, which bootc accepts in a root
# it otherwise requires to be empty, and which is deleted after the install.
ks_pre() {
  local image="$1"
  ks_common
  printf '%%pre --erroronfail --log=/tmp/kiln-install.log\n'
  printf "pass='%s'\n" "$(cat "${PASSPHRASE}")"
  printf 'image=%s\n' "${image}"
  cat <<'EOF'
set -euo pipefail
disk=/dev/vda

sfdisk -q --wipe always --label gpt "${disk}" <<'PT'
size=4GiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name=EFI-SYSTEM
type=4F68BCE3-E8CD-4DB1-96E7-FBCAF984B709, name=root
PT
udevadm settle
mkfs.vfat -F 32 -n EFI-SYSTEM "${disk}1" >/dev/null

printf %s "${pass}" | cryptsetup luksFormat --type luks2 --batch-mode \
  --cipher aes-xts-plain64 --key-size 512 --pbkdf argon2id --sector-size 4096 \
  --label root --key-file - "${disk}2"
printf %s "${pass}" | cryptsetup open --allow-discards --persistent --key-file - "${disk}2" root
mkfs.btrfs -q -L root /dev/mapper/root

target=/mnt/kiln-target
storage="${target}/kiln-install"
mkdir -p "${target}"
mount -o compress=zstd:1 /dev/mapper/root "${target}"
btrfs -q subvolume create "${storage}"
mount -o subvol=kiln-install /dev/mapper/root "${storage}"
mkdir -p "${target}/boot"
mount "${disk}1" "${target}/boot"

# bootc inspects the image with the installer's own podman, in its default
# storage, so that is where the subvolume goes; and its image proxy stages
# blobs in /var/tmp, which on the installer's 1.6 GB root runs out.
mkdir -p /var/lib/containers "${storage}/containers" "${storage}/tmp"
mount --bind "${storage}/containers" /var/lib/containers
mount --bind "${storage}/tmp" /var/tmp
podman pull -q --tls-verify=false "${image}" >/dev/null
# The installer's nftables can't serve podman's container networking, and the
# install needs none. bootc's finalizing remounts the target read-only, which
# the running container's storage, on the same filesystem, keeps busy: this
# script trims and unmounts it after the container is gone instead.
podman run --rm --privileged --pid=host --network=none -v /var/lib/containers:/var/lib/containers \
  -v /var/tmp:/var/tmp -v /dev:/dev -v "${target}:/target" \
  --security-opt label=type:unconfined_t "${image}" \
  bootc install to-filesystem --root-mount-spec="" --skip-finalize /target

# podman is still letting go of its storage for a moment after the container
# exits.
for dir in /var/lib/containers /var/tmp; do
  for try in 1 2 3 4 5 6 7 8 9 10; do
    umount "${dir}" && break
    sleep 1
  done
done
umount "${storage}"
btrfs -q subvolume delete "${storage}"
fstrim "${target}/boot"
fstrim "${target}"
echo "## installed"
lsblk -o NAME,SIZE,TYPE,FSTYPE,PARTTYPENAME,LABEL "${disk}"
find "${target}/boot/EFI" -type f
umount -R "${target}"
cryptsetup close root
sync
poweroff -f
%end
EOF
}

install() {
  local mode="${1:?usage: run.sh install native|pre [IMAGE]}"
  local image="${2:-10.0.2.2:5050/kiln-sealed-spike:latest}"
  mkdir -p "${WORK}"
  [[ -s "${PASSPHRASE}" ]] || (umask 077 && openssl rand -hex 12 >"${PASSPHRASE}")
  installer_iso

  rm -rf "${WORK}/oemdrv"
  mkdir -p "${WORK}/oemdrv"
  "ks_${mode}" "${image}" >"${WORK}/oemdrv/ks.cfg"
  chmod 600 "${WORK}/oemdrv/ks.cfg"
  KILN_TOOLS_VOLUMES="${WORK}" "${ROOT}/bin/kiln-tools" xorriso -as mkisofs -quiet -V OEMDRV \
    -o "${WORK}/oemdrv.iso" "${WORK}/oemdrv"
  qemu-img convert -O qcow2 "${WORK}/oemdrv.iso" "${WORK}/oemdrv.qcow2"

  "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
  "${ROOT}/bin/kiln-vm-x86" create --disk-size 64G >/dev/null
  "${ROOT}/bin/kiln-vm-x86" start --cdrom "${WORK}/installer.iso" --extra-disk "${WORK}/oemdrv.qcow2" >/dev/null
  log "installing (${mode}); serial ${CACHE}/vm/${KILN_VM}/serial.log, installer ssh root@127.0.0.1:2222"
}

boot() {
  local creds=() f
  for f in "${CACHE}"/spike/creds/*; do
    [[ "${f##*/}" == cryptsetup.passphrase ]] || creds+=(--credential "${f##*/}=${f}")
  done
  "${ROOT}/bin/kiln-vm-x86" stop >/dev/null 2>&1 || true
  "${ROOT}/bin/kiln-vm-x86" start "${creds[@]}" >/dev/null
  log "booting from the installed disk"
}

case "${1:-}" in
  install) shift; install "$@" ;;
  boot) boot ;;
  *) die "usage: run.sh install native|pre [IMAGE] | boot" ;;
esac
