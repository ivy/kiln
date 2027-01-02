# kiln's image: Fedora bootc with Omarchy v4.0.4's desktop, sealed: the
# composefs digest of its root filesystem is on the command line of a UKI
# signed for Secure Boot, so the firmware verifies the boot loader and the
# UKI, and the kernel verifies every file of /usr against the digest.
# bin/kiln-build builds the root filesystem here, rechunks it and seals it
# with Containerfile.seal.
#
# Each package kiln builds from a spec under packages/ has its own stage, so a
# change to one spec rebuilds only that package, and only its RPMs reach the
# image. The builder is the Fedora release the base image is, so the RPMs link
# against the libraries they will run with.

ARG BUILDER=quay.io/fedora/fedora:latest@sha256:d4a54bde257be1157916009e442b6c5152510a6edceabb921852b997e9af5d16
ARG BASE=quay.io/fedora/fedora-bootc:latest@sha256:4596329e844352be6376d17e9e4b0d2935fac4375a6410610a1fc34418a60d31
# How the signing stages read the db key (secret db_key) with its certificate
# (secret db_cert): "file", the key itself, or "provider:NAME", an OpenSSL
# provider such as pkcs11, with db_key holding the key's URI.
ARG SB_KEY_SOURCE=file

FROM ${BUILDER} AS pkg-aether
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/aether /packages/aether
RUN /packages/rpmbuild aether /out

# Hyprland, its display library and its plugins are built against each other, in
# that order, and against the COPR's build of Hyprland's other libraries.
# rpmbuild removes what it installed by name, and can't tell a second signing
# key from the first, so the COPR's is imported before it looks.
FROM ${BUILDER} AS hyprland-builder
RUN dnf -y install dnf5-plugins && dnf -y copr enable lionheartp/Hyprland \
    && rpmkeys --import https://download.copr.fedorainfracloud.org/results/lionheartp/Hyprland/pubkey.gpg
COPY packages/rpmbuild /packages/rpmbuild

FROM hyprland-builder AS pkg-aquamarine
COPY packages/aquamarine /packages/aquamarine
RUN /packages/rpmbuild aquamarine /out

FROM ${BUILDER} AS pkg-cliamp
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/cliamp /packages/cliamp
RUN /packages/rpmbuild cliamp /out

FROM hyprland-builder AS pkg-hyprland
COPY --from=pkg-aquamarine /out/RPMS/ /kiln-rpms/aquamarine/
COPY packages/hyprland /packages/hyprland
RUN dnf -y config-manager addrepo --id=kiln-aquamarine --set=baseurl=file:///kiln-rpms/aquamarine --set=gpgcheck=0 \
    && /packages/rpmbuild hyprland /out

FROM hyprland-builder AS pkg-hyprexpo
COPY --from=pkg-aquamarine /out/RPMS/ /kiln-rpms/aquamarine/
COPY --from=pkg-hyprland /out/RPMS/ /kiln-rpms/hyprland/
COPY packages/hyprexpo /packages/hyprexpo
RUN dnf -y config-manager addrepo --id=kiln-aquamarine --set=baseurl=file:///kiln-rpms/aquamarine --set=gpgcheck=0 \
    && dnf -y config-manager addrepo --id=kiln-hyprland --set=baseurl=file:///kiln-rpms/hyprland --set=gpgcheck=0 \
    && /packages/rpmbuild hyprexpo /out

FROM ${BUILDER} AS pkg-hyprland-preview-share-picker
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/hyprland-preview-share-picker /packages/hyprland-preview-share-picker
RUN /packages/rpmbuild hyprland-preview-share-picker /out

FROM ${BUILDER} AS pkg-kiln-branding
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/kiln-branding /packages/kiln-branding
RUN /packages/rpmbuild kiln-branding /out

FROM ${BUILDER} AS pkg-luciole
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/luciole /packages/luciole
RUN /packages/rpmbuild luciole /out

FROM ${BUILDER} AS pkg-noctalia
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/noctalia /packages/noctalia
RUN /packages/rpmbuild noctalia /out

FROM ${BUILDER} AS pkg-omacalc
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/omacalc /packages/omacalc
RUN /packages/rpmbuild omacalc /out

FROM ${BUILDER} AS pkg-omacut
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/omacut /packages/omacut
RUN /packages/rpmbuild omacut /out

