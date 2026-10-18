#!/usr/bin/env bash
# Omarchy's two font packages, installed the way their PKGBUILDs install them
# (omacom/omarchy-pkgs at the 4.0.4 release, 5fe23673), until kiln packages
# them as RPMs (kiln#30). Every download is checked against the checksum the
# PKGBUILD pins.
set -euo pipefail

readonly NERD_VERSION="3.5.1"
readonly NERD_SHA256="fab782a66f7d3019da64f6572db9fc5d3a4bcb19f9fa13e2d8a62e3693d6396e"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly HERE
work="$(mktemp --directory)"
readonly work

# ttf-jetbrains-mono-nerd-basic
jetbrains_mono_nerd() {
  local font
  curl --fail --location --silent --show-error --retry 3 --output "${work}/JetBrainsMono.zip" \
    "https://github.com/ryanoasis/nerd-fonts/releases/download/v${NERD_VERSION}/JetBrainsMono.zip"
  echo "${NERD_SHA256}  ${work}/JetBrainsMono.zip" | sha256sum --check --strict --quiet
  unzip -q -o "${work}/JetBrainsMono.zip" -d "${work}/nerd"
  for font in Regular Bold Italic BoldItalic; do
    install -Dm644 "${work}/nerd/JetBrainsMonoNerdFont-${font}.ttf" "/usr/share/fonts/TTF/JetBrainsMonoNerdFont-${font}.ttf"
  done
  install -Dm644 "${work}/nerd/OFL.txt" /usr/share/licenses/ttf-jetbrains-mono-nerd-basic/OFL.txt
}

# ttf-ia-writer
ia_writer() {
  local sum url name
  install -d "${work}/ia"
  while read -r sum url; do
    name="$(basename "${url//%20/ }")"
    curl --fail --location --silent --show-error --retry 3 --output "${work}/ia/${name}" "${url}"
    echo "${sum}  ${work}/ia/${name}" | sha512sum --check --strict --quiet
  done <"${HERE}/ia-writer-fonts.sha512"
  install -m644 -D -t /usr/share/fonts/ttf-ia-writer "${work}"/ia/*.ttf
}

main() {
  jetbrains_mono_nerd
  ia_writer
  fc-cache --force
  rm -rf "${work}"
}

main "$@"
