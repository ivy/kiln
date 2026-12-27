# Network install of kiln onto a workstation. bin/kiln-kickstart renders it,
# filling in the placeholders; the rendered file holds no secret.
#
# Fedora's installer only boots, brings up the network and reads this file.
# The %pre script does the install, as docs/spikes/installer.md worked out,
# because Anaconda can't install a sealed composefs image: it asks at the
# console for the target disk, the disk passphrase and the owner's password,
# lays the disk out as docs/reference/disk-layout.md says, pulls the image by
# digest under kiln's signature policy, runs the image's own bootc, writes the
# owner's account for first boot, and restarts into the installed system
# before Anaconda's own storage and payload steps run.
text
network --bootproto=dhcp --activate
rootpw --lock

%pre --interpreter=/usr/bin/bash --erroronfail
set -Eeuo pipefail

readonly OWNER='__OWNER__'
readonly IMAGE='__IMAGE__'
readonly TRACK='__TRACK__'
readonly BOOTSTRAP_KEY='__BOOTSTRAP_KEY__'
readonly BOOTSTRAP_EXPIRY='__BOOTSTRAP_EXPIRY__'
readonly FINISH='__FINISH__'
readonly REPO="${IMAGE%@*}"

# Anaconda's text interface has the first console. The questions get one of
# their own, which shows what is typed only where the operator sees it.
readonly TTY='__TTY__'
exec <"/dev/${TTY}" >"/dev/${TTY}" 2>&1
[[ ${TTY} =~ ^tty([0-9]+)$ ]] && chvt "${BASH_REMATCH[1]}"

fail() { echo; echo "kiln: $*"; echo "Press Enter to stop."; read -r _; exit 1; }
# The installer has no clear(1).
clear() { printf '\033[H\033[2J'; }
trap 'fail "the install stopped at line ${LINENO}"' ERR

# The image's rule for its own repository (files/system/etc/containers), in
# force before the pull, with everything else refused: the image is accepted
# only with a sigstore signature from kiln's key.
mkdir -p /etc/kiln /etc/containers/registries.d
cat >/etc/kiln/image.pub <<'KEY'
__IMAGE_PUBKEY__
KEY
cat >/etc/containers/policy.json <<EOF
{
  "default": [{"type": "reject"}],
  "transports": {
    "docker": {
      "${REPO}": [{"type": "sigstoreSigned", "keyPaths": ["/etc/kiln/image.pub"], "signedIdentity": {"type": "matchRepository"}}]
    },
    "containers-storage": {"": [{"type": "insecureAcceptAnything"}]}
  }
}
EOF
printf 'docker:\n  %s:\n    use-sigstore-attachments: true\n' "${REPO}" >/etc/containers/registries.d/kiln.yaml
__REGISTRY_CONF__

clear
echo "kiln: install ${IMAGE}"
echo "      for ${OWNER}, tracking ${TRACK}"
echo

