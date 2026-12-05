#!/usr/bin/env bash
# The root-side half of Omarchy's install (bin/omarchy-apply-system at v4.0.4:
# install/config, install/hardware, install/login), applied at image build,
# since an Atomic host has no installer run. Services are enabled by the
# recipe's systemd module, mirroring install/config/enable-services.sh.
#
# Departures, recorded in docs/differences-from-omarchy.md:
# - PAM is Fedora's authselect, not sed on system-auth: a profile with
#   faillock (Omarchy's /etc/security/faillock.conf sets the limits) and mdns4;
# - ufw's policy and ufw-docker's rules are applied at first boot by
#   kiln-omarchy-firewall.service, since ufw cannot run in an image build;
# - snapper, limine, pacman and kernel-modules-hook steps do not exist here;
# - hardware steps that install packages on detection are left to a
#   hardware-specific image.
set -euo pipefail

# install/config/theme-system.sh
theme_system() {
  mkdir -p /usr/share/icons/Yaru/scalable/actions
  ln -snf /usr/share/icons/Adwaita/symbolic/actions/go-previous-symbolic.svg \
    /usr/share/icons/Yaru/scalable/actions/go-previous-symbolic.svg
  ln -snf /usr/share/icons/Adwaita/symbolic/actions/go-next-symbolic.svg \
    /usr/share/icons/Yaru/scalable/actions/go-next-symbolic.svg
  gtk-update-icon-cache /usr/share/icons/Yaru &>/dev/null || true
  mkdir -p /usr/lib/chromium
  echo '{"distribution":{"require_eula":false},"browser":{"theme":{"color_scheme":0,"color_scheme2":0}}}' \
    >/usr/lib/chromium/initial_preferences
}

# install/config/browser-policy.sh, for Chromium
browser_policy() {
  install -d -m 0755 -o root -g root /etc/chromium /etc/chromium/policies /etc/chromium/policies/managed
}

# install/config/increase-lockout-limit.sh and the nsswitch.conf override,
# the Fedora way.
pam() {
  authselect select local with-faillock with-silent-lastlog with-mdns4 --force --nobackup
}

# install/config/lockscreen-pam.sh. omarchy-apply-lock writes PAM services
# that include Arch's system-local-login, and Omarchy reruns it at runtime
# (fingerprint enrolment), so Fedora gets a system-local-login that
# delegates to system-auth rather than a patched copy of Omarchy's file.
lockscreen_pam() {
  cat >/etc/pam.d/system-local-login <<'EOF'
#%PAM-1.0
# Arch's local-login stack, which Omarchy's PAM services include; on Fedora
# it is system-auth.
auth      include   system-auth
account   include   system-auth
password  include   system-auth
session   include   system-auth
EOF
  chmod 0644 /etc/pam.d/system-local-login
  omarchy-apply-lock
}

# install/config/ssh-command-path.sh
ssh_command_path() {
  grep --quiet 'mise/shims' /etc/security/pam_env.conf 2>/dev/null ||
    printf '%s\n' 'PATH DEFAULT=/usr/local/sbin:/usr/local/bin:/usr/bin:/usr/sbin:@{HOME}/.local/share/mise/shims:@{HOME}/.local/bin' \
      >>/etc/security/pam_env.conf
}

# install/config/ssh-keepalive.sh
ssh_keepalive() {
  install -d -m 755 /etc/ssh/ssh_config.d
  cat >/etc/ssh/ssh_config.d/20-omarchy-keepalive.conf <<'EOF'
Host *
  ServerAliveInterval 15
  ServerAliveCountMax 3
  ConnectTimeout 10
EOF
  chmod 644 /etc/ssh/ssh_config.d/20-omarchy-keepalive.conf
}

# install/config/firewall.sh. ufw's rules can only be written on a running
# system (kiln-omarchy-firewall.service does it at first boot); here ufw is
# switched on. The recipe installs iptables-nft, so ufw drives nftables.
firewall() {
  local rules
  sed --in-place 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
  # Fedora's ufw templates come with SSH and mDNS allowed; upstream ufw's, and
  # so Omarchy's, start with no rules. /var/lib/ufw is seeded from these copies
  # (tmpfiles.d/kiln-ufw.conf).
  install -d /usr/share/kiln/ufw
  for rules in user.rules user6.rules; do
    sed '/^### RULES ###$/,/^### END RULES ###$/{//!d}' "/usr/share/ufw/iptables/${rules}" >"/usr/share/kiln/ufw/${rules}"
  done
  # The package's own copies, with Fedora's rules in them, would reach the
  # disk at install, since an image's /var is copied once then, and tmpfiles'
  # C never overwrites.
  rm -rf /var/lib/ufw
}

# install/login/sddm.sh
sddm_pam() {
  if [[ -f /etc/pam.d/sddm ]]; then
    sed --in-place '/-auth.*pam_gnome_keyring\.so/d; /-password.*pam_gnome_keyring\.so/d' /etc/pam.d/sddm
  fi
}

# Omarchy launches, and defaults to, Arch's chromium and chromium.desktop;
# Fedora's are chromium-browser and chromium-browser.desktop. /usr/bin/chromium
# is kiln's Arch-style launcher; the desktop entry takes Omarchy's name.
chromium() {
  local fedora=/usr/share/applications/chromium-browser.desktop
  if [[ -f ${fedora} ]]; then
    sed 's#^Exec=/usr/bin/chromium-browser#Exec=/usr/bin/chromium#; s#^Exec=chromium-browser#Exec=chromium#' \
      "${fedora}" >/usr/share/applications/chromium.desktop
    rm -f "${fedora}"
    update-desktop-database /usr/share/applications
  fi
}

# install/hardware/fix-fkeys.sh
fkeys() {
  install -d /etc/modprobe.d
  echo "options hid_apple fnmode=2" >/etc/modprobe.d/hid_apple.conf
}

main() {
  theme_system
  browser_policy
  pam
  lockscreen_pam
  ssh_command_path
  ssh_keepalive
  firewall
  sddm_pam
  chromium
  fkeys
}

main "$@"
