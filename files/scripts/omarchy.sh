#!/usr/bin/env bash
# Install Omarchy into the image the way its own Arch packages do: the
# package() functions of omarchy and omarchy-settings, and the settings
# package's post_install scriptlet, from omacom/omarchy-pkgs at the 4.0.4
# release (5fe23673), which pins the same Omarchy commit as below.
#
# Departures, each because Fedora Atomic differs; docs/differences-from-omarchy.md
# carries the full list:
# - the session entry goes to /usr/share/wayland-sessions, since /usr/local is
#   /var/usrlocal on Atomic and not part of the image;
# - /etc/os-release stays Fedora's: rpm-ostree, dnf and bootc read ID=fedora;
# - /etc/nsswitch.conf stays authselect's: Fedora generates it;
# - pacman hooks, the Snapper template and the Limine template are not
#   installed: there is no pacman, Snapper or Limine on Fedora Atomic.
#
# kiln's own changes to Omarchy are patches in omarchy-patches/, applied to the
# checkout before anything is installed; a patch that no longer applies fails
# the build.
set -euo pipefail

readonly OMARCHY_REPO="https://github.com/basecamp/omarchy"
# renovate: datasource=github-tags depName=basecamp/omarchy
readonly OMARCHY_REF="c668141e9c42b13c80c9ca4ea108e11708c5e8a5" # v4.0.4
CARCH="$(uname -m)"
readonly CARCH
src="$(mktemp --directory)"
readonly src
PATCHES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/omarchy-patches"
readonly PATCHES

fetch() {
  git init --quiet "${src}"
  git -C "${src}" fetch --quiet --depth 1 "${OMARCHY_REPO}" "${OMARCHY_REF}"
  git -C "${src}" checkout --quiet FETCH_HEAD
  rm -rf "${src}/.git"
}

