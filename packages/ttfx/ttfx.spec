# ttfx: Omarchy's terminal text effects. Omarchy ships it from its own repo
# (pkgs.omarchy.org); Fedora has no package, so kiln builds this one.
# The crate has a lib target too; only the binary is wanted.
%global cargo_install_lib 0

Name:           ttfx
Version:        0.5.0
Release:        1.kiln%{?dist}
Summary:        Terminal text effects, a Rust port of terminaltexteffects
License:        MIT
URL:            https://github.com/omacom/ttfx
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
# `cargo vendor --locked` of Source0, so the build runs offline against the
# crates Cargo.lock pins. packages/rpmbuild makes it next to Source0.
Source1:        %{name}-%{version}-vendor.tar.xz

BuildRequires:  cargo-rpm-macros >= 24

%description
ttfx renders text effects in the terminal: a single dependency-free binary
that is a port of the Python terminaltexteffects (TTE). Omarchy uses it in
its greeters and prompts.

%prep
%autosetup -p1 -a1
%cargo_prep -v vendor

%build
%cargo_build

%install
%cargo_install
for shell in bash zsh; do
    %{buildroot}%{_bindir}/ttfx --print-completion "${shell}" > "ttfx.${shell}"
done
install -Dpm0644 ttfx.bash %{buildroot}%{bash_completions_dir}/ttfx
install -Dpm0644 ttfx.zsh %{buildroot}%{zsh_completions_dir}/_ttfx

%check
%{buildroot}%{_bindir}/ttfx --version

%files
%license LICENSE NOTICE
%doc README.md
%{_bindir}/ttfx
%{bash_completions_dir}/ttfx
%{zsh_completions_dir}/_ttfx

%changelog
* Sat Oct 17 2026 Ivy Evans <ivy@ivyevans.net> - 0.5.0-1.kiln
- Package the release Omarchy v4.0.4 ships (ttfx 0.5.0-3 in pkgs.omarchy.org)