FROM ${BUILDER} AS pkg-omawrite
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/omawrite /packages/omawrite
RUN /packages/rpmbuild omawrite /out

FROM ${BUILDER} AS pkg-tensaku
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/tensaku /packages/tensaku
RUN /packages/rpmbuild tensaku /out

FROM ${BUILDER} AS pkg-ttf-ia-writer
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/ttf-ia-writer /packages/ttf-ia-writer
RUN /packages/rpmbuild ttf-ia-writer /out

FROM ${BUILDER} AS pkg-ttf-firacode-nerd-mono
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/ttf-firacode-nerd-mono /packages/ttf-firacode-nerd-mono
RUN /packages/rpmbuild ttf-firacode-nerd-mono /out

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

FROM ${BUILDER} AS pkg-usage
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/usage /packages/usage
RUN /packages/rpmbuild usage /out

FROM ${BUILDER} AS pkg-wpa_supplicant
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/wpa_supplicant /packages/wpa_supplicant
RUN /packages/rpmbuild wpa_supplicant /out

FROM ${BUILDER} AS pkg-zen-browser
COPY packages/rpmbuild /packages/rpmbuild
COPY packages/zen-browser /packages/zen-browser
RUN /packages/rpmbuild zen-browser /out

# Every package the stages built, gathered for one transaction. The build
# inputs the root filesystem reads but doesn't keep are copied in and deleted
# again, not bound with a mount: podman 5.8's build cache keys a step on what
# it copies, but not on what a stage mount holds, so a mounted input that
# changed back could bring a stale layer back with it (kiln#105). The image
# that ships is flattened, so nothing deleted reaches it.
# Noctalia plugins kiln ships, from the community repository at a pinned
# commit; git checks the content against the commit's hash. Noctalia's own
# git sources follow a branch and update themselves, so kiln's copy is a path
# source instead (/etc/xdg/noctalia/50-kiln.toml).
# The global menu's daemon runs on the system's Python, which has the D-Bus
# modules it imports. The session's PATH can put the owner's own Python first.
FROM ${BUILDER} AS noctalia-plugins
# renovate: datasource=git-refs depName=https://github.com/noctalia-dev/community-plugins currentValue=main
ARG COMMUNITY_PLUGINS_REF=7fd462061f11eee7423fa9a9c08a721537f090e7
RUN dnf -y --quiet install git-core \
    && git init -q /src \
    && git -C /src fetch -q --depth 1 https://github.com/noctalia-dev/community-plugins "${COMMUNITY_PLUGINS_REF}" \
    && git -C /src checkout -q FETCH_HEAD \
    && [ "$(git -C /src rev-parse HEAD)" = "${COMMUNITY_PLUGINS_REF}" ] \
    && mkdir -p /out \
    && cp -a /src/global-menu /out/global-menu \
    && sed -i 's|"python3 %s --data|"/usr/bin/python3 %s --data|' /out/global-menu/entries/service.luau \
    && grep -qF '"/usr/bin/python3 %s --data' /out/global-menu/entries/service.luau

FROM scratch AS rpms
COPY --from=pkg-aether /out/RPMS/ /aether/
COPY --from=pkg-aquamarine /out/RPMS/ /aquamarine/
COPY --from=pkg-cliamp /out/RPMS/ /cliamp/
COPY --from=pkg-hyprexpo /out/RPMS/ /hyprexpo/
COPY --from=pkg-hyprland /out/RPMS/ /hyprland/
COPY --from=pkg-hyprland-preview-share-picker /out/RPMS/ /hyprland-preview-share-picker/
COPY --from=pkg-kiln-branding /out/RPMS/ /kiln-branding/
COPY --from=pkg-luciole /out/RPMS/ /luciole/
COPY --from=pkg-noctalia /out/RPMS/ /noctalia/
COPY --from=pkg-omacalc /out/RPMS/ /omacalc/
COPY --from=pkg-omacut /out/RPMS/ /omacut/
COPY --from=pkg-omawrite /out/RPMS/ /omawrite/
COPY --from=pkg-tensaku /out/RPMS/ /tensaku/
COPY --from=pkg-ttf-ia-writer /out/RPMS/ /ttf-ia-writer/
COPY --from=pkg-ttf-firacode-nerd-mono /out/RPMS/ /ttf-firacode-nerd-mono/
COPY --from=pkg-ttf-jetbrains-mono-nerd-basic /out/RPMS/ /ttf-jetbrains-mono-nerd-basic/
COPY --from=pkg-ttfx /out/RPMS/ /ttfx/
COPY --from=pkg-tzupdate /out/RPMS/ /tzupdate/
COPY --from=pkg-usage /out/RPMS/ /usage/
COPY --from=pkg-wpa_supplicant /out/RPMS/ /wpa_supplicant/
COPY --from=pkg-zen-browser /out/RPMS/ /zen-browser/

