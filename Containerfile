# kiln's image: Fedora bootc with Omarchy v4.0.4's desktop. bin/kiln-build
# builds it.
#
# Each package kiln builds from a spec under packages/ has its own stage, so a
# change to one spec rebuilds only that package, and only its RPMs reach the
# image. The builder is the Fedora release the base image is, so the RPMs link
# against the libraries they will run with.

ARG BUILDER=quay.io/fedora/fedora@sha256:7adb6f28d5ec08d6a0c67e93c74709d27b80a4873e0589ff1f95d1c9457cf378
ARG BASE=quay.io/fedora/fedora-bootc@sha256:af8c13aa0d365ceb9bc82f0245da840e21efc9c95e9e809c572cf4bdc1d48cb4

FROM ${BUILDER} AS pkg-aether
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/aether /packages/aether
RUN /packages/rpmbuild aether /out

FROM ${BUILDER} AS pkg-cliamp
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/cliamp /packages/cliamp
RUN /packages/rpmbuild cliamp /out

FROM ${BUILDER} AS pkg-herdr
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/herdr /packages/herdr
RUN /packages/rpmbuild herdr /out

FROM ${BUILDER} AS pkg-hyprland-preview-share-picker
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/hyprland-preview-share-picker /packages/hyprland-preview-share-picker
RUN /packages/rpmbuild hyprland-preview-share-picker /out

FROM ${BUILDER} AS pkg-omacalc
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/omacalc /packages/omacalc
RUN /packages/rpmbuild omacalc /out

FROM ${BUILDER} AS pkg-omacut
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/omacut /packages/omacut
RUN /packages/rpmbuild omacut /out

FROM ${BUILDER} AS pkg-omarchy-nvim
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/omarchy-nvim /packages/omarchy-nvim
RUN /packages/rpmbuild omarchy-nvim /out

FROM ${BUILDER} AS pkg-omawrite
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/omawrite /packages/omawrite
RUN /packages/rpmbuild omawrite /out

FROM ${BUILDER} AS pkg-tensaku
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/tensaku /packages/tensaku
RUN /packages/rpmbuild tensaku /out

FROM ${BUILDER} AS pkg-tobi-try
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/tobi-try /packages/tobi-try
RUN /packages/rpmbuild tobi-try /out

FROM ${BUILDER} AS pkg-ttf-ia-writer
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/ttf-ia-writer /packages/ttf-ia-writer
RUN /packages/rpmbuild ttf-ia-writer /out

FROM ${BUILDER} AS pkg-ttf-jetbrains-mono-nerd-basic
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/ttf-jetbrains-mono-nerd-basic /packages/ttf-jetbrains-mono-nerd-basic
RUN /packages/rpmbuild ttf-jetbrains-mono-nerd-basic /out

FROM ${BUILDER} AS pkg-ttfx
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/ttfx /packages/ttfx
RUN /packages/rpmbuild ttfx /out

FROM ${BUILDER} AS pkg-tzupdate
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/tzupdate /packages/tzupdate
RUN /packages/rpmbuild tzupdate /out

FROM ${BUILDER} AS pkg-ufw-docker
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/ufw-docker /packages/ufw-docker
RUN /packages/rpmbuild ufw-docker /out

FROM ${BUILDER} AS pkg-usage
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/usage /packages/usage
RUN /packages/rpmbuild usage /out

# The build inputs the final stage reads but doesn't keep. Bound from a stage,
# not from the build context, so SELinux lets the build's containers read
# them without relabelling the checkout.
FROM scratch AS inputs
COPY image/packages.txt /packages.txt
COPY files/scripts/ /scripts/

FROM ${BASE}

