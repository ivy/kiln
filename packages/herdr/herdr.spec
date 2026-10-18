# herdr: Omarchy's terminal workspace manager for AI coding agents. Omarchy
# ships it from its own repo (pkgs.omarchy.org); Fedora has no package, so
# kiln builds this one.
#
# build.rs builds the vendored libghostty-vt with Zig 0.15.2 and links it
# statically. build.rs asks for exactly Zig 0.15.2 and Fedora 44 ships 0.16,
# so the spec uses the PKGBUILD's pinned upstream Zig tarballs. Both are listed
# for every architecture because packages/rpmbuild fetches and checks every
# Source; %%prep unpacks the one for the build's architecture.
#
# Not offline: see %%build for the Zig packages.
%global zigver 0.15.2

Name:           herdr
Version:        0.9.0
Release:        1.kiln%{?dist}
Summary:        Terminal workspace manager for AI coding agents
License:        Apache-2.0
URL:            https://github.com/herdrdev/herdr
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
# `cargo vendor --locked` of Source0, so the build runs offline against the
# crates Cargo.lock pins. packages/rpmbuild makes it next to Source0.
Source1:        %{name}-%{version}-vendor.tar.xz
Source2:        https://ziglang.org/download/%{zigver}/zig-x86_64-linux-%{zigver}.tar.xz
Source3:        https://ziglang.org/download/%{zigver}/zig-aarch64-linux-%{zigver}.tar.xz

ExclusiveArch:  x86_64 aarch64

BuildRequires:  cargo-rpm-macros >= 24

# The PKGBUILD builds with !lto.
%global _lto_cflags %{nil}

%description
herdr is a terminal workspace manager for AI coding agents: workspaces, tabs
and panes in one persistent server, driven from the keyboard or its CLI.
Omarchy launches it as its terminal session and configures it from
~/.config/herdr/config.toml.

%prep
%autosetup -p1
# Upstream's own vendor/ holds path dependencies (a patched portable-pty and
# libghostty-vt), so the crates go in a directory of their own, keeping only
# the entries cargo vendor wrote (those with a checksum file).
mkdir crates
tar --extract --xz --file %{SOURCE1} --directory crates
find crates/vendor -mindepth 1 -maxdepth 1 -type d \
    ! -exec test -e '{}/.cargo-checksum.json' ';' -exec rm -rf '{}' +
%cargo_prep -v crates/vendor
%ifarch x86_64
tar --extract --xz --file %{SOURCE2}
%endif
%ifarch aarch64
tar --extract --xz --file %{SOURCE3}
%endif

%build
export ZIG="${PWD}/zig-%{_target_cpu}-linux-%{zigver}/zig"
export ZIG_GLOBAL_CACHE_DIR="${PWD}/zig-cache"
# zig build downloads the Zig packages libghostty-vt's build.zig.zon files
# name (about a dozen) and checks each against the hash pinned there; this
# step needs the network. The listing records what it fetched.
%cargo_build
ls zig-cache/p

%install
# Not %%cargo_install: it reruns build.rs, which needs the Zig set up above.
install -Dpm0755 target/rpm/herdr %{buildroot}%{_bindir}/herdr

%check
%{buildroot}%{_bindir}/herdr --version

%files
%license LICENSE
%doc README.md
%{_bindir}/herdr

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 0.9.0-1.kiln
- Package the release Omarchy v4.0.4 ships (herdr 0.9.0-1 in pkgs.omarchy.org)