FROM ${BASE} AS packages

# Fedora's, the COPRs', Tailscale's and RPM Fusion's packages, listed in
# image/packages.txt. The extra repositories are removed again: the image is
# the unit of update, and nothing on the device installs from them. dnf's
# caches, logs and state, and what packages put in /run, go to tmpfs so no
# layer carries them.
#
# RPM Fusion supplies only the codecs Fedora leaves out, and only the packages
# its allowlists name (docs/adrs/0001-proprietary-drivers-and-firmware.md). Its
# keys come from Fedora's distribution-gpg-keys, so trust in it rests on
# Fedora's signed repositories. Cisco's openh264 repository is left out:
# noopenh264 provides the library instead.
COPY image/packages.txt /var/tmp/kiln-packages.txt
RUN --mount=type=tmpfs,target=/run \
    --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    dnf -y install dnf5-plugins distribution-gpg-keys \
    && fedora="$(rpm -E %fedora)" \
    && for kind in free nonfree; do \
         rpmkeys --import "/usr/share/distribution-gpg-keys/rpmfusion/RPM-GPG-KEY-rpmfusion-${kind}-fedora-${fedora}" || exit 1; \
       done \
    && dnf -y --setopt=localpkg_gpgcheck=1 install \
         "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${fedora}.noarch.rpm" \
         "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${fedora}.noarch.rpm" \
    && dnf -y config-manager setopt \
         'rpmfusion-free*.includepkgs=ffmpeg,ffmpeg-libs,libavdevice,x264-libs,x265-libs,libde265,vvdec-libs,vvenc-libs,libheif-freeworld,obs-studio-plugin-x264' \
         'rpmfusion-nonfree*.includepkgs=intel-media-driver,fdk-aac' \
    && for copr in lionheartp/Hyprland jdxcode/mise quadratech188/vicinae scottames/ghostty; do \
         dnf -y copr enable "${copr}" || exit 1; \
       done \
    && dnf -y config-manager addrepo --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo \
    && grep -v -e '^#' -e '^$' /var/tmp/kiln-packages.txt \
       | xargs dnf -y install --allowerasing --disablerepo=fedora-cisco-openh264 \
    && dnf -y remove rpmfusion-free-release rpmfusion-nonfree-release distribution-gpg-keys \
    && rm -f /etc/yum.repos.d/_copr:*.repo /etc/yum.repos.d/tailscale.repo \
         /etc/dnf/repos.override.d/99-config_manager.repo /var/tmp/kiln-packages.txt \
    && if rpm -q ffmpeg-free libavcodec-free libva-intel-media-driver openh264 | grep -v 'is not installed'; then \
         echo "Fedora's codec-free packages are back in the image" >&2; exit 1; \
       fi

# Every package the stages built, in one transaction. Debug and development
# packages and SRPMs stay behind. The build fails when Fedora's noctalia or
# wpa_supplicant, or the COPR's hyprland or aquamarine, is newer than kiln's, so
# kiln's gets rebased (docs/upstream-issues.md, docs/how-to/update-hyprland.md).
COPY --from=rpms / /var/tmp/kiln-rpms/
COPY --from=noctalia-plugins /out/ /usr/share/kiln/noctalia-plugins/
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    dnf -y install $(find /var/tmp/kiln-rpms -name '*.rpm' ! -name '*-debuginfo-*' ! -name '*-debugsource-*' ! -name '*-devel-*' ! -name '*.src.rpm') \
    && for name in aquamarine hyprland hyprland-uwsm noctalia wpa_supplicant; do rpm -q "${name}" | grep -F .kiln || exit 1; done \
    && rm -rf /var/tmp/kiln-rpms