# Fedora's, the COPRs' and Tailscale's packages, listed in image/packages.txt.
# The COPR and Tailscale repositories are removed again: the image is the unit
# of update, and nothing on the device installs from them. dnf's caches, logs
# and state, and what packages put in /run, go to tmpfs so no layer carries
# them.
RUN --mount=type=tmpfs,target=/run \
    --mount=type=bind,from=inputs,source=/packages.txt,target=/run/kiln-packages.txt \
    --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    dnf -y install dnf5-plugins \
    && for copr in lionheartp/Hyprland jdxcode/mise atim/starship atim/lazygit atim/lazydocker; do \
         dnf -y copr enable "${copr}" || exit 1; \
       done \
    && dnf -y config-manager addrepo --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo \
    && grep -v -e '^#' -e '^$' /run/kiln-packages.txt | xargs dnf -y install \
    && rm -f /etc/yum.repos.d/_copr:*.repo /etc/yum.repos.d/tailscale.repo

# Every package the stages built, in one transaction. Debug packages and
# SRPMs stay behind.
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    --mount=type=bind,from=pkg-aether,source=/out/RPMS,target=/run/kiln-rpms/aether \
    --mount=type=bind,from=pkg-cliamp,source=/out/RPMS,target=/run/kiln-rpms/cliamp \
    --mount=type=bind,from=pkg-herdr,source=/out/RPMS,target=/run/kiln-rpms/herdr \
    --mount=type=bind,from=pkg-hyprland-preview-share-picker,source=/out/RPMS,target=/run/kiln-rpms/hyprland-preview-share-picker \
    --mount=type=bind,from=pkg-omacalc,source=/out/RPMS,target=/run/kiln-rpms/omacalc \
    --mount=type=bind,from=pkg-omacut,source=/out/RPMS,target=/run/kiln-rpms/omacut \
    --mount=type=bind,from=pkg-omarchy-nvim,source=/out/RPMS,target=/run/kiln-rpms/omarchy-nvim \
    --mount=type=bind,from=pkg-omawrite,source=/out/RPMS,target=/run/kiln-rpms/omawrite \
    --mount=type=bind,from=pkg-tensaku,source=/out/RPMS,target=/run/kiln-rpms/tensaku \
    --mount=type=bind,from=pkg-tobi-try,source=/out/RPMS,target=/run/kiln-rpms/tobi-try \
    --mount=type=bind,from=pkg-ttf-ia-writer,source=/out/RPMS,target=/run/kiln-rpms/ttf-ia-writer \
    --mount=type=bind,from=pkg-ttf-jetbrains-mono-nerd-basic,source=/out/RPMS,target=/run/kiln-rpms/ttf-jetbrains-mono-nerd-basic \
    --mount=type=bind,from=pkg-ttfx,source=/out/RPMS,target=/run/kiln-rpms/ttfx \
    --mount=type=bind,from=pkg-tzupdate,source=/out/RPMS,target=/run/kiln-rpms/tzupdate \
    --mount=type=bind,from=pkg-ufw-docker,source=/out/RPMS,target=/run/kiln-rpms/ufw-docker \
    --mount=type=bind,from=pkg-usage,source=/out/RPMS,target=/run/kiln-rpms/usage \
    dnf -y install $(find /run/kiln-rpms -name '*.rpm' ! -name '*-debuginfo-*' ! -name '*-debugsource-*' ! -name '*.src.rpm')

COPY files/system/ /

# Omarchy itself, and the root-side half of its installer.
RUN --mount=type=tmpfs,target=/run \
    --mount=type=bind,from=inputs,source=/scripts,target=/run/kiln-scripts \
    --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    bash /run/kiln-scripts/omarchy.sh \
    && bash /run/kiln-scripts/omarchy-system.sh

# install/config/enable-services.sh, install/config/firewall.sh and
# install/hardware/bluetooth.sh; linux-modules-cleanup is Arch's
# kernel-modules-hook and has no counterpart. kiln adds its first-boot
# firewall rules, its Flathub apps, Tailscale and its overflow swapfile.
RUN systemctl enable cups.service avahi-daemon.service docker.socket \
      systemd-resolved.service NetworkManager.service power-profiles-daemon.service \
      sddm.service systemd-oomd.service ufw.service bluetooth.service \
      kiln-omarchy-firewall.service kiln-flatpaks.service tailscaled.service \
      var-swap-swapfile.swap \
    && systemctl mask NetworkManager-wait-online.service \
    && systemctl --global enable kiln-omarchy-provision.service

RUN bootc container lint
