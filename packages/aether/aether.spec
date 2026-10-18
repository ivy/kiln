# aether: Omarchy's theme designer. Omarchy ships it from its own repo
# (pkgs.omarchy.org) as upstream's prebuilt release binary for each
# architecture plus the desktop files and icons from the source tarball;
# Fedora has no package, so kiln builds this one the same way.
# The binary is a stripped Wails (Go + WebKitGTK) build: there is no debug
# information to extract.
%global debug_package %{nil}

Name:           aether
Version:        4.29.8
Release:        1.kiln%{?dist}
Summary:        Desktop theming application: extract colors from wallpapers and apply themes
License:        MIT
URL:            https://github.com/omacom/aether
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
# Upstream's release binaries. Both are listed whatever the build
# architecture, so the SRPM and packages/<name>/sources are the same for
# every platform; %%install picks the one for the target.
Source1:        %{url}/releases/download/v%{version}/aether-linux-amd64#/aether-linux-amd64-%{version}
Source2:        %{url}/releases/download/v%{version}/aether-linux-arm64#/aether-linux-arm64-%{version}

ExclusiveArch:  x86_64 aarch64

BuildRequires:  desktop-file-utils

%description
Aether extracts a color palette from a wallpaper and applies a cohesive
theme across the desktop. Omarchy installs it as its theme designer, with a
handler for aether:// links.

%prep
%autosetup

%build
# Nothing to build: the binary is upstream's release build.

%install
%ifarch x86_64
install -Dpm0755 %{SOURCE1} %{buildroot}%{_bindir}/aether
%endif
%ifarch aarch64
install -Dpm0755 %{SOURCE2} %{buildroot}%{_bindir}/aether
%endif
install -Dpm0644 build/linux/aether.desktop %{buildroot}%{_datadir}/applications/aether.desktop
install -Dpm0644 li.oever.aether.url-handler.desktop %{buildroot}%{_datadir}/applications/li.oever.aether.url-handler.desktop
install -Dpm0644 icon.png %{buildroot}%{_datadir}/pixmaps/aether.png
install -Dpm0644 assets/aether-icon-512.png %{buildroot}%{_datadir}/icons/hicolor/512x512/apps/aether.png

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/aether.desktop
desktop-file-validate %{buildroot}%{_datadir}/applications/li.oever.aether.url-handler.desktop

%files
# Upstream states MIT in README.md and ships no LICENSE file.
%doc README.md
%{_bindir}/aether
%{_datadir}/applications/aether.desktop
%{_datadir}/applications/li.oever.aether.url-handler.desktop
%{_datadir}/pixmaps/aether.png
%{_datadir}/icons/hicolor/512x512/apps/aether.png

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 4.29.8-1.kiln
- Package the release Omarchy v4.0.4 ships (aether 4.29.8-1 in pkgs.omarchy.org)
