# ttf-jetbrains-mono-nerd-basic: the four basic styles of JetBrains Mono as
# patched by Nerd Fonts, which Omarchy's configs name as the
# "JetBrainsMono Nerd Font" family. Fedora packages plain JetBrains Mono only.
# Translated from omacom/omarchy-pkgs pkgbuilds/ttf-jetbrains-mono-nerd-basic
# at the 4.0.4 release (5fe23673); the sha256 in `sources` is the PKGBUILD's.
# Paths are the PKGBUILD's (Arch's /usr/share/fonts/TTF), not Fedora's
# per-family directory, so files/scripts/fonts.sh can be dropped without
# moving a file. fontconfig's file triggers refresh the cache.

Name:           ttf-jetbrains-mono-nerd-basic
Version:        3.5.1
Release:        1.kiln%{?dist}
Summary:        Basic JetBrains Mono Nerd Font family
License:        OFL-1.1-no-RFN
URL:            https://github.com/ryanoasis/nerd-fonts
Source0:        %{url}/releases/download/v%{version}/JetBrainsMono.zip#/JetBrainsMono-%{version}.zip
BuildArch:      noarch

BuildRequires:  fonts-rpm-macros
BuildRequires:  unzip
Requires:       fonts-filesystem

%description
JetBrains Mono patched with the Nerd Fonts glyphs, in its Regular, Bold,
Italic and Bold Italic styles: the "JetBrainsMono Nerd Font" family that
Omarchy's terminal, bar and launcher configurations use.

%prep
%setup -q -c

%build

%install
for font in Regular Bold Italic BoldItalic; do
    install -Dpm0644 "JetBrainsMonoNerdFont-${font}.ttf" \
        "%{buildroot}%{_fontbasedir}/TTF/JetBrainsMonoNerdFont-${font}.ttf"
done

%files
%license OFL.txt
%dir %{_fontbasedir}/TTF
%{_fontbasedir}/TTF/JetBrainsMonoNerdFont-Regular.ttf
%{_fontbasedir}/TTF/JetBrainsMonoNerdFont-Bold.ttf
%{_fontbasedir}/TTF/JetBrainsMonoNerdFont-Italic.ttf
%{_fontbasedir}/TTF/JetBrainsMonoNerdFont-BoldItalic.ttf

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 3.5.1-1.kiln
- Package the release Omarchy v4.0.4 pins (ttf-jetbrains-mono-nerd-basic 3.5.1-1)
