# cliamp: Omarchy's terminal music player. Omarchy ships it from its own repo
# (pkgs.omarchy.org); Fedora has no package, so kiln builds this one.
#
# packages/rpmbuild vendors Rust crates but not Go modules, so %%prep runs
# `go mod vendor`, which downloads the modules go.sum pins and refuses any
# whose hash differs. This step needs the network.

Name:           cliamp
Version:        2.2.0
Release:        1.kiln%{?dist}
Summary:        A retro terminal music player inspired by Winamp 2.x
License:        MIT
URL:            https://github.com/bjarneo/cliamp
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz

BuildRequires:  golang >= 1.26.6
BuildRequires:  go-rpm-macros
BuildRequires:  gcc
BuildRequires:  pkgconfig(alsa)
BuildRequires:  pkgconfig(ogg)
BuildRequires:  pkgconfig(vorbis)
BuildRequires:  pkgconfig(vorbisenc)
BuildRequires:  pkgconfig(flac)
BuildRequires:  pkgconfig(libmpg123)
BuildRequires:  desktop-file-utils

# Run as subprocesses, so rpm cannot find them from the binary.
Requires:       /usr/bin/ffmpeg
Requires:       /usr/bin/ffprobe
Requires:       yt-dlp
Recommends:     pipewire-alsa

%description
cliamp is a terminal music player modelled on Winamp 2.x: local files,
internet radio, podcasts, YouTube and Spotify, with a spectrum visualizer and
Lua plugins. Omarchy binds it to its Music TUI key.

%prep
%autosetup -p1
export GOTOOLCHAIN=local GO111MODULE=on GOFLAGS=-mod=mod
go mod vendor
go mod verify

%build
export GOTOOLCHAIN=local GO111MODULE=on GOFLAGS=-mod=vendor CGO_ENABLED=1
export GO_LDFLAGS="-X main.version=v%{version}"
%gobuild -o cliamp .

%install
install -Dpm0755 cliamp %{buildroot}%{_bindir}/cliamp
install -Dpm0644 cliamp.desktop %{buildroot}%{_datadir}/applications/cliamp.desktop
install -Dpm0644 Cliamp.png %{buildroot}%{_datadir}/icons/hicolor/512x512/apps/cliamp.png
install -Dpm0644 Cliamp.png %{buildroot}%{_datadir}/pixmaps/cliamp.png

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/cliamp.desktop
%{buildroot}%{_bindir}/cliamp --version

%files
%license LICENSE
%doc README.md
%{_bindir}/cliamp
%{_datadir}/applications/cliamp.desktop
%{_datadir}/icons/hicolor/512x512/apps/cliamp.png
%{_datadir}/pixmaps/cliamp.png

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 2.2.0-1.kiln
- Package the release Omarchy v4.0.4 ships (cliamp 2.2.0-1 in pkgs.omarchy.org)
