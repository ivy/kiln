# omacalc: Omarchy's calculator (SUPER + CTRL + Q). Omarchy ships it from its
# own repo (pkgs.omarchy.org); Fedora has no package, so kiln builds this one,
# from pkgbuilds/omacalc/PKGBUILD in omacom/omarchy-pkgs at the v4.0.4 release.
%global omarchy_pkgs_commit 5fe236736607b1a9f6df3c3a4b364515f70eed53
%global omarchy_pkgs_raw https://raw.githubusercontent.com/omacom/omarchy-pkgs/%{omarchy_pkgs_commit}/pkgbuilds/%{name}

Name:           omacalc
Version:        0.2.2
Release:        1.kiln%{?dist}
Summary:        Dead-simple calculator built with Qt Quick
# The bundled iA Writer Mono S fonts, compiled into the binary, are OFL-1.1.
License:        MIT AND OFL-1.1
URL:            https://github.com/omacom-io/omacalc
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
# The desktop entry and icon live next to the PKGBUILD, not in the tarball.
Source1:        %{omarchy_pkgs_raw}/omacalc.desktop
Source2:        %{omarchy_pkgs_raw}/omacalc.svg

BuildRequires:  gcc-c++
BuildRequires:  make
BuildRequires:  qt6-rpm-macros
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
BuildRequires:  desktop-file-utils

# QML imports (QtQuick.Controls.Material, Layouts, Window) are loaded at run
# time, which the library dependency generator cannot see.
Requires:       qt6-qtdeclarative%{?_isa}
Requires:       hicolor-icon-theme
Requires:       xdg-desktop-portal

%description
A dead-simple calculator built with Qt Quick. Omarchy binds it to
SUPER + CTRL + Q and the calculator key, and floats its window.

%prep
%autosetup

%build
# bin/build is qmake6 + make in build/; the macro adds Fedora's flags.
mkdir build
cd build
%qmake_qt6 ../omacalc.pro
%make_build

%install
install -Dpm0755 build/omacalc %{buildroot}%{_bindir}/omacalc
install -Dpm0644 %{SOURCE2} %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/omacalc.svg
install -Dpm0644 %{SOURCE1} %{buildroot}%{_datadir}/applications/omacalc.desktop

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/omacalc.desktop

%files
%license LICENSE fonts/OFL.txt
%doc README.md
%{_bindir}/omacalc
%{_datadir}/applications/omacalc.desktop
%{_datadir}/icons/hicolor/scalable/apps/omacalc.svg

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 0.2.2-1.kiln
- Package the release Omarchy v4.0.4 ships (omacalc 0.2.2-1 in pkgs.omarchy.org)
