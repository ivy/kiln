# omacut: Omarchy's video length trimmer. Omarchy ships it from its own repo
# (pkgs.omarchy.org); Fedora has no package, so kiln builds this one, from
# pkgbuilds/omacut/PKGBUILD in omacom/omarchy-pkgs at the v4.0.4 release.

Name:           omacut
Version:        0.4.0
Release:        1.kiln%{?dist}
Summary:        Dead-simple video length trimmer built with Qt Quick and ffmpeg
License:        MIT
URL:            https://github.com/omacom-io/omacut
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz

BuildRequires:  gcc-c++
BuildRequires:  make
BuildRequires:  qt6-rpm-macros
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
BuildRequires:  qt6-qtmultimedia-devel
BuildRequires:  desktop-file-utils

# QML imports are loaded at run time, which the library dependency generator
# cannot see; ffmpeg and ffprobe are run from PATH (Fedora's ffmpeg-free, or
# RPM Fusion's ffmpeg, provides both).
Requires:       qt6-qtdeclarative%{?_isa}
Requires:       qt6-qtmultimedia%{?_isa}
Requires:       /usr/bin/ffmpeg
Requires:       /usr/bin/ffprobe
Requires:       hicolor-icon-theme
Requires:       xdg-desktop-portal

%description
A dead-simple video length trimmer built with Qt Quick: pick a clip, drag
its start and end, and export the cut with ffmpeg.

%prep
%autosetup

%build
# bin/build is qmake6 + make in build/; the macro adds Fedora's flags.
mkdir build
cd build
%qmake_qt6 ../omacut.pro
%make_build

%install
install -Dpm0755 build/omacut %{buildroot}%{_bindir}/omacut
install -Dpm0644 pkgbuild/omacut.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/omacut.svg
install -Dpm0644 pkgbuild/omacut.desktop %{buildroot}%{_datadir}/applications/omacut.desktop

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/omacut.desktop

%files
%license LICENSE
%doc README.md
%{_bindir}/omacut
%{_datadir}/applications/omacut.desktop
%{_datadir}/icons/hicolor/scalable/apps/omacut.svg

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 0.4.0-1.kiln
- Package the release Omarchy v4.0.4 ships (omacut 0.4.0-1 in pkgs.omarchy.org)