# bootc 1.17.5 replaces a staged UKI's boot entries when it stages another
# release. With release names in the entries, Fedora's stable 1.17.1 keeps the
# earlier entry, and the next garbage collection leaves the device unable to
# update or finalize (docs/upstream-issues.md). It comes from Fedora's
# updates-testing until stable reaches it. The build fails once the base's
# bootc is no longer 1.17.1, so this step is reviewed then.
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    [ "$(rpm -q --qf '%{VERSION}' bootc)" = 1.17.1 ] \
    && dnf -y --enablerepo=updates-testing upgrade "bootc-1.17.5-1$(rpm -E %dist)" \
    && [ "$(rpm -q --qf '%{VERSION}-%{RELEASE}' bootc)" = "1.17.5-1$(rpm -E %dist)" ]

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

# 1Password's desktop app and op CLI, from 1Password's repository, verified
# against its signing key pinned in keys/vendor (fingerprint 3FEF 9748 469A DBE1
# 5DA7 CA80 AC2D 6274 2012 EA22). 1Password's licence doesn't grant
# redistribution, so the image carrying it goes only to kiln's private
# registry (docs/adrs/0001-proprietary-drivers-and-firmware.md). The install
# script's groups come from kiln's sysusers.d first, with fixed numbers; the
# repository it adds is removed again, since the image is the unit of update.
# Chromium installs 1Password's extension from files/system, as Omarchy's
# omarchy-install-service-1password does.
COPY files/system/usr/lib/sysusers.d/kiln-1password.conf /usr/lib/sysusers.d/
COPY keys/vendor/1password.asc /var/tmp/1password.asc
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    systemd-sysusers /usr/lib/sysusers.d/kiln-1password.conf \
    && rpmkeys --import /var/tmp/1password.asc \
    && printf '%s\n' '[1password]' 'name=1Password' \
         'baseurl=https://downloads.1password.com/linux/rpm/stable/$basearch' \
         'enabled=1' 'gpgcheck=1' 'gpgkey=file:///var/tmp/1password.asc' >/etc/yum.repos.d/1password.repo \
    && dnf -y install 1password 1password-cli \
    && rm -f /etc/yum.repos.d/1password.repo /var/tmp/1password.asc \
    && [ "$(stat -c %G:%a /opt/1Password/1Password-BrowserSupport)" = onepassword:2755 ] \
    && [ "$(stat -c %G:%a /usr/bin/op)" = onepassword-cli:2755 ] \
    && [ "$(stat -c %a /opt/1Password/chrome-sandbox)" = 4755 ]

# Sidra, the Apple Music client (BlueOak-1.0.0), from its author's signed RPM
# repository, limited to Sidra and pinned to a release. Its signing key is
# pinned in keys/vendor, and the build fails unless it is the key with the
# fingerprint the repository's page publishes. Each package is checked against
# it, and so is the repository's metadata.
# renovate: datasource=rpm depName=sidra registryUrl=https://rpm.wimpys.world
ARG SIDRA_VERSION=1.3.2-1
COPY keys/vendor/wimpysworld.asc /var/tmp/wimpysworld.asc
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    [ "$(GNUPGHOME="$(mktemp -d)" gpg --show-keys --with-colons /var/tmp/wimpysworld.asc | awk -F: '/^fpr/ { print $10; exit }')" \
      = B39939A127C7A8D338F53A3AE132098A87DB88E0 ] \
    && rpmkeys --import /var/tmp/wimpysworld.asc \
    && printf '%s\n' '[wimpysworld]' "name=Wimpy's World" 'baseurl=https://rpm.wimpys.world' \
         'enabled=1' 'gpgcheck=1' 'repo_gpgcheck=1' 'gpgkey=file:///var/tmp/wimpysworld.asc' \
         'includepkgs=sidra' >/etc/yum.repos.d/wimpysworld.repo \
    && dnf -y install "sidra-${SIDRA_VERSION}" \
    && rm -f /etc/yum.repos.d/wimpysworld.repo /var/tmp/wimpysworld.asc \
    && [ "$(rpm -q --qf '%{VERSION}-%{RELEASE}' sidra)" = "${SIDRA_VERSION}" ]

