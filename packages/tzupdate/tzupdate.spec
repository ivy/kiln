# tzupdate: sets the system timezone from IP geolocation. Omarchy's setup
# form runs `tzupdate -p` to guess the timezone. Fedora has no package.
# Translated from omacom/omarchy-pkgs pkgbuilds/tzupdate at the 4.0.4
# release (5fe23673); the sha256 in `sources` is the PKGBUILD's.
# The PKGBUILD builds with !lto: ring compiles C with the distro CFLAGS.
%global _lto_cflags %{nil}

Name:           tzupdate
Version:        3.1.0
Release:        1.kiln%{?dist}
Summary:        Set the system timezone based on IP geolocation
License:        MIT
URL:            https://github.com/cdown/tzupdate
Source0:        %{url}/archive/refs/tags/%{version}.tar.gz#/%{name}-%{version}.tar.gz
# `cargo vendor --locked` of Source0, so the build runs offline against the
# crates Cargo.lock pins. packages/rpmbuild makes it next to Source0.
Source1:        %{name}-%{version}-vendor.tar.xz

BuildRequires:  cargo-rpm-macros >= 24
# Links /etc/localtime into the zoneinfo database (--zoneinfo-path).
Requires:       tzdata

%description
tzupdate looks up the machine's public IP address with a geolocation
service and sets the system timezone to the one found there, by linking
/etc/localtime into the zoneinfo database. With -p it only prints it.

%prep
%autosetup -p1 -a1
%cargo_prep -v vendor

%build
%cargo_build

%install
%cargo_install

%check
%{buildroot}%{_bindir}/tzupdate --help

%files
%license LICENSE
%doc README.md
%{_bindir}/tzupdate

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 3.1.0-1.kiln
- Package the release Omarchy v4.0.4 pins (tzupdate 3.1.0-1)
