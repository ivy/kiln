# omawrite: Omarchy's Markdown writing app (SUPER + SHIFT + W). Omarchy ships
# it from its own repo (pkgs.omarchy.org); Fedora has no package, so kiln
# builds this one, from pkgbuilds/omawrite/PKGBUILD in omacom/omarchy-pkgs at
# the v4.0.4 release.

Name:           omawrite
Version:        0.5.0
Release:        1.kiln%{?dist}
Summary:        Dead-simple Markdown writing app built with Qt Quick
# The bundled iA Writer Mono S fonts, compiled into the binary, are OFL-1.1.
License:        MIT AND OFL-1.1
URL:            https://github.com/omacom-io/omawrite
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz

BuildRequires:  gcc-c++
BuildRequires:  make
BuildRequires:  qt6-rpm-macros
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
BuildRequires:  desktop-file-utils

# QML imports (QtQuick.Controls.Material, Dialogs, Layouts) are loaded at run
# time, which the library dependency generator cannot see.
Requires:       qt6-qtdeclarative%{?_isa}
Requires:       hicolor-icon-theme
Requires:       xdg-desktop-portal

%description
A dead-simple Markdown writing app built with Qt Quick, with a distraction
free editor in iA Writer Mono S.

%prep
%autosetup

%build
# bin/build is qmake6 + make in build/; the macro adds Fedora's flags.
mkdir build
cd build
%qmake_qt6 ../omawrite.pro
%make_build

%install
install -Dpm0755 build/omawrite %{buildroot}%{_bindir}/omawrite
install -Dpm0644 pkgbuild/omawrite.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/omawrite.svg
install -Dpm0644 pkgbuild/omawrite.desktop %{buildroot}%{_datadir}/applications/omawrite.desktop

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/omawrite.desktop

%files
%license LICENSE fonts/OFL.txt
%doc README.md
%{_bindir}/omawrite
%{_datadir}/applications/omawrite.desktop
%{_datadir}/icons/hicolor/scalable/apps/omawrite.svg

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 0.5.0-1.kiln
- Package the release Omarchy v4.0.4 ships (omawrite 0.5.0-1 in pkgs.omarchy.org)