# Sunshine, the game-stream host Moonlight connects to, for streaming the
# desktop to the Vision Pro (kiln#132): LizardByte's Fedora RPM from its
# release, checked against the digest pinned here for each architecture. The
# check on its file capabilities guards the RPM's own setup; kiln captures
# through wlroots screencopy (docs/how-to/stream-to-moonlight.md).
# renovate: datasource=github-release-attachments depName=LizardByte/Sunshine
ARG SUNSHINE_X86_64=v2026.914.233613@sha256:a46b83e8c8e6c8fc2e0601464b43e9c3fd2f67907a23b537ea64ff58ba4fadf3
# renovate: datasource=github-release-attachments depName=LizardByte/Sunshine
ARG SUNSHINE_AARCH64=v2026.914.233613@sha256:b46d98b0f675833814e61372c26faf35f128e137a4f4763d1b083dfbca87a7e2
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    arch="$(uname -m)" \
    && case "${arch}" in x86_64) pin="${SUNSHINE_X86_64}" ;; aarch64) pin="${SUNSHINE_AARCH64}" ;; *) exit 1 ;; esac \
    && tag="${pin%@*}" && sum="${pin#*@sha256:}" \
    && rpm="Sunshine-${tag#v}-1.fc$(rpm -E %fedora).${arch}.rpm" \
    && curl -fsSL -o "/tmp/${rpm}" "https://github.com/LizardByte/Sunshine/releases/download/${tag}/${rpm}" \
    && echo "${sum}  /tmp/${rpm}" | sha256sum --check --strict \
    && dnf -y install "/tmp/${rpm}" \
    && getcap /usr/bin/sunshine | grep -q cap_sys_admin

# ChatGPT, OpenAI's desktop app with Codex (proprietary, a preview), pinned to a
# release of OpenAI's RPM repository. The package is fetched by its address: the
# repository's index lists only the newest release, but the files of earlier ones
# stay. Its signature is checked against the key pinned in keys/vendor. Like
# 1Password, the image carrying it goes only to kiln's private registry. The
# package adds its own repository, removed again since the image is the unit of
# update.
# renovate: datasource=rpm depName=chatgpt registryUrl=https://persistent.oaistatic.com/codex-app-prod/linux/rpm/x86_64
ARG CHATGPT_VERSION=26.1218.51550-1
COPY keys/vendor/openai-chatgpt.asc /var/tmp/openai-chatgpt.asc
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    [ "$(GNUPGHOME="$(mktemp -d)" gpg --show-keys --with-colons /var/tmp/openai-chatgpt.asc | awk -F: '/^fpr/ { print $10; exit }')" \
      = 3BFA0E4AE8B8CC16A2D9BA684A3B4A566C4660E4 ] \
    && rpmkeys --import /var/tmp/openai-chatgpt.asc \
    && rpm="chatgpt-${CHATGPT_VERSION}.$(uname -m).rpm" \
    && curl -fsSL -o "/tmp/${rpm}" "https://persistent.oaistatic.com/codex-app-prod/linux/rpm/$(uname -m)/${rpm}" \
    && dnf -y --setopt=localpkg_gpgcheck=1 install "/tmp/${rpm}" \
    && rm -f /etc/yum.repos.d/chatgpt.repo /var/tmp/openai-chatgpt.asc \
    && [ "$(rpm -q --qf '%{VERSION}-%{RELEASE}' chatgpt)" = "${CHATGPT_VERSION}" ]

# Discord (proprietary), from Discord's own RPM, which is unsigned and in no
# repository: checked against the digest pinned here. It holds a launcher that
# installs Discord into the owner's home and keeps it updated there. Like
# 1Password, the image carrying it goes only to kiln's private registry. Discord
# publishes no arm64 build, so an arm64 image goes without.
ARG DISCORD_X86_64=1.0.177@sha256:0d0108c1aaf2fc343b72a446d45f938b37faa83b05fcaedf80a4cd3ec4c2cadc
RUN --mount=type=tmpfs,target=/run --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    --mount=type=tmpfs,target=/var/log --mount=type=tmpfs,target=/var/lib/dnf \
    [ "$(uname -m)" != x86_64 ] || { \
      version="${DISCORD_X86_64%@*}" && sum="${DISCORD_X86_64#*@sha256:}" \
      && curl -fsSL -o /tmp/discord.rpm "https://stable.dl2.discordapp.net/distro/app/stable/linux/x64/${version}/Discord.rpm" \
      && echo "${sum}  /tmp/discord.rpm" | sha256sum --check --strict \
      && dnf -y install /tmp/discord.rpm \
      && [ "$(rpm -q --qf '%{VERSION}' discord)" = "${version}" ]; }

