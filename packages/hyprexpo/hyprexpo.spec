# hyprexpo: the workspace overview, as a Hyprland plugin. hyprwm/hyprland-plugins
# dropped it; this is the maintained fork.
#
# A plugin works only in the Hyprland it was compiled against, so the package
# requires that exact build: an image whose Hyprland differs fails to build.
%global tag 0.57.2+1
# 0 until the build requirements are installed; rpm says so on standard output.
%global hyprland %(v=$(rpm -q --qf '%%{VERSION}-%%{RELEASE}' hyprland-devel) && echo "$v" || echo 0)

Name:           hyprexpo
Version:        0.57.2.1
Release:        1.kiln%{?dist}
Summary:        Workspace overview for Hyprland
License:        BSD-3-Clause
URL:            https://github.com/sandwichfarm/hyprexpo
Source0:        %{url}/archive/refs/tags/v%{tag}.tar.gz#/%{name}-%{version}.tar.gz

BuildRequires:  gcc-c++
BuildRequires:  make
# The release this version of the plugin is for.
BuildRequires:  hyprland-devel = 0.57.2
BuildRequires:  pkgconfig(hyprgraphics)
BuildRequires:  pkgconfig(libdrm)
BuildRequires:  pkgconfig(libinput)
BuildRequires:  pkgconfig(libudev)
BuildRequires:  pkgconfig(lua) >= 5.5
BuildRequires:  pkgconfig(pangocairo)
BuildRequires:  pkgconfig(pixman-1)
BuildRequires:  pkgconfig(wayland-server)
BuildRequires:  pkgconfig(xkbcommon)

Requires:       hyprland%{?_isa} = %{hyprland}

%description
Shows every workspace at once, to pick one with the pointer, the keyboard or a
trackpad swipe.

%prep
%autosetup -n hyprexpo-0.57.2-1

%build
%make_build all

%install
install -Dpm0755 hyprexpo.so %{buildroot}%{_libdir}/hyprland/hyprexpo.so

%files
%license LICENSE
%doc README.md
%dir %{_libdir}/hyprland
%{_libdir}/hyprland/hyprexpo.so

%changelog
* Sat Dec 26 2026 Ivy Evans <ivy@ivyevans.net> - 0.57.2.1-1.kiln
- Package the fork's release for Hyprland 0.57.2