# The installed system boots only on firmware whose db holds kiln's db
# certificate (docs/reference/crypto-inventory.md). With the keys cleared in
# firmware setup, there is no PK, and this enrolls kiln's db, KEK and PK, which
# keep Microsoft's certificates, from bin/kiln-keys' signed updates; writing
# the PK ends setup mode. Firmware that still has its own PK and no kiln
# certificate is refused here, before anything is erased.
readonly EFIVARS=/sys/firmware/efi/efivars
readonly GLOBAL=8be4df61-93ca-11d2-aa0d-00e098032b8c
readonly SECURITY_DB=d719b2cb-3d3a-4596-a3bc-dad00e67656f
db_has_kiln() {
  python3 - "${EFIVARS}/db-${SECURITY_DB}" <<'PY'
import base64, struct, sys
pem = """__DB_CERT__"""
der = base64.b64decode("".join(l for l in pem.splitlines() if l and not l.startswith("-----")))
try:
    data = open(sys.argv[1], "rb").read()[4:]
except FileNotFoundError:
    sys.exit(1)
while len(data) >= 28:
    size, header, each = struct.unpack("<III", data[16:28])
    body = data[28 + header:size]
    if any(body[i + 16:i + each] == der for i in range(0, len(body), each)):
        sys.exit(0)
    data = data[size:]
sys.exit(1)
PY
}
# An authenticated update goes to efivarfs in one write: the attributes
# (non-volatile, boot and runtime access, time-based authenticated), then the
# signed update.
enroll() {
  local var="$1" guid="$2" auth="$3" file="${EFIVARS}/$1-$2" staged
  staged="$(mktemp)"
  { printf '\x27\x00\x00\x00'; base64 -d <<<"${auth}"; } >"${staged}"
  [[ -e ${file} ]] && chattr -i "${file}"
  cat "${staged}" >"${file}" || { report "stage=refused-${var}"; fail "the firmware refused kiln's ${var}"; }
  rm -f "${staged}"
}
[[ -d ${EFIVARS} ]] || fail "this machine didn't boot through UEFI"
# The firmware's Secure Boot state, for whoever serves the Kickstart: a
# request to report on the same server, which its access log records. Each
# variable is its value byte, or its size for the key lists, or "none".
efi_state() {
  local name file
  for name in SecureBoot SetupMode AuditMode DeployedMode PK KEK; do
    file="${EFIVARS}/${name}-${GLOBAL}"
    if [[ ! -e ${file} ]]; then printf '%s=none&' "${name}"
    elif [[ ${name} == PK || ${name} == KEK ]]; then printf '%s=%s&' "${name}" "$(stat -c %s "${file}")"
    else printf '%s=%s&' "${name}" "$(od -A n -t u1 -j 4 -N 1 "${file}" | tr -d ' ')"
    fi
  done
  for name in db dbx; do
    file="${EFIVARS}/${name}-${SECURITY_DB}"
    printf '%s=%s&' "${name}" "$([[ -e ${file} ]] && stat -c %s "${file}" || echo none)"
  done
  db_has_kiln && echo kiln=yes || echo kiln=no
}
report() {
  local ks
  ks="$(grep -o 'inst\.ks=http://[^ ]*' /proc/cmdline | cut -d= -f2-)" || return 0
  curl -s -m 5 -o /dev/null "${ks%/*}/report?$1&$(efi_state)" || true
}
report stage=start
if db_has_kiln; then
  echo "Secure Boot: the firmware trusts kiln's keys."
elif [[ ! -e ${EFIVARS}/PK-${GLOBAL} ]]; then
  echo "Secure Boot: the firmware has no keys; enrolling kiln's, with Microsoft's."
  enroll db "${SECURITY_DB}" '__DB_AUTH__'
  enroll KEK "${GLOBAL}" '__KEK_AUTH__'
  enroll PK "${GLOBAL}" '__PK_AUTH__'
  report stage=enrolled
  db_has_kiln || fail "kiln's db certificate isn't in the firmware's db after enrolling it"
  echo "Secure Boot: enrolled. It is enforced from the next boot."
elif [[ "$(od -A n -t u1 -j 4 -N 1 "${EFIVARS}/SecureBoot-${GLOBAL}" 2>/dev/null | tr -d ' ')" == 0 ]]; then
  # Secure Boot off: kiln boots unverified until its db certificate is
  # enrolled, from the running system (docs/how-to/install-on-bare-metal.md).
  echo "Secure Boot: off, and the firmware doesn't trust kiln's keys yet."
  echo "kiln will boot unverified until they are enrolled and Secure Boot is on."
else
  fail "Secure Boot has the factory keys, so kiln wouldn't boot. Nothing was changed.
In firmware setup, under Secure Boot > Expert Key Management, turn on Custom
Mode and delete all keys, or turn Secure Boot off, then boot this installer
again."
fi
echo

# The target disk. Typing its serial number is the confirmation: everything
# on it is erased.
disks=()
while read -r name type removable readonly; do
  [[ ${type} == disk && ${removable} == 0 && ${readonly} == 0 && ${name} != zram* ]] && disks+=("${name}")