patch_omarchy() {
  local patch
  for patch in "${PATCHES}"/*.patch; do
    [[ -f ${patch} ]] || continue
    git -C "${src}" apply --verbose "${patch}"
  done
}

# The owner's dotfiles bring the shell, terminal, multiplexer, editor and
# command-line tools (docs/adrs/0004-dotfiles-own-the-developer-environment.md),
# so Omarchy's configuration for them is taken out of the checkout, and a path
# that is gone fails the build. foot stays, as the terminal the desktop's own
# TUIs run in, and so does env-bootstrap, which sets the session's environment.
drop_developer_environment() {
  local path
  for path in config/{alacritty,ghostty,git,herdr,kitty,lazygit,opencode,starship.toml,tmux} \
    bin/omarchy-refresh-{herdr,tmux} \
    default/bashrc default/bash/{aliases,completions,envs,fns,functions,init,inputrc,rc,shell}; do
    rm -r "${src:?}/${path}"
  done
}

# pkgbuilds/omarchy/PKGBUILD, package()
package_omarchy() {
  local bin base migration
  install -d /usr/bin /usr/share/omarchy/bin
  for bin in bin/*; do
    [[ -f ${bin} ]] || continue
    base="$(basename "${bin}")"
    # kiln's file manager is Luciole, which kiln's bindings launch (ADR 0003).
    [[ ${base} != omarchy-launch-nautilus && ${base} != omarchy-launch-nautilus-cwd ]] || continue
    install -Dm755 "${bin}" "/usr/bin/${base}"
    ln -sfn "/usr/bin/${base}" "/usr/share/omarchy/bin/${base}"
  done

  cp -a install themes migrations shell /usr/share/omarchy/
  install -d /etc/skel/.local/state/omarchy/migrations
  for migration in migrations/*.sh; do
    touch "/etc/skel/.local/state/omarchy/migrations/$(basename "${migration}")"
  done
  install -Dm644 version /usr/share/omarchy/version
}

# pkgbuilds/omarchy-settings/PKGBUILD, package()
package_settings() {
  local unit icon icon_name icon_id

  install -d /etc/skel/.config /usr/share/omarchy/config
  cp -a config/. /etc/skel/.config/
  cp -a config/. /usr/share/omarchy/config/
  install -Dm644 etc/fastfetch/config.jsonc /etc/fastfetch/config.jsonc
  if [[ ${CARCH} == aarch64 ]]; then
    rm -f /etc/skel/.config/autostart/limine-snapper-notify.desktop \
      /usr/share/omarchy/config/autostart/limine-snapper-notify.desktop
  fi

  install -Dm644 default/uwsm/env.d/10-omarchy /usr/share/uwsm/env.d/10-omarchy
  install -Dm644 default/environment.d/10-omarchy-fcitx.conf /usr/lib/environment.d/10-omarchy-fcitx.conf
  install -Dm644 default/fontconfig/conf.avail/50-omarchy.conf /usr/share/fontconfig/conf.avail/50-omarchy.conf
  install -d /etc/fonts/conf.d
  ln -sfn /usr/share/fontconfig/conf.avail/50-omarchy.conf /etc/fonts/conf.d/50-omarchy.conf
  install -Dm644 default/xdg-terminal-exec/hyprland-xdg-terminals.list /usr/share/xdg-terminal-exec/hyprland-xdg-terminals.list
  # Not Omarchy's default/applications/mimeapps.list: kiln's own is in
  # files/system/usr/share/applications/mimeapps.list (ADR 0003).
  for unit in bt-agent omarchy-sleep-lock omarchy-recover-internal-monitor omarchy-migrate-notify \
    omarchy-tailscale-receive omarchy-fcitx5 omarchy-crash-watch; do
    install -Dm644 "default/systemd/user/${unit}.service" "/usr/lib/systemd/user/${unit}.service"
  done
  ln -sfn omarchy-migrate-notify.service /usr/lib/systemd/user/omarchy-update-user-notify.service
  if [[ ${CARCH} == x86_64 ]]; then
    install -Dm644 default/systemd/user/app.slice.d/10-oomd.conf /usr/lib/systemd/user/app.slice.d/10-oomd.conf
    install -Dm644 default/systemd/zram-generator.conf.d/90-omarchy.conf /usr/lib/systemd/zram-generator.conf.d/90-omarchy.conf
  fi
  if [[ -f default/systemd/system/plocate-updatedb.service.d/10-omarchy.conf ]]; then
    install -Dm644 default/systemd/system/plocate-updatedb.service.d/10-omarchy.conf \
      /usr/lib/systemd/system/plocate-updatedb.service.d/10-omarchy.conf
  fi

  install -d /usr/share/omarchy/applications
  cp -a applications/. /usr/share/omarchy/applications/
  rm -rf /usr/share/omarchy/applications/icons

  # The /etc tree, minus the boot stack Fedora does not have and the files the
  # settings package stages as etc-overrides.
  install -d /etc/omarchy-staging
  cp -a etc/. /etc/omarchy-staging/
  rm -rf /etc/omarchy-staging/limine-entry-tool.d /etc/omarchy-staging/mkinitcpio.conf.d
  # kiln has no Docker (docs/differences-from-omarchy.md).
  rm -rf /etc/omarchy-staging/docker /etc/omarchy-staging/systemd/system/docker.service.d
  rm -f /etc/omarchy-staging/systemd/resolved.conf.d/20-docker-dns.conf
  if [[ ${CARCH} == aarch64 ]]; then
    rm -rf /etc/omarchy-staging/systemd/oomd.conf.d
    rm -f /etc/omarchy-staging/systemd/zram-generator.conf /etc/omarchy-staging/tmpfiles.d/omarchy-zswap.conf
    cat >/etc/omarchy-staging/sysctl.d/99-omarchy-sysctl.conf <<'EOF'
# Solve common flakiness with SSH (MTU discovery on flaky links).
net.ipv4.tcp_mtu_probing=1
EOF
    rm -f /etc/omarchy-staging/modprobe.d/omarchy-usb-autosuspend.conf
  fi
  install -d /usr/share/omarchy/etc-overrides
  mv /etc/omarchy-staging/security/faillock.conf /usr/share/omarchy/etc-overrides/security-faillock.conf
  mv /etc/omarchy-staging/nsswitch.conf /usr/share/omarchy/etc-overrides/nsswitch.conf
  mv /etc/omarchy-staging/cups/cups-browsed.conf /usr/share/omarchy/etc-overrides/cups-cups-browsed.conf
  if [[ -f /etc/omarchy-staging/cups/cups-files.conf ]]; then
    mv /etc/omarchy-staging/cups/cups-files.conf /usr/share/omarchy/etc-overrides/cups-cups-files.conf
  fi
  mv /etc/omarchy-staging/plymouth/plymouthd.conf /usr/share/omarchy/etc-overrides/plymouth-plymouthd.conf
  rmdir /etc/omarchy-staging/security /etc/omarchy-staging/cups /etc/omarchy-staging/plymouth 2>/dev/null || true
  cp -a /etc/omarchy-staging/. /etc/
  rm -rf /etc/omarchy-staging
  if [[ -d /etc/sudoers.d ]]; then
    chmod 0750 /etc/sudoers.d
    chmod 0440 /etc/sudoers.d/omarchy-*
  fi

  install -d /etc/skel/.local/share/applications
  cp applications/*.desktop /etc/skel/.local/share/applications/
  rm -f /etc/skel/.local/share/applications/Docker.desktop
  # Discord's own app takes the place of Omarchy's web app of the same name.
  if rpm -q --quiet discord; then
    rm /usr/share/omarchy/applications/Discord.desktop /etc/skel/.local/share/applications/Discord.desktop
  fi
  if compgen -G 'applications/hidden/*.desktop' >/dev/null; then
    cp applications/hidden/*.desktop /etc/skel/.local/share/applications/
  fi
  install -d /usr/share/icons/hicolor/256x256/apps /usr/share/icons/hicolor/48x48/apps
  for icon in applications/icons/*; do
    [[ -f ${icon} ]] || continue
    icon_name="$(basename "${icon}")"
    icon_id="$(printf '%s\n' "${icon_name%.*}" | tr '[:upper:]' '[:lower:]' | sed 's/[^[:alnum:]]\+/-/g; s/^-//; s/-$//')"
    case "${icon_name}" in
      *.svg) install -Dm644 "${icon}" "/usr/share/icons/hicolor/scalable/apps/${icon_id}.svg" ;;
      *)
        magick "${icon}" -thumbnail 256x256 -background transparent -gravity center -extent 256x256 \
          "PNG32:/usr/share/icons/hicolor/256x256/apps/${icon_id}.png"
        magick "${icon}" -thumbnail 48x48 -background transparent -gravity center -extent 48x48 \
          "PNG32:/usr/share/icons/hicolor/48x48/apps/${icon_id}.png"
        ;;
    esac
  done

  install -d /usr/share/omarchy/default
  cp -a default/. /usr/share/omarchy/default/
  rm -rf /usr/share/omarchy/default/limine /usr/share/omarchy/default/libalpm \
    /usr/share/omarchy/default/nautilus-python

  install -d -m 0755 /usr/share/sddm/themes
  cp -a default/sddm/omarchy /usr/share/sddm/themes/
  find /usr/share/sddm/themes/omarchy -type d -exec chmod 0755 {} +
  find /usr/share/sddm/themes/omarchy -type f -exec chmod 0644 {} +
  install -Dm644 default/sddm/hyprland.lua /usr/share/sddm/hyprland.lua
  install -Dm644 default/wayland-sessions/omarchy.desktop /usr/share/wayland-sessions/omarchy.desktop

  install -d -m 0755 /usr/share/plymouth/themes/omarchy
  cp -a default/plymouth/. /usr/share/plymouth/themes/omarchy/
  find /usr/share/plymouth/themes/omarchy -type d -exec chmod 0755 {} +
  find /usr/share/plymouth/themes/omarchy -type f -exec chmod 0644 {} +

  install -Dm644 default/fonts/omarchy/omarchy.ttf /usr/share/fonts/omarchy/omarchy.ttf
  install -Dm755 default/systemd/system-sleep/unmount-fuse /usr/lib/systemd/system-sleep/unmount-fuse

  install -Dm644 logo.txt /usr/share/omarchy/logo.txt
  install -Dm644 logo.svg /usr/share/omarchy/logo.svg
  install -Dm644 icon.txt /usr/share/omarchy/icon.txt
  install -Dm644 icon.png /usr/share/omarchy/icon.png
  install -Dm644 icon.png /usr/share/pixmaps/omarchy.png
  install -Dm644 icon.png /usr/share/icons/hicolor/256x256/apps/omarchy.png
  install -Dm644 logo.txt /etc/skel/.config/omarchy/branding/screensaver.txt
  install -Dm644 icon.txt /etc/skel/.config/omarchy/branding/about.txt
  install -Dm644 default/hypr/toggles/flags.lua /etc/skel/.local/state/omarchy/toggles/hypr/flags.lua
  # Not default/nautilus-python: kiln's file manager is Luciole (ADR 0003).
  install -Dm644 default/tensaku/state.toml /etc/skel/.local/state/tensaku/state.toml
}

# pkgbuilds/omarchy-settings/omarchy-settings.install, _etc_overrides_apply,
# minus os-release and nsswitch.conf (see the header).
apply_etc_overrides() {
  local o=/usr/share/omarchy/etc-overrides
  # Omarchy's cups-files.conf hard-codes Arch's cups IDs (User 209, Group 209),
  # which do not exist on Fedora; what it adds is cups-browsed in SystemGroup,
  # so Fedora's file gets that one change.
  if [[ -f /etc/cups/cups-files.conf && -f ${o}/cups-cups-files.conf ]]; then
    systemd-sysusers /etc/sysusers.d/omarchy-cups-browsed.conf
    grep --quiet '^SystemGroup .*cups-browsed' /etc/cups/cups-files.conf ||
      sed --in-place 's/^SystemGroup /SystemGroup cups-browsed /' /etc/cups/cups-files.conf
  fi
  install -d /etc/plymouth /etc/security
  install -m 0644 "${o}/security-faillock.conf" /etc/security/faillock.conf
  if [[ -f /etc/cups/cups-browsed.conf ]]; then
    install -m 0644 "${o}/cups-cups-browsed.conf" /etc/cups/cups-browsed.conf
  fi
  install -m 0644 "${o}/plymouth-plymouthd.conf" /etc/plymouth/plymouthd.conf
}

main() {
  # Omarchy reaches graphical.target by enabling SDDM; kiln has no display
  # manager yet, and uwsm will not start the session without it.
  systemctl set-default graphical.target
  fetch
  patch_omarchy
  drop_developer_environment
  cd "${src}"
  package_omarchy
  package_settings
  apply_etc_overrides
  rm -rf "${src}"
}

main "$@"
