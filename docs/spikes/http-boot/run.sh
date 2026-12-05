#!/usr/bin/env bash
# UEFI HTTP boot of Fedora 45's installer in kiln's Secure Boot VM, from an
# HTTP server on the build host.
#
#   docs/spikes/http-boot/run.sh serve
#   docs/spikes/http-boot/run.sh boot dhcp|uri|iso
#   docs/spikes/http-boot/run.sh dnsmasq [no-vendor-class]
#   docs/spikes/http-boot/run.sh stop
#
# serve extracts Fedora's netinstall ISO (checked against its signed
# CHECKSUM beforehand) into ~/.cache/kiln/spike/http-boot/srv/f45, replaces
# its GRUB menu with one that loads the kernel, initrd, stage2 and Kickstart
# over HTTP, and serves srv on 127.0.0.1:8088, which guests reach as
# 10.0.2.2:8088. boot starts the VM, Secure Boot enforced, three ways:
#   dhcp  qemu's DHCP server hands out the shim's URL as the boot file
#   uri   the shim's URL is written into the firmware as the next boot, as
#         typing it into firmware setup would
#   iso   the firmware is pointed at the whole ISO, which it loads into a RAM
#         disk and boots from
# dnsmasq tries the gateway's way instead: a private network in a user and
# network namespace, a tap the VM sits on, dnsmasq serving DHCP with the
# options in dnsmasq.conf, and the HTTP server, all inside it, on
# 192.0.2.0/24 (a documentation range). no-vendor-class leaves out the
# option that answers the firmware's HTTPClient vendor class in kind.
# The installer runs sshd for root with ~/.cache/kiln/vm-ssh-key on
# 127.0.0.1:2222, and its Kickstart only proves it was fetched.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
readonly HERE ROOT
readonly CACHE="${HOME}/.cache/kiln"
readonly WORK="${CACHE}/spike/http-boot"
readonly ISO="${CACHE}/images/Fedora-Everything-netinst-x86_64-45-1.4.iso"
readonly PORT=8088
export KILN_VM=kiln-httpboot

log() { echo "run.sh: $*" >&2; }
die() { log "$*"; exit 1; }

serve() {
  local tree="${WORK}/srv/f45"
  if [[ ! -d "${tree}/images" ]]; then
    [[ -s "${ISO}" ]] || die "no ${ISO}"
    mkdir -p "${WORK}/srv"
    KILN_TOOLS_VOLUMES="${WORK} $(dirname "${ISO}")" "${ROOT}/bin/kiln-tools" \
      xorriso -osirrox on -indev "${ISO}" -extract / "${tree}" 2>/dev/null
    chmod -R u+w "${tree}"
    cp "${tree}/EFI/BOOT/grub.cfg" "${tree}/EFI/BOOT/grub.cfg.iso"
  fi
  ln -sf "${ISO}" "${WORK}/srv/netinst.iso"
  write_menu 10.0.2.2

  stop_server
  (cd "${WORK}/srv" && nohup python3 -m http.server --bind 127.0.0.1 "${PORT}" \
    >"${WORK}/http.log" 2>&1 & echo $! >"${WORK}/http.pid")
  log "serving ${WORK}/srv on 127.0.0.1:${PORT}; requests in ${WORK}/http.log"
}

# Writes the GRUB menu and Kickstart for a server the guest reaches at HOST.
write_menu() {
  local base="http://$1:${PORT}" tree="${WORK}/srv/f45"
  # Booted over HTTP, GRUB's root is the HTTP server the shim came from, so
  # paths are the server's. stage2 and the Kickstart are fetched by the
  # installer itself, by URL.
  cat >"${tree}/EFI/BOOT/grub.cfg" <<EOF
set default="0"
set timeout=1
menuentry 'Install Fedora 45 over HTTP' --class fedora --class gnu-linux --class gnu --class os {
	linux /f45/images/pxeboot/vmlinuz inst.stage2=${base}/f45 inst.ks=${base}/ks.cfg inst.text inst.sshd console=tty0 console=ttyS0,115200
	initrd /f45/images/pxeboot/initrd.img
}
EOF
  cat >"${WORK}/srv/ks.cfg" <<EOF
text
sshpw --username=root --sshkey "$(cat "${CACHE}/vm-ssh-key.pub")"
%pre
echo "kiln http-boot spike: Kickstart fetched over HTTP" >/dev/ttyS0
%end
EOF
}

