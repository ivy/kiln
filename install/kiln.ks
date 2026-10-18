# Unattended install of the kiln image. bin/kiln-iso puts this file, with its
# placeholders filled, on a volume labelled OEMDRV beside an OCI layout of the
# image; Anaconda reads ks.cfg from an OEMDRV volume without being asked.
text
lang en_US.UTF-8
keyboard us
timezone America/Los_Angeles --utc
network --bootproto=dhcp --device=link --activate --hostname=kiln

zerombr
clearpart --all --initlabel --disklabel=gpt
autopart --type=btrfs --noswap
bootloader --timeout=1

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

# This install is a guest on a host that is itself encrypted and locked, so
# the guest neither asks for a login nor locks when idle. Masking hypridle
# drops omadora's screensaver, idle lock and screen-off together; locking by
# keybinding still works.
%post --erroronfail
install -d -m 0755 /etc/systemd/system/getty@tty1.service.d
cat >/etc/systemd/system/getty@tty1.service.d/kiln-autologin.conf <<'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin ivy --noclear %I $TERM
EOF
chmod 0644 /etc/systemd/system/getty@tty1.service.d/kiln-autologin.conf
systemctl --global mask hypridle.service
%end

reboot --eject
