# hyprland-preview-share-picker: the screen-share picker Omarchy points
# xdg-desktop-portal-hyprland at (custom_picker_binary in hypr/xdph.conf).
# Omarchy ships it from its own repo (pkgs.omarchy.org); Fedora has no
# package, so kiln builds this one.
%global cargo_install_lib 0
# The lib/hyprland-protocols git submodule, pinned where Omarchy pins it.
%global protocols_commit 3a5c2bda1c1a4e55cc1330c782547695a93f05b2

Name:           hyprland-preview-share-picker
Version:        0.2.1
Release:        1.kiln%{?dist}
Summary:        Share picker for Hyprland with window and monitor previews
License:        MIT
URL:            https://github.com/WhySoBad/hyprland-preview-share-picker
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
# `cargo vendor --locked` of Source0, so the build runs offline against the
# crates Cargo.lock pins. packages/rpmbuild makes it next to Source0.
Source1:        %{name}-%{version}-vendor.tar.xz
Source2:        https://github.com/hyprwm/hyprland-protocols/archive/%{protocols_commit}.tar.gz#/hyprland-protocols-%{protocols_commit}.tar.gz

BuildRequires:  cargo-rpm-macros >= 24
BuildRequires:  pkgconfig(gtk4)
BuildRequires:  pkgconfig(gtk4-layer-shell-0)
BuildRequires:  pkgconfig(wayland-client)

# The default region selector; the picker runs without it.
Recommends:     slurp

%description
An alternative share picker for xdg-desktop-portal-hyprland that shows
previews of the windows and monitors on offer. Omarchy configures the
portal to use it for every screen share.

%prep
%autosetup -p1 -a1
tar --extract --gzip --file %{SOURCE2} --directory lib/hyprland-protocols --strip-components 1
# build.rs reads the version from `git describe`, and the tarball is not a
# checkout; state it as Omarchy's PKGBUILD does.
cat > build.rs <<'BUILDRS'
fn main() {
    println!("cargo::rustc-env=GIT_VERSION=v%{version}-r0-release");
}
BUILDRS
%cargo_prep -v vendor

%build
%cargo_build

%install
%cargo_install
install -dm0755 %{buildroot}%{_datadir}/%{name}
# The schema comes from a copy: after the multi-threaded binary exits, the
# file it ran from stays write-denied for a moment, and find-debuginfo, which
# rewrites the installed binary next, would fail with "Text file busy".
cp -p %{buildroot}%{_bindir}/%{name} %{_builddir}/%{name}-schema
%{_builddir}/%{name}-schema schema > %{buildroot}%{_datadir}/%{name}/schema.json
rm -f %{_builddir}/%{name}-schema

%check
%{buildroot}%{_bindir}/%{name} --version

%files
%license LICENSE
%doc README.md
%{_bindir}/%{name}
%dir %{_datadir}/%{name}
%{_datadir}/%{name}/schema.json

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 0.2.1-1.kiln
- Package the release Omarchy v4.0.4 ships (hyprland-preview-share-picker 0.2.1-1 in pkgs.omarchy.org)