# kiln's own files and everything after them. A change under files/ rebuilds
# from here: the package installs above stay cached, and so do tools and
# noctalia-icons, which need only packages and build on it.
FROM packages AS rootfs
COPY files/system/ /
# The keys /etc/containers/policy.json accepts kiln's images from. A list, so
# a new key can be trusted before releases are signed with it
# (docs/how-to/rotate-keys.md).
COPY keys/release/image.pub /usr/share/kiln/keys/image.pub

# Omarchy itself, and the root-side half of its installer.
COPY files/scripts/ /var/tmp/kiln-scripts/
RUN --mount=type=tmpfs,target=/run \
    --mount=type=tmpfs,target=/tmp --mount=type=tmpfs,target=/var/cache \
    bash /var/tmp/kiln-scripts/omarchy.sh \
    && bash /var/tmp/kiln-scripts/omarchy-system.sh \
    && rm -rf /var/tmp/kiln-scripts

# kiln's own boot splash, disk unlock, login screen and desktop theme, from
# kiln-branding, in place of Omarchy's. The initramfs regenerated below takes
# the Plymouth theme and its font. A new account starts on the Kiln theme,
# where Omarchy's first login picks Tokyo Night, and with FiraCode Nerd Font
# Mono wherever Omarchy names its monospace font, JetBrains Mono.
RUN plymouth-set-default-theme kiln \
    && sed -i 's/^Theme=.*/Theme=kiln/' /usr/share/omarchy/etc-overrides/plymouth-plymouthd.conf \
    && grep -q '^Current=omarchy$' /etc/sddm.conf.d/10-theme.conf \
    && sed -i 's/^Current=.*/Current=kiln/' /etc/sddm.conf.d/10-theme.conf \
    && [ "$(grep -c 'omarchy-theme-set "Tokyo Night"' /usr/share/omarchy/install/user/theme.sh)" = 2 ] \
    && sed -i 's/omarchy-theme-set "Tokyo Night"/omarchy-theme-set Kiln/' /usr/share/omarchy/install/user/theme.sh \
    && for file in /usr/share/fontconfig/conf.avail/50-omarchy.conf /usr/share/omarchy/default/foot/screensaver.ini \
         /etc/skel/.config/foot/foot.ini /usr/share/omarchy/config/foot/foot.ini; do \
         grep -q 'JetBrainsMono Nerd Font' "${file}" || { echo "${file} no longer names JetBrains Mono" >&2; exit 1; }; \
         sed -i 's/JetBrainsMono Nerd Font/FiraCode Nerd Font Mono/g' "${file}" || exit 1; \
       done

# kiln's default apps are /usr/share/applications/mimeapps.list's for every
# user: Omarchy's first login doesn't write Chromium as the owner's browser
# (ADR 0003).
RUN grep -qxF 'env -u BROWSER xdg-settings set default-web-browser chromium.desktop' /usr/bin/omarchy-provision-user \
    && sed -i '/^env -u BROWSER xdg-settings set default-web-browser chromium.desktop$/d' /usr/bin/omarchy-provision-user

# kiln's desktop is Noctalia, Vicinae and Ghostty on Omarchy's Hyprland
# (docs/spikes/desktop-stack.md): Omarchy starts its shell through kiln's
# launcher, which starts Noctalia, and Omarchy's Hyprland defaults load kiln's
# bindings for them. Omarchy's lock, which closing the lid runs, asks logind,
# whose Lock signal Noctalia's lock screen answers. A notification Omarchy
# sends with a command to run on click carries a freedesktop default action,
# which Noctalia invokes, where Omarchy's shell reads its own hint instead; the
# first-run Wi-Fi notification opens Noctalia's network tab. Omarchy's menu
# picker, which its cheat sheets and removal menus use, is Vicinae's dmenu.
RUN grep -q 'hl.exec_cmd("omarchy-launch-shell")' /usr/share/omarchy/default/hypr/autostart.lua \
    && grep -q 'omarchy-launch-shell' /usr/bin/omarchy-restart-shell \
    && sed -i 's|omarchy-launch-shell|/usr/libexec/kiln/launch-shell|' \
         /usr/share/omarchy/default/hypr/autostart.lua /usr/bin/omarchy-restart-shell \
    && grep -q '^omarchy-shell lock lock' /usr/bin/omarchy-system-lock \
    && sed -i 's|^omarchy-shell lock lock|loginctl lock-session|' /usr/bin/omarchy-system-lock \
    && grep -qxF 'hint_count=$((${#hints[@]} / 3))' /usr/bin/omarchy-notification-send \
    && sed -i '/^hint_count=/i ((exec_present == 0)) || exec /usr/libexec/kiln/notify-exec "$app_name" "$urgency" "$app_icon" "$expire_timeout" "$replaces_id" "$print_id" "$glyph" "${image:-}" "$headline" "$description" -- "${exec_args[@]}"' \
         /usr/bin/omarchy-notification-send \
    && grep -q -- '--exec omarchy-shell shell toggle omarchy.network$' /usr/share/omarchy/install/user/first-run/wifi.sh \
    && sed -i 's|--exec omarchy-shell shell toggle omarchy.network$|--exec noctalia msg panel-toggle control-center network|' \
         /usr/share/omarchy/install/user/first-run/wifi.sh \
    && grep -q '^omarchy-shell shell summon omarchy.menu' /usr/bin/omarchy-menu-select \
    && ln -sfn /usr/libexec/kiln/omarchy-menu-select /usr/bin/omarchy-menu-select \
    && printf '%s\n' '' '-- kiln: Noctalia, Vicinae and Ghostty.' \
         'dofile("/usr/share/kiln/desktop/hyprland.lua")' >> /usr/share/omarchy/default/hypr/omarchy.lua