done < <(lsblk --nodeps --noheadings --output NAME,TYPE,RM,RO)
((${#disks[@]})) || fail "no disk to install to"
lsblk --nodeps --output NAME,SIZE,MODEL,SERIAL "${disks[@]/#//dev/}"
echo
disk=""
while [[ -z ${disk} ]]; do
  read -r -p "Serial number of the disk to erase and install to: " serial
  [[ -n ${serial} ]] || continue
  for name in "${disks[@]}"; do
    [[ "$(lsblk --nodeps --noheadings --output SERIAL "/dev/${name}" | xargs)" == "${serial}" ]] && disk="/dev/${name}"
  done
  [[ -n ${disk} ]] || echo "No disk above has serial number ${serial}."
done
echo "Installing to ${disk}."
echo

# Asks twice, without echoing, until both agree and aren't empty.
ask_secret() {
  local prompt="$1" first second
  while :; do
    read -r -s -p "${prompt}: " first; echo >&2
    read -r -s -p "${prompt}, again: " second; echo >&2
    [[ -n ${first} && ${first} == "${second}" ]] && break
    echo "They differ, or are empty. Again." >&2
  done
  printf %s "${first}"
}
passphrase="$(ask_secret "Disk passphrase")"
echo
password="$(ask_secret "Password for ${OWNER}")"
hash="$(printf %s "${password}" | openssl passwd -6 -stdin)"
unset password
echo

part() { [[ ${disk} == *[0-9] ]] && echo "${disk}p$1" || echo "${disk}$1"; }

echo "Partitioning and encrypting ${disk}..."
sfdisk --quiet --wipe always --label gpt "${disk}" <<'PT'
size=4GiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name=EFI-SYSTEM
type=4F68BCE3-E8CD-4DB1-96E7-FBCAF984B709, name=root
PT
udevadm settle
mkfs.vfat -F 32 -n EFI-SYSTEM "$(part 1)" >/dev/null
printf %s "${passphrase}" | cryptsetup luksFormat --type luks2 --batch-mode \
  --cipher aes-xts-plain64 --key-size 512 --pbkdf argon2id --sector-size 4096 \
  --label root --key-file - "$(part 2)"
printf %s "${passphrase}" | cryptsetup open --allow-discards --persistent --key-file - "$(part 2)" root

echo "Installing ${IMAGE}..."
mkfs.btrfs -q -L root /dev/mapper/root
target=/mnt/kiln-target
storage="${target}/kiln-install"
mkdir -p "${target}"
mount -o compress=zstd:1 /dev/mapper/root "${target}"
btrfs -q subvolume create "${storage}"
mount -o subvol=kiln-install /dev/mapper/root "${storage}"
mkdir -p "${target}/boot"
mount "$(part 1)" "${target}/boot"

# The installer's root is in RAM, so the image is kept on the target disk, in
# a subvolume that bootc accepts because it is a mount point, and that is
# deleted afterwards. bootc inspects the image with the installer's own
# podman and stages blobs in /var/tmp.
mkdir -p /var/lib/containers "${storage}/containers" "${storage}/tmp"
mount --bind "${storage}/containers" /var/lib/containers
mount --bind "${storage}/tmp" /var/tmp
# Realtek USB adapters' receive offloads can pass corrupted segments up, which
# TLS then rejects ("bad record MAC"); with them off, the kernel's checksums
# drop the segment and TCP sends it again. A pull that fails anyway is tried
# again, and keeps the blobs it already has.
if command -v ethtool >/dev/null; then
  for dev in /sys/class/net/*; do
    [[ -e ${dev}/device ]] && ethtool -K "${dev##*/}" rx off gro off lro off 2>/dev/null || true
  done
fi
for attempt in 1 2 3 4 5; do
  podman pull --quiet "${IMAGE}" >/dev/null && break
  ((attempt < 5)) || fail "the image didn't download after ${attempt} tries"
  echo "The download failed; trying again (${attempt} of 5 failed)."
  report "stage=pull-retry-${attempt}"
  sleep 5
done
# podman's container networking fails in the installer and the install needs
# none. bootc's own finalizing would remount the target read-only under the
# container's storage, so this script trims and unmounts it instead.
podman run --rm --privileged --pid=host --network=none \
  -v /var/lib/containers:/var/lib/containers -v /var/tmp:/var/tmp -v /dev:/dev -v "${target}:/target" \
  --security-opt label=type:unconfined_t "${IMAGE}" \
  bootc install to-filesystem --root-mount-spec="" --target-imgref "${TRACK}" --skip-finalize /target

# A recovery key, while the passphrase is at hand. It waits on the encrypted
# disk, for root only, until the owner saves it from the desktop with
# kiln-recovery-key, which makes one itself if this fails.
kiln_state="${target}/state/os/default/var/lib/kiln"
mkdir -p "${kiln_state}"
printf %s "${passphrase}" | podman run --rm --interactive --privileged --network=none \
  -v /dev:/dev -v "${kiln_state}:/var/lib/kiln" --security-opt label=type:unconfined_t "${IMAGE}" \
  /usr/libexec/kiln/recovery-key prepare "$(part 2)" || echo "No recovery key was made; the desktop will offer to."
unset passphrase

# The firmware's boot entry for systemd-boot, first in the boot order. bootc
# writes none from its container, which has no EFI variables, and without one
# the firmware searches for the fallback loader, EFI/BOOT/BOOTX64.EFI, on every
# boot. That copy stays, for a firmware that loses the entry.
loader="$(cd "${target}/boot" && echo EFI/systemd/systemd-boot*.efi)"
[[ -f "${target}/boot/${loader}" ]] || fail "bootc put no systemd-boot on the EFI system partition"
efibootmgr | awk '/^Boot[0-9A-F]{4}/ && $2 == "Kiln" { print substr($1, 5, 4) }' |
  while read -r entry; do efibootmgr --quiet --delete-bootnum --bootnum "${entry}"; done
efibootmgr --quiet --create --disk "${disk}" --part 1 --label Kiln --loader "\\${loader//\//\\}"

# The owner's account, made at first boot by systemd-sysusers from the hash in
# the credential store, which systemd-tmpfiles then removes; the sysusers unit
# imports root's password credentials only, so a drop-in names the owner's. The home is a
# copy of /etc/skel, where Omarchy's user configuration is. SDDM logs the
# owner in at boot, because unlocking the disk already took the passphrase;
# the session locks when idle, before sleep, and on Super+Ctrl+L. After a
# logout, the greeter asks only for a password, for its last user. The build host's bootstrap key
# lets it in over SSH until the key expires, and the firewall lets SSH in
# from the LAN until the bootstrap closes it.
etc="$(echo "${target}"/state/deploy/*/etc)"
[[ -d ${etc} ]] || fail "no deployment under ${target}/state/deploy"

# The installed system verifies updates from the repository it follows with
# kiln's image key, as the image's trust-registry sets up a device for a
# private registry; the image's own policy names only ghcr.io/ivy/kiln. An
# install verified with another key, a test key, accepts that key too, and a
# plain-HTTP test registry stays reachable.
track_repo="${TRACK%@*}"
[[ ${track_repo##*/} == *:* ]] && track_repo="${track_repo%:*}"
if [[ ${track_repo} != ghcr.io/ivy/kiln ]]; then
  extra=()
  if ! podman run --rm --network=none "${IMAGE}" cat /usr/share/kiln/keys/image.pub | cmp -s - /etc/kiln/image.pub; then
    mkdir -p "${etc}/kiln/keys"
    cp /etc/kiln/image.pub "${etc}/kiln/keys/installer.pub"
    extra=(--key /etc/kiln/keys/installer.pub)
  fi
  podman run --rm --network=none --security-opt label=disable -v "${etc}:/target-etc" "${IMAGE}" \
    /usr/libexec/kiln/trust-registry --reject-others --etc /target-etc "${extra[@]}" "${track_repo}" >/dev/null ||
    fail "couldn't make the installed system trust ${track_repo}"
fi
if [[ -f /etc/containers/registries.conf.d/50-kiln-test.conf ]]; then
  mkdir -p "${etc}/containers/registries.conf.d"
  cp /etc/containers/registries.conf.d/50-kiln-test.conf "${etc}/containers/registries.conf.d/"
fi
# The installer has no install(1).
mkdir -p "${etc}/sysusers.d" "${etc}/tmpfiles.d" "${etc}/systemd/system/multi-user.target.wants" \
  "${etc}/systemd/system/systemd-sysusers.service.d"
mkdir -p -m 0700 "${etc}/credstore"
mkdir -p "${etc}/sddm.conf.d"
printf '[Autologin]\nUser=%s\nSession=omarchy.desktop\n' "${OWNER}" >"${etc}/sddm.conf.d/kiln-autologin.conf"
# UID and GID 1000, a person's. Left to sysusers, the UID would come from the
# system range, and tools that tell people from services by UID would take
# the owner for a service.
printf 'u %s 1000 - /var/home/%s /bin/bash\nm %s wheel\n' "${OWNER}" "${OWNER}" "${OWNER}" >"${etc}/sysusers.d/kiln-owner.conf"
(umask 077 && printf %s "${hash}" >"${etc}/credstore/passwd.hashed-password.${OWNER}")
printf '[Service]\nImportCredential=passwd.hashed-password.%s\n' "${OWNER}" \
  >"${etc}/systemd/system/systemd-sysusers.service.d/kiln-owner.conf"
unset hash
cat >"${etc}/tmpfiles.d/kiln-owner.conf" <<EOF
C /var/home/${OWNER} - - - - /etc/skel
Z /var/home/${OWNER} - ${OWNER} ${OWNER} -
z /var/home/${OWNER} 0700 ${OWNER} ${OWNER} -
d /var/home/${OWNER}/.ssh 0700 ${OWNER} ${OWNER} -
f /var/home/${OWNER}/.ssh/authorized_keys 0600 ${OWNER} ${OWNER} - expiry-time="${BOOTSTRAP_EXPIRY}" ${BOOTSTRAP_KEY}
f /var/lib/sddm/state.conf 0600 sddm sddm - [Last]\\nUser=${OWNER}\\n
r /etc/credstore/passwd.hashed-password.${OWNER}
EOF
cat >"${etc}/systemd/system/kiln-bootstrap-ssh.service" <<'EOF'
[Unit]
Description=Let SSH in from the LAN until kiln's bootstrap closes it
# Into the running firewall: ufw is enabled by then, and a rule added before
# ufw.service has loaded its chains can reach the live rules without its file.
After=ufw.service kiln-omarchy-firewall.service
Wants=ufw.service

[Service]
Type=oneshot
# The lock kiln's firewall units share: ufw rewrites its rules files whole,
# so two at once can lose a rule.
ExecStart=/usr/bin/flock /run/kiln-ufw.lock /usr/sbin/ufw allow 22/tcp comment kiln-bootstrap
Restart=on-failure
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF
ln -s ../kiln-bootstrap-ssh.service "${etc}/systemd/system/multi-user.target.wants/kiln-bootstrap-ssh.service"

# podman is still letting go of its storage for a moment after the container
# exits.
for dir in /var/lib/containers /var/tmp; do
  for _ in 1 2 3 4 5 6 7 8 9 10; do umount "${dir}" && break; sleep 1; done
done
umount "${storage}"
btrfs -q subvolume delete "${storage}"
fstrim "${target}/boot"
fstrim "${target}"
umount -R "${target}"
cryptsetup close root
sync
echo "kiln: installed; ${FINISH} follows."
sleep 3
"${FINISH}" -f
%end
