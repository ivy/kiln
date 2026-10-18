# ufw-docker: a shell script that puts Docker's published ports under ufw's
# rules. Omarchy's install/config/firewall.sh runs `ufw-docker install` from
# `command -v ufw-docker` and rewrites its first PATH= line, so the script is
# installed unmodified at /usr/bin/ufw-docker. Fedora has no package.
# Translated from omacom/omarchy-pkgs pkgbuilds/ufw-docker at the 4.0.4
# release (5fe23673). The PKGBUILD pins a b2sum; the tarball spectool fetches
# matched it (d4ac771a...1400b7) before its sha256 went into `sources`.

Name:           ufw-docker
Version:        251123
Release:        1.kiln%{?dist}
Summary:        Fix the Docker and UFW security flaw without disabling iptables
License:        GPL-3.0-only
URL:            https://github.com/chaifeng/ufw-docker
Source0:        %{url}/archive/refs/tags/%{version}.tar.gz#/%{name}-%{version}.tar.gz
BuildArch:      noarch

Requires:       ufw
# moby-engine provides docker.
Requires:       docker
# `install` and `check` diff after.rules; iptables comes with ufw.
Requires:       diffutils

%description
ufw-docker adds rules to ufw's after.rules so that ufw, not Docker's own
iptables chains, decides which published container ports are reachable
from outside, without turning off Docker's iptables management.

%prep
%autosetup -p1

%build

%install
install -Dpm0755 ufw-docker %{buildroot}%{_bindir}/ufw-docker

%files
%license LICENSE
%doc README.md
%{_bindir}/ufw-docker

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 251123-1.kiln
- Package the release Omarchy v4.0.4 pins (ufw-docker 251123-1)
