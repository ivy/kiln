# shellcheck shell=sh
# A user's first interactive login sets up their omadora configuration, and a
# login on tty1 starts the desktop, as omadora's own `omadora` command would.
if [ -t 0 ] && [ "$(id -u)" -ge 1000 ]; then
  if [ ! -e "${HOME}/.local/state/kiln/user-setup.done" ]; then
    /usr/libexec/kiln/user-setup 2>&1 | tee "${HOME}/kiln-user-setup.log"
  fi
  if [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] && uwsm check may-start -q; then
    exec uwsm start hyprland.desktop
  fi
fi