# install/config/enable-services.sh, install/config/firewall.sh and
# install/hardware/bluetooth.sh; linux-modules-cleanup is Arch's
# kernel-modules-hook and has no counterpart. kiln adds its first-boot
# firewall rules, its Flathub apps, Tailscale, its overflow swapfile, the
# vendor firmware it fetches on the device, the wipe of a one-shot TPM2
# disk key after an unattended reboot, and, for each user, the clearing of
# caches a new image's files may have outdated and the setting again of the
# Omarchy theme the new image may have changed. kiln-owner-home stops the
# owner's whole home being re-owned at every boot once it is the owner's. The
# NFS client isn't started at boot: nothing mounts NFS, and its gssproxy held
# the login back until the network was up; mount.nfs starts what a mount
# needs. kiln's update check replaces Fedora's, which would reboot into an
# update on its own
# (docs/adrs/0002-update-checks-and-metered-networks.md), and Omarchy's update
# commands, which assume pacman and a writable root, run kiln-update. kiln's
# Flatpak apps come from Flathub alone: Fedora's registry, which Fedora's
# service adds as a remote, hands out its apps only for a token asked of an
# authenticator on the session bus, so a system-wide install at boot fails
# whenever it holds an app kiln names.
RUN systemctl enable cups.service avahi-daemon.service \
      systemd-resolved.service NetworkManager.service power-profiles-daemon.service \
      sddm.service systemd-oomd.service ufw.service bluetooth.service \
      kiln-omarchy-firewall.service kiln-flatpaks.service tailscaled.service \
      kiln-dell-ish-firmware-stage.service kiln-dell-ish-firmware.service \
      kiln-unattended-boot.service var-swap-swapfile.swap kiln-update.timer \
      kiln-owner-home.service kiln-sunshine-firewall.service kiln-thunderbolt-firewall.service \
      kiln-podman-firewall.service kiln-subids.service \
    && chmod 0600 /usr/lib/NetworkManager/system-connections/*.nmconnection \
    && systemctl disable nfs-client.target \
    && systemctl mask NetworkManager-wait-online.service bootc-fetch-apply-updates.timer \
      bootc-fetch-apply-updates.service flatpak-add-fedora-repos.service \
    && systemctl --global enable kiln-omarchy-provision.service kiln-stale-caches.service \
      kiln-recovery-key-reminder.service kiln-recovery-key-reminder.path \
      kiln-theme-refresh.service kiln-update-notify.path \
      kiln-session-restore.service \
      app-dev.lizardbyte.app.Sunshine.service \
    && for cmd in omarchy-update omarchy-update-available omarchy-update-requires-free-space; do \
         [ -x "/usr/bin/${cmd}" ] && ln -sfn kiln-update "/usr/bin/${cmd}" || exit 1; \
       done

# The redirect for Dell's sensor-hub firmware stands in for linux-firmware's
# Dell image for this SKU, which the hub refuses. Once linux-firmware moves to a
# newer Dell image, or ships the redirected name itself, a person retires the
# redirect (docs/adrs/0001-proprietary-drivers-and-firmware.md).
RUN [ "$(readlink /usr/lib/firmware/intel/ish/ish_ptl_39ceeaf8.bin.xz)" = ../../dell/ish/ish_ptl_39ceeaf8_581.7783.0.bin.xz ] \
    && ! compgen -G '/usr/lib/firmware/intel/ish/ish_ptl_39ceeaf8_24bb5e95.bin*' \
    || { echo "linux-firmware's Dell ISH firmware changed: retire kiln's 0E54 redirect" >&2; exit 1; }

# The initramfs, regenerated with kiln's dracut configuration and the bootc
# module, which mounts the root through composefs. Plymouth's text font there
# is fontconfig's default, so kiln-branding's fontconfig makes it Inter.
RUN kver="$(ls /usr/lib/modules)" \
    && FONTCONFIG_FILE=/usr/share/kiln/branding/plymouth-fonts.conf \
       dracut --force "/usr/lib/modules/${kver}/initramfs.img" "${kver}" \
    && lsinitrd "/usr/lib/modules/${kver}/initramfs.img" | grep -q 'usr/share/fonts/Plymouth.ttf -> .*/Inter-Regular.ttf' \
    || { echo "the initramfs's Plymouth font isn't Inter" >&2; exit 1; }

