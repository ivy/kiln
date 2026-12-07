# Unattended install of the kiln image as a Parallels guest. bin/kiln-iso puts
# this file, with its placeholders filled, on a volume labelled OEMDRV beside
# an OCI layout of the image; Anaconda reads ks.cfg from an OEMDRV volume
# without being asked. The laptop's install is install/kiln.ks.
text
lang en_US.UTF-8
keyboard us
timezone Etc/UTC --utc
network --bootproto=dhcp --device=link --activate --hostname=kiln

zerombr
clearpart --all --initlabel --disklabel=gpt
autopart --type=btrfs --noswap
# The serial console bin/kiln-vm attaches is ttyS0 or ttyAMA0 depending on
# the UART Parallels presents; a console= for a missing device is ignored,
# and tty0, last, stays the console the screen shows.
bootloader --timeout=1 --append="console=ttyS0,115200 console=ttyAMA0,115200 console=tty0"

rootpw --lock
user --name=ivy --groups=wheel --iscrypted --password=__PASSWORD_HASH__
__SSHKEYS__
services --enabled=sshd

# The OEMDRV volume is read for ks.cfg and then let go; the image beside it is
# mounted again for the payload.
%pre --erroronfail
mkdir --parents /run/kiln
mount -o ro LABEL=OEMDRV /run/kiln
%end

ostreecontainer --url=/run/kiln/kiln --transport=oci --no-signature-verification

# Anaconda writes the root filesystem into fstab, and systemd-remount-fs then
# fails every boot trying to apply btrfs options to the composefs root. The
# root is mounted from the kernel command line; fstab has no business with it.
%post --erroronfail
sed --in-place --regexp-extended '/^\S+\s+\/\s/d' /etc/fstab
%end

# A text-mode install writes multi-user.target as the default into /etc,
# overriding the image's graphical.target, and uwsm will not start the
# desktop on a system that is not headed for graphical.target.
%post --erroronfail
systemctl set-default graphical.target
%end

# This install is a guest on a host that is itself encrypted and locked, so
# SDDM logs straight in, with the drop-in Omarchy's own installer writes for
# an encrypted install, and the session does not lock when idle.
%post --erroronfail
install -d -m 0755 /etc/sddm.conf.d
printf '[Autologin]\nUser=ivy\nSession=omarchy.desktop\n' >/etc/sddm.conf.d/autologin.conf
chmod 0644 /etc/sddm.conf.d/autologin.conf
# Noctalia owns idle; the account's own config turns off kiln's idle lock and
# screen-off (/etc/xdg/noctalia/50-kiln.toml).
home="$(getent passwd ivy | cut -d: -f6)"
install -d -o ivy -g ivy "${home}/.config" "${home}/.config/noctalia"
printf '%s\n' '[idle.behavior.lock]' 'enabled = false' '' '[idle.behavior.screen-off]' 'enabled = false' \
  | install -o ivy -g ivy -m 0644 /dev/stdin "${home}/.config/noctalia/90-stay-awake.toml"
%end

# sshd is on for the Mac to manage the guest, so the guest's firewall opens
# it the way Omarchy's own sshd setup (omarchy-setup-security-sshd) does,
# right after Omarchy's policy is applied at first boot.
%post --erroronfail
install -d -m 0755 /etc/systemd/system/kiln-omarchy-firewall.service.d
cat >/etc/systemd/system/kiln-omarchy-firewall.service.d/vm-sshd.conf <<'EOF'
[Service]
ExecStartPost=/usr/sbin/ufw limit 22/tcp comment omarchy-sshd
EOF
chmod 0644 /etc/systemd/system/kiln-omarchy-firewall.service.d/vm-sshd.conf
%end

# The guest's only network peer is the Mac, which advertises itself by name
# over mDNS; a guest meant to be isolated from its host does not listen. avahi
# itself stays, as Omarchy has it, for the day this install runs on a LAN.
%post --erroronfail
sed --in-place --regexp-extended 's/^#?deny-interfaces=.*/deny-interfaces=enp0s5/' /etc/avahi/avahi-daemon.conf
grep --quiet '^deny-interfaces=enp0s5$' /etc/avahi/avahi-daemon.conf
%end

# The virtual sound card's input is the Mac's microphone, and Parallels has no
# way to detach it on the host side (docs/upstream-issues.md), so the guest
# refuses to capture: WirePlumber never creates the input node, and nothing in
# the guest can record. Playback is untouched.
%post --erroronfail
install -d -m 0755 /etc/wireplumber/wireplumber.conf.d
cat >/etc/wireplumber/wireplumber.conf.d/kiln-no-capture.conf <<'EOF'
monitor.alsa.rules = [
  {
    matches = [ { node.name = "~alsa_input.*" } ]
    actions = { update-props = { node.disabled = true } }
  }
]
EOF
chmod 0644 /etc/wireplumber/wireplumber.conf.d/kiln-no-capture.conf
%end

reboot --eject