stop_server() {
  [[ -f "${WORK}/http.pid" ]] && kill "$(cat "${WORK}/http.pid")" 2>/dev/null || true
  rm -f "${WORK}/http.pid"
}

boot() {
  local how="${1:?usage: run.sh boot dhcp|uri|iso}" start=()
  case "${how}" in
    dhcp) start=(--http-boot "http://10.0.2.2:${PORT}/f45/EFI/BOOT/BOOTX64.EFI") ;;
    uri) start=(--boot-uri "http://10.0.2.2:${PORT}/f45/EFI/BOOT/BOOTX64.EFI") ;;
    iso) start=(--boot-uri "http://10.0.2.2:${PORT}/netinst.iso") ;;
    *) die "boot takes dhcp, uri or iso, not ${how}" ;;
  esac
  : >"${WORK}/http.log.mark"
  "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
  "${ROOT}/bin/kiln-vm-x86" create --disk-size 16G >/dev/null
  "${ROOT}/bin/kiln-vm-x86" start "${start[@]}" >/dev/null
  log "booting (${how}); serial ${CACHE}/vm/${KILN_VM}/serial.log"
}

# The options the gateway needs are the last three; the rest run dnsmasq
# unprivileged in the namespace and keep its state in WORK.
dnsmasq_conf() {
  local variant="$1"
  cat <<EOF
port=0
interface=tap0
bind-interfaces
user=root
group=root
pid-file=${WORK}/dnsmasq.pid
dhcp-leasefile=${WORK}/dnsmasq.leases
log-facility=${WORK}/dnsmasq.log
log-dhcp
dhcp-range=192.0.2.100,192.0.2.150,1h
dhcp-vendorclass=set:efi-http,HTTPClient
EOF
  [[ "${variant}" == no-vendor-class ]] || echo 'dhcp-option-force=tag:efi-http,option:vendor-class,HTTPClient'
  echo "dhcp-boot=tag:efi-http,http://192.0.2.1:${PORT}/f45/EFI/BOOT/BOOTX64.EFI"
}

private_network() {
  local variant="${1:-full}"
  stop_server
  "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null
  [[ -f "${WORK}/dnsmasq.pid" ]] && kill "$(cat "${WORK}/dnsmasq.pid")" 2>/dev/null || true
  rm -f "${WORK}/dnsmasq.leases" "${WORK}/dnsmasq.log"
  write_menu 192.0.2.1
  dnsmasq_conf "${variant}" >"${WORK}/dnsmasq.conf"
  "${ROOT}/bin/kiln-vm-x86" create --disk-size 16G >/dev/null
  # Everything started inside stays in the namespace, which lasts as long
  # as they do.
  unshare --user --map-root-user --map-auto --net "${HERE}/run.sh" _inside \
    </dev/null >"${WORK}/netns.log" 2>&1 || die "setting up the namespace failed: ${WORK}/netns.log"
  log "booting on the private network (${variant}); DHCP log ${WORK}/dnsmasq.log"
}

# Runs in the namespace: the tap, the HTTP server, dnsmasq, the VM.
inside() {
  set -x
  ip link set lo up
  ip tuntap add dev tap0 mode tap
  ip addr add 192.0.2.1/24 dev tap0
  ip link set tap0 up
  (cd "${WORK}/srv" && exec python3 -m http.server --bind 192.0.2.1 "${PORT}") >"${WORK}/http.log" 2>&1 &
  echo $! >"${WORK}/http.pid"
  dnsmasq --conf-file="${WORK}/dnsmasq.conf"
  "${ROOT}/bin/kiln-vm-x86" start --tap tap0
}

case "${1:-}" in
  serve) serve ;;
  boot) shift; boot "$@" ;;
  dnsmasq) shift; private_network "$@" ;;
  _inside) inside ;;
  stop)
    stop_server
    [[ -f "${WORK}/dnsmasq.pid" ]] && kill "$(cat "${WORK}/dnsmasq.pid")" 2>/dev/null || true
    "${ROOT}/bin/kiln-vm-x86" destroy >/dev/null ;;
  *) die "usage: run.sh serve | boot dhcp|uri|iso | dnsmasq [no-vendor-class] | stop" ;;
esac
