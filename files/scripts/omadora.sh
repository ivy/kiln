#!/usr/bin/env bash
# The system half of omadora's installer, run once at image build. The user
# half is /usr/libexec/kiln/user-setup, run at each user's first login.
set -euo pipefail

readonly OMADORA_REPO="https://github.com/elpritchos/omadora"
readonly OMADORA_REF="069da82277d3e71de35e52b814ed2cf5e3a768e9"
readonly OMADORA_PATH="/usr/share/omadora"
readonly NERD_FONTS_VERSION="v3.4.0"

fetch_omadora() {
  git init --quiet "${OMADORA_PATH}"
  git -C "${OMADORA_PATH}" fetch --quiet --depth 1 "${OMADORA_REPO}" "${OMADORA_REF}"
  git -C "${OMADORA_PATH}" checkout --quiet FETCH_HEAD
  rm -rf "${OMADORA_PATH}/.git"
}

# install/login/selinux.sh
install_keyring_policy() {
  local name="local_omadora_gnome_keyring" build
  build="$(mktemp --directory)"
  install --mode 0644 "${OMADORA_PATH}/install/login/selinux/${name}.te" "${build}/"
  make --directory "${build}" --file /usr/share/selinux/devel/Makefile "${name}.pp"
  semodule -X 300 -i "${build}/${name}.pp"
  rm -rf "${build}"
}

# install/login/login-keyring.sh, the system part
select_authselect_profile() {
  local dir="/etc/authselect/custom/omadora"
  authselect create-profile omadora --base-on local --symlink-meta
  printf '\n%s\n' 'auth        optional                   pam_gnome_keyring.so only_if=login                   {include if "with-pam-gnome-keyring"}' >>"${dir}/postlogin"
  authselect select custom/omadora with-silent-lastlog with-mdns4 with-pam-gnome-keyring --force
}

# install/config/theme.sh, the system part
link_nautilus_icons() {
  local action
  for action in go-previous go-next; do
    ln --symbolic --no-dereference --force \
      "/usr/share/icons/Adwaita/symbolic/actions/${action}-symbolic.svg" \
      "/usr/share/icons/Yaru/scalable/actions/${action}-symbolic.svg"
  done
  gtk-update-icon-cache /usr/share/icons/Yaru
}

# install/config/gpg.sh
install_dirmngr_config() {
  install -D --mode 0644 "${OMADORA_PATH}/default/gpg/dirmngr.conf" /etc/gnupg/dirmngr.conf
}

# install/packaging/fonts.sh, system-wide and pinned
install_nerd_fonts() {
  local font tmp
  tmp="$(mktemp --directory)"
  for font in JetBrainsMono CascadiaCode FiraCode; do
    curl --fail --location --silent --show-error --retry 3 \
      --output "${tmp}/${font}.zip" \
      "https://github.com/ryanoasis/nerd-fonts/releases/download/${NERD_FONTS_VERSION}/${font}.zip"
    mkdir --parents "/usr/share/fonts/nerd-fonts/${font}"
    unzip -j -o -q "${tmp}/${font}.zip" '*.ttf' -d "/usr/share/fonts/nerd-fonts/${font}" || true
    unzip -j -o -q "${tmp}/${font}.zip" '*.otf' -d "/usr/share/fonts/nerd-fonts/${font}" || true
  done
  rm -rf "${tmp}"
  fc-cache --force
}

main() {
  # install/login/systemd.sh. There is no display manager, but uwsm will not
  # start a compositor until the system has reached graphical.target.
  systemctl set-default graphical.target
  fetch_omadora
  install_keyring_policy
  select_authselect_profile
  link_nautilus_icons
  install_dirmngr_config
  install_nerd_fonts
  rm -rf /etc/NetworkManager
}

main "$@"
