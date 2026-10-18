# usage: jdx's specification for CLIs, the tool mise runs to render its
# completions. Omarchy installs it from Arch extra; Fedora has no package, so
# kiln builds this one from Arch's PKGBUILD (usage 6.12.1-1).

Name:           usage
Version:        6.12.1
Release:        1.kiln%{?dist}
Summary:        A specification for CLIs
License:        MIT
URL:            https://github.com/jdx/usage
Source0:        %{url}/archive/v%{version}/%{name}-%{version}.tar.gz
# `cargo vendor --locked` of Source0, so the build runs offline against the
# crates Cargo.lock pins. packages/rpmbuild makes it next to Source0.
Source1:        %{name}-%{version}-vendor.tar.xz

BuildRequires:  cargo-rpm-macros >= 24

%description
usage is a specification for CLIs and the tool that reads it: it generates
shell completions, docs and man pages from a CLI's usage spec. mise calls it
to complete its own commands and tasks.

%prep
%autosetup -p1 -a1
%cargo_prep -v vendor

%build
# The workspace's root manifest is virtual; building from the member builds
# only the usage binary's crate.
cd cli
%cargo_build

%install
install -Dpm0755 target/rpm/usage %{buildroot}%{_bindir}/usage

%check
%{buildroot}%{_bindir}/usage --version

%files
%license LICENSE NOTICE.md
%doc README.md CHANGELOG.md
%{_bindir}/usage

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 6.12.1-1.kiln
- Package the release Omarchy v4.0.4 installs (usage 6.12.1-1 in Arch extra)
