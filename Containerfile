# kiln's image: Fedora bootc with Omarchy v4.0.4's desktop, sealed: the
# composefs digest of its root filesystem is on the command line of a UKI
# signed for Secure Boot, so the firmware verifies the boot loader and the
# UKI, and the kernel verifies every file of /usr against the digest.
# bin/kiln-build builds it.
#
# Each package kiln builds from a spec under packages/ has its own stage, so a
# change to one spec rebuilds only that package, and only its RPMs reach the
# image. The builder is the Fedora release the base image is, so the RPMs link
# against the libraries they will run with.

ARG BUILDER=quay.io/fedora/fedora:latest@sha256:7adb6f28d5ec08d6a0c67e93c74709d27b80a4873e0589ff1f95d1c9457cf378
ARG BASE=quay.io/fedora/fedora-bootc:latest@sha256:af8c13aa0d365ceb9bc82f0245da840e21efc9c95e9e809c572cf4bdc1d48cb4
# How the signing stages read the db key (secret db_key) with its certificate
# (secret db_cert): "file", the key itself, or "provider:NAME", an OpenSSL
# provider such as pkcs11, with db_key holding the key's URI.
ARG SB_KEY_SOURCE=file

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

FROM ${BASE} AS rootfs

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

# systemd-boot in place of bootupd, GRUB and shim: the firmware trusts kiln's
# db key directly, so shim has no place in the chain. Without ostree's
# prepare-root.conf, and with /usr/lib/composefs/setup-root-conf.toml from
# files/system, bootc install picks the composefs backend.
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    dnf -y install systemd-boot-unsigned \
    && rpm -e bootupd $(rpm -qa 'shim-*') \
    && rm -rf /usr/lib/bootupd/updates \
    && rm -f /usr/lib/ostree/prepare-root.conf

COPY files/system/ /
# The keys /etc/containers/policy.json accepts kiln's images from. A list, so
# a new key can be trusted before releases are signed with it
# (docs/how-to/rotate-keys.md).
COPY keys/release/image.pub /usr/share/kiln/keys/image.pub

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

# The initramfs, regenerated with kiln's dracut configuration and the bootc
# module, which mounts the root through composefs.
RUN kver="$(ls /usr/lib/modules)" \
    && dracut --force "/usr/lib/modules/${kver}/initramfs.img" "${kver}"

# The UKI's tools, from the rootfs so `bootc container ukify` is the image's
# own bootc. systemd-sbsign comes with systemd.
FROM rootfs AS tools
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    dnf -y install systemd-ukify

# The signing stages take the key as a secret and run without a network; the
# key never reaches a layer, a build argument or the log.
FROM tools AS sdboot-signed
ARG SB_KEY_SOURCE
RUN --network=none --mount=type=secret,id=db_key --mount=type=secret,id=db_cert \
    key=/run/secrets/db_key \
    && if [ "${SB_KEY_SOURCE}" != file ]; then key="$(cat /run/secrets/db_key)"; fi \
    && mkdir /out \
    && for efi in /usr/lib/systemd/boot/efi/systemd-boot*.efi; do \
         /usr/lib/systemd/systemd-sbsign sign --private-key-source="${SB_KEY_SOURCE}" \
           --private-key="${key}" --certificate=/run/secrets/db_cert \
           --output="/out/${efi##*/}" "${efi}" || exit 1; \
       done

# The kernel and initramfs, for the UKI.
FROM rootfs AS kernel
RUN --network=none mkdir /kernel \
    && bootc container split-kernel-and-rootfs --rootfs / --output /kernel

# The rootfs as installed: signed systemd-boot, and no kernel or initramfs,
# which live in the UKI. The split moves them by rename, so its output must be
# on the rootfs; it is deleted in the same step and never reaches a layer.
FROM rootfs AS rootfs-split
COPY --from=sdboot-signed /out/ /usr/lib/systemd/boot/efi/
RUN --network=none mkdir /var/tmp/kernel \
    && bootc container split-kernel-and-rootfs --rootfs / --output /var/tmp/kernel \
    && rm -rf /var/tmp/kernel \
    && bootc container lint

# Flattened into one layer. The digest is computed from this stage's merged
# view, but bootc install computes it from the layer tarballs, and a layer
# omits a directory whose only change is its mtime (a step that creates and
# deletes a file in it). One layer written from scratch records every
# directory as it is, so the two agree (docs/spikes/sealed-composefs.md).
FROM scratch AS split
COPY --from=rootfs-split / /
LABEL containers.bootc="1" ostree.bootable="true" \
      org.opencontainers.image.source="https://github.com/ivy/kiln" \
      org.opencontainers.image.licenses="ISC"
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]

# The UKI's signature covers everything in it. The kernel inside keeps
# Fedora's own signature and isn't signed again (--no-sign-kernel: ukify can't
# ask systemd-sbsign whether a binary is already signed).
FROM tools AS uki
ARG SB_KEY_SOURCE
RUN --network=none \
    --mount=type=bind,from=split,target=/target \
    --mount=type=bind,from=kernel,source=/kernel,target=/kernel \
    --mount=type=secret,id=db_key --mount=type=secret,id=db_cert \
    key=/run/secrets/db_key provider= \
    && if [ "${SB_KEY_SOURCE}" != file ]; then \
         key="$(cat /run/secrets/db_key)"; provider="--signing-provider=${SB_KEY_SOURCE#provider:}"; \
       fi \
    && kver="$(ls /kernel)" && mkdir /out \
    && bootc container ukify --rootfs /target --kernel-dir "/kernel/${kver}" -- \
         --output "/out/${kver}.efi" --signtool systemd-sbsign ${provider} --no-sign-kernel \
         --secureboot-private-key "${key}" --secureboot-certificate /run/secrets/db_cert

# /boot is outside the composefs digest; the UKI there is covered by its
# Secure Boot signature instead.
FROM split AS sealed
COPY --from=uki /out/*.efi /boot/EFI/Linux/