# The UKI's tools, from the packages stage so `bootc container ukify` is the
# image's own bootc. systemd-sbsign comes with systemd.
FROM packages AS tools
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
# tools and noctalia-icons are built on packages, before kiln's files, so that
# a change to those doesn't install their tools again: what they take from it
# must still be what the rootfs ships. Checked here, where the rootfs is
# rebuilt anyway, so tools stays cached.
RUN --network=none --mount=type=bind,from=tools,target=/var/tmp/tools,rw \
    for pkg in bootc systemd systemd-boot-unsigned noctalia; do \
      [ "$(rpm -q "${pkg}")" = "$(rpm --root /var/tmp/tools -q "${pkg}")" ] \
      || { echo "${pkg} in packages isn't the rootfs's" >&2; exit 1; }; \
    done

# kiln's icons in Noctalia's bar (kiln#124): a copy of the installed Noctalia's
# icon font, with the Tabler glyphs the bar's state widgets draw replaced by
# kiln's (image/noctalia-icons/). The font tools stay in this stage; the copy
# goes to /usr/share/kiln/noctalia-assets, where launch-shell points Noctalia.
FROM packages AS noctalia-icons
RUN dnf -y install fontforge python3-fontforge potrace ImageMagick librsvg2-tools
COPY image/noctalia-icons/ /var/tmp/noctalia-icons/
RUN cd /var/tmp/noctalia-icons \
    && python3 draw.py svg \
    && mkdir -p /out/fonts \
    && cp /usr/share/noctalia/assets/fonts/tabler.json /out/fonts/ \
    && python3 patch-font.py /usr/share/noctalia/assets/fonts/noctalia-tabler.ttf \
         /out/fonts/tabler.json svg /out/fonts/noctalia-tabler.ttf \
    && mkdir -p /tray && cp svg/tray/*.svg /tray/

# The rootfs as installed: signed systemd-boot, and no kernel or initramfs,
# which live in the UKI. The split moves them by rename, so its output must be
# on the rootfs; it is deleted in the same step and never reaches a layer.
FROM rootfs AS rootfs-split
COPY --from=sdboot-signed /out/ /usr/lib/systemd/boot/efi/
COPY --from=noctalia-icons /out/ /usr/share/kiln/noctalia-assets/
# The bar's tray icons for apps that draw their own (image/noctalia-icons/). The
# icon cache is rewritten so it lists them: Noctalia, like GTK, trusts a cache
# over a directory no newer than it.
COPY --from=noctalia-icons /tray/ /usr/share/icons/hicolor/scalable/apps/
RUN --network=none gtk-update-icon-cache --force --quiet /usr/share/icons/hicolor
# Font caches that are still valid on a device. Rechunking moves the times of
# the font directories (bin/kiln-build), which makes the caches fc-cache
# wrote stale, and every first font lookup then scans every font: a second at
# boot in Plymouth (kiln#142). At time 0, which rechunking keeps, fontconfig
# takes the image's caches over any user's (fccache.c, "special take care of
# OSTree").
RUN --network=none find /usr/share/fonts /usr/share/X11/fonts -type d -exec touch -d @0 {} + \
    && fc-cache --system-only --really-force \
    && touch -d @0 /usr/lib/fontconfig/cache/*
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
