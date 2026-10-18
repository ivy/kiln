# tobi-try: Tobi Lütke's try, Omarchy's "fresh directory for every
# experiment" command. Omarchy ships it from its own repo (pkgs.omarchy.org)
# under this name; Fedora has no package, so kiln builds this one.
#
# The PKGBUILD pins three files at an upstream commit. packages/rpmbuild
# fetches one tarball per package, so Source0 is GitHub's archive of that
# commit, and %%prep checks the three files against the PKGBUILD's hashes.
%global commit d1bc484cc31a34db3d287550f4800e9a6e56bacd

Name:           tobi-try
Version:        1.8.1
Release:        1.kiln%{?dist}
Summary:        Fresh directories for every vibe
License:        MIT
URL:            https://github.com/tobi/try
Source0:        %{url}/archive/%{commit}.tar.gz#/%{name}-%{version}.tar.gz

BuildArch:      noarch

# %%check runs it.
BuildRequires:  ruby
BuildRequires:  rubygem-io-console

Requires:       ruby
Requires:       rubygem-io-console
Provides:       try = %{version}-%{release}

%description
try creates and finds dated scratch directories for experiments, with a
fuzzy-search picker over the ones that exist. Omarchy's shell wraps it as
`try` over ~/Work/tries.

%prep
%autosetup -n try-%{commit}
sha256sum --check --strict <<'SUMS'
55a968dc5b1536b338d8f96693576c8cb19ca6bcabbca9138591cd0518486b02  try.rb
cf815ed12c8147bbc7f67008cfc1f3fd05df1638ff290e2079188f1b9bf8f190  lib/fuzzy.rb
b62d2b61445d8266f064e2809e06ebc0a25da401ee5a13dc3a73d215c0a1ea71  lib/tui.rb
SUMS

%build
# The system Ruby, so a mise-managed ruby on PATH is not the one that runs it.
sed -i '1c#!/usr/bin/ruby' try.rb

%install
install -Dpm0755 try.rb %{buildroot}%{_prefix}/lib/%{name}/try.rb
install -Dpm0644 lib/tui.rb %{buildroot}%{_prefix}/lib/%{name}/lib/tui.rb
install -Dpm0644 lib/fuzzy.rb %{buildroot}%{_prefix}/lib/%{name}/lib/fuzzy.rb
install -dm0755 %{buildroot}%{_bindir}
ln -s %{_prefix}/lib/%{name}/try.rb %{buildroot}%{_bindir}/try

%check
%{buildroot}%{_prefix}/lib/%{name}/try.rb --version

%files
%license LICENSE
%doc README.md
%{_bindir}/try
%{_prefix}/lib/%{name}/

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 1.8.1-1.kiln
- Package the release Omarchy v4.0.4 ships (tobi-try 1.8.1-3 in pkgs.omarchy.org)
