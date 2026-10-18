# tensaku: the screenshot annotator Omarchy opens through tensaku-edit.
# Omarchy ships it from its own repo (pkgs.omarchy.org); Fedora has no
# package, so kiln builds this one.
# The workspace's tensaku_cli member is a library; only the binary is wanted.
%global cargo_install_lib 0

Name:           tensaku
Version:        0.29.0
Release:        1.kiln%{?dist}
Summary:        Screenshot annotation tool for Wayland
License:        MPL-2.0
URL:            https://github.com/jondkinney/tensaku
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
# `cargo vendor --locked` of Source0, so the build runs offline against the
# crates Cargo.lock pins. packages/rpmbuild makes it next to Source0.
Source1:        %{name}-%{version}-vendor.tar.xz

BuildRequires:  cargo-rpm-macros >= 24
BuildRequires:  desktop-file-utils
BuildRequires:  pkgconfig(epoxy)
BuildRequires:  pkgconfig(fontconfig)
BuildRequires:  pkgconfig(gtk4)
BuildRequires:  pkgconfig(gtk4-layer-shell-0)
BuildRequires:  pkgconfig(libadwaita-1)
BuildRequires:  pkgconfig(wayland-client)
BuildRequires:  pkgconfig(xkbcommon)

# GL entry points are loaded from libepoxy with dlopen at run time.
Requires:       libepoxy%{?_isa}
# tensaku-edit copies the annotated image with wl-copy.
Requires:       wl-clipboard

%description
Tensaku is a screenshot annotation tool for Wayland, a fork of Satty.
Omarchy's screenshot, clipboard and image-viewer bindings open it through
the tensaku-edit wrapper.

%prep
%autosetup -p1 -a1
%cargo_prep -v vendor

%build
# ci-release makes build.rs write the shell completions and the man page
# into the source tree, where %%install picks them up.
%cargo_build -f ci-release

%install
%cargo_install -f ci-release
install -Dpm0755 assets/tensaku-edit %{buildroot}%{_bindir}/tensaku-edit
install -Dpm0644 dev.tensaku.Tensaku.desktop %{buildroot}%{_datadir}/applications/dev.tensaku.Tensaku.desktop
install -Dpm0644 assets/tensaku.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/dev.tensaku.Tensaku.svg
install -Dpm0644 man/tensaku.1 %{buildroot}%{_mandir}/man1/tensaku.1
install -Dpm0644 completions/tensaku.bash %{buildroot}%{bash_completions_dir}/tensaku
install -Dpm0644 completions/tensaku.fish %{buildroot}%{fish_completions_dir}/tensaku.fish
install -Dpm0644 completions/_tensaku %{buildroot}%{zsh_completions_dir}/_tensaku

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/dev.tensaku.Tensaku.desktop
%{buildroot}%{_bindir}/tensaku --version

%files
%license LICENSE NOTICE
%doc README.md
%{_bindir}/tensaku
%{_bindir}/tensaku-edit
%{_datadir}/applications/dev.tensaku.Tensaku.desktop
%{_datadir}/icons/hicolor/scalable/apps/dev.tensaku.Tensaku.svg
%{_mandir}/man1/tensaku.1*
%{bash_completions_dir}/tensaku
%{fish_completions_dir}/tensaku.fish
%{zsh_completions_dir}/_tensaku

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 0.29.0-1.kiln
- Package the release Omarchy v4.0.4 ships (tensaku 0.29.0-1 in pkgs.omarchy.org)
