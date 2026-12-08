# Luciole, kiln's file manager and file chooser (kiln#134): a native Wayland
# file manager from Noctalia's authors, built from its release tag. Fedora
# doesn't ship it.

Name:           luciole
# renovate: datasource=github-tags depName=noctalia-dev/luciole extractVersion=^v(?<version>.*)$
Version:        1.0.0
Release:        1.kiln%{?dist}
Summary:        A native Wayland file manager
License:        MIT
URL:            https://github.com/noctalia-dev/luciole
Source0:        %{url}/archive/v%{version}/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  gcc-c++
BuildRequires:  meson
BuildRequires:  ninja-build
BuildRequires:  pkgconfig(wayland-protocols) >= 1.49
BuildRequires:  pkgconfig(wayland-client)
BuildRequires:  pkgconfig(wayland-egl)
BuildRequires:  pkgconfig(wayland-cursor)
BuildRequires:  wayland-devel
BuildRequires:  pkgconfig(egl)
BuildRequires:  pkgconfig(glesv2)
BuildRequires:  pkgconfig(gio-2.0) >= 2.76
BuildRequires:  pkgconfig(gio-unix-2.0) >= 2.76
BuildRequires:  pkgconfig(libcurl) >= 7.85
BuildRequires:  pkgconfig(libxml-2.0)
BuildRequires:  pkgconfig(gdk-pixbuf-2.0) >= 2.42
BuildRequires:  pkgconfig(freetype2)
BuildRequires:  pkgconfig(fontconfig)
BuildRequires:  pkgconfig(cairo)
BuildRequires:  pkgconfig(cairo-ft)
BuildRequires:  pkgconfig(pango) >= 1.50
BuildRequires:  pkgconfig(pangocairo)
BuildRequires:  pkgconfig(pangoft2)
BuildRequires:  pkgconfig(harfbuzz)
BuildRequires:  pkgconfig(xkbcommon)
BuildRequires:  pkgconfig(librsvg-2.0)
BuildRequires:  pkgconfig(libpng)
BuildRequires:  pkgconfig(libarchive)
BuildRequires:  pkgconfig(liblzma)
BuildRequires:  pkgconfig(libacl)
BuildRequires:  pkgconfig(tomlplusplus) >= 3.4
BuildRequires:  json-devel
BuildRequires:  stb_image_resize2-devel
BuildRequires:  desktop-file-utils

# PACKAGING.md's runtime integration: Trash, mounts and network locations
# through GVfs; MIME data; the desktop settings it reads.
Requires:       gvfs
Requires:       shared-mime-info
Requires:       gsettings-desktop-schemas
Requires:       xdg-desktop-portal
Recommends:     gvfs-fuse
Recommends:     glib-networking
Recommends:     poppler-utils
Recommends:     ffmpegthumbnailer
Recommends:     bubblewrap
Recommends:     xdg-terminal-exec

%description
Luciole is a native Wayland file manager using Noctalia's rendering and
controls, with no Qt or GTK widget dependency. It is also an
xdg-desktop-portal FileChooser backend.

%prep
%autosetup -p1

%build
%meson -Dtests=disabled -Dnative_optimizations=false -Dbuild_revision=v%{version}
%meson_build

%install
%meson_install
# The licence goes where %%license puts it.
rm -rf %{buildroot}%{_datadir}/licenses/%{name}

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/dev.noctalia.luciole.desktop
desktop-file-validate %{buildroot}%{_datadir}/applications/dev.noctalia.luciole-chooser.desktop
%{buildroot}%{_bindir}/luciole --version | grep -F %{version}

%files
%license LICENSE
%doc README.md
%{_bindir}/luciole
%{_datadir}/luciole
%{_datadir}/applications/dev.noctalia.luciole*.desktop
%{_datadir}/icons/hicolor/scalable/apps/dev.noctalia.luciole.svg
%{_datadir}/dbus-1/services/*.service
%{_datadir}/xdg-desktop-portal/portals/luciole.portal
%{_datadir}/bash-completion/completions/luciole
%{_datadir}/zsh/site-functions/_luciole
%{_datadir}/fish/vendor_completions.d/luciole.fish

%changelog
* Mon Dec 07 2026 Ivy Evans <ivy@ivyevans.net> - 1.0.0-1.kiln
- Luciole 1.0.0
