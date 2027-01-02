# aquamarine: Hyprland's display and input library. Taken from the COPR
# lionheartp/Hyprland, so that kiln can patch it. Updating: docs/how-to/update-hyprland.md
Name:           aquamarine
Version:        0.16.0
# Newer than the COPR's build of the same version, which the image also sees.
Release:        1%{?dist}.kiln2
Summary:        A very light linux rendering backend library
License:        BSD-3-Clause
URL:            https://github.com/hyprwm/aquamarine
Source0:        %{url}/archive/v%{version}/%{name}-%{version}.tar.gz
# docs/spikes/cursor-thread.md. Hyprland needs the matching patch.
Patch0:         cursor-while-stuck.patch

BuildRequires:  cmake
BuildRequires:  gcc-c++
BuildRequires:  mesa-libEGL-devel
BuildRequires:  pkgconfig(gbm)
BuildRequires:  pkgconfig(hwdata)
BuildRequires:  pkgconfig(hyprutils)
BuildRequires:  pkgconfig(hyprwayland-scanner)
BuildRequires:  pkgconfig(libdisplay-info)
BuildRequires:  pkgconfig(libdrm)
BuildRequires:  pkgconfig(libinput)
BuildRequires:  pkgconfig(libseat)
BuildRequires:  pkgconfig(libudev)
BuildRequires:  pkgconfig(pixman-1)
BuildRequires:  pkgconfig(wayland-client)
BuildRequires:  pkgconfig(wayland-protocols)

%description
%{summary}.

%package        devel
Summary:        Development files for %{name}
Requires:       %{name}%{?_isa} = %{version}-%{release}

%description    devel
%{summary}.

%prep
%autosetup -p1

%build
%cmake -DCMAKE_BUILD_TYPE=Release
%cmake_build

%check
%{_vpath_builddir}/cursorRescue

%install
%cmake_install

%files
%license LICENSE
%doc README.md
%{_libdir}/lib%{name}.so.%{version}
%{_libdir}/lib%{name}.so.15

%files devel
%{_includedir}/%{name}/
%{_libdir}/lib%{name}.so
%{_libdir}/pkgconfig/%{name}.pc

%changelog
* Sat Jan 02 2027 Ivy Evans <ivy@ivyevans.net> - 0.16.0-1.kiln2
- Move the cursor from a thread of its own while the compositor is stuck

* Sat Jan 02 2027 Ivy Evans <ivy@ivyevans.net> - 0.16.0-1.kiln1
- Build upstream's release from the COPR's recipe
