# ttf-firacode-nerd-mono: Fira Code as patched by Nerd Fonts, in the Mono
# variant whose icons are one cell wide: "FiraCode Nerd Font Mono", the
# terminal and code font of kiln's design language (docs/design-language.md).
# Fedora packages plain Fira Code only. The sha256 in `sources` is the one
# Nerd Fonts publishes in the release's SHA-256.txt. Installed beside
# ttf-jetbrains-mono-nerd-basic, in /usr/share/fonts/TTF.

Name:           ttf-firacode-nerd-mono
Version:        3.5.1
Release:        1.kiln%{?dist}
Summary:        FiraCode Nerd Font Mono family
License:        OFL-1.1-no-RFN
URL:            https://github.com/ryanoasis/nerd-fonts
Source0:        %{url}/releases/download/v%{version}/FiraCode.zip#/FiraCode-%{version}.zip
BuildArch:      noarch

BuildRequires:  fonts-rpm-macros
BuildRequires:  unzip
Requires:       fonts-filesystem

%description
Fira Code, a monospaced font with programming ligatures, patched with the
Nerd Fonts glyphs in their single-width Mono variant: the "FiraCode Nerd Font
Mono" family, in its Light, Regular, Retina, Medium, SemiBold and Bold
weights.

%prep
%setup -q -c

%build

%install
for weight in Light Regular Retina Medium SemiBold Bold; do
    install -Dpm0644 "FiraCodeNerdFontMono-${weight}.ttf" \
        "%{buildroot}%{_fontbasedir}/TTF/FiraCodeNerdFontMono-${weight}.ttf"
done

%files
%license LICENSE
%dir %{_fontbasedir}/TTF
%{_fontbasedir}/TTF/FiraCodeNerdFontMono-*.ttf

%changelog
* Sun Dec 06 2026 Ivy Evans <ivy@ivyevans.net> - 3.5.1-1.kiln
- The FiraCode Nerd Font Mono family, Nerd Fonts 3.5.1
