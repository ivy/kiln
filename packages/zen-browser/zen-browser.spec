# Zen Browser, kiln's default browser (kiln#133), repackaged from Zen's own
# Linux build: Fedora doesn't ship it, and 1Password's desktop app can't reach
# the extension in Flathub's sandboxed build. Both architectures' tarballs are
# fetched and checked against packages/zen-browser/sources, whose digests
# Renovate moves with the version.

# Prebuilt: no debug info to extract, and the bundled libraries (NSS, Zen's
# codecs, libxul) neither satisfy nor need anything outside the package.
%global debug_package %{nil}
%global __provides_exclude_from ^%{_libdir}/%{name}/.*$
%global __requires_exclude ^(libfreeblpriv3|libgkcodecs|liblgpllibs|libmozavcodec|libmozavutil|libmozgtk|libmozinference|libmozsandbox|libmozsqlite3|libmozwayland|libnspr4|libnss3|libnssutil3|libonnxruntime|libplc4|libplds4|libsmime3|libsoftokn3|libssl3|libxul)\\.so.*$

Name:           zen-browser
# renovate: datasource=github-releases depName=zen-browser/desktop
Version:        1.25.1b
Release:        4.kiln%{?dist}
Summary:        Zen Browser, a Firefox-based web browser
License:        MPL-2.0
URL:            https://github.com/zen-browser/desktop
Source0:        %{url}/releases/download/%{version}/zen.linux-x86_64.tar.xz#/zen-%{version}-x86_64.tar.xz
Source1:        %{url}/releases/download/%{version}/zen.linux-aarch64.tar.xz#/zen-%{version}-aarch64.tar.xz
Source2:        zen.desktop
Source3:        policies.json
# kiln's colours, and what makes Zen load them
Source4:        kiln.css
Source5:        kiln.cfg
Source6:        kiln.js
ExclusiveArch:  x86_64 aarch64

BuildRequires:  desktop-file-utils

%description
Zen is a web browser built on Firefox, with vertical tabs, workspaces and a
split view. This is Zen's own release build, with its updater turned off:
kiln updates it with the image.

%prep
%setup -q -c -T
tar -xJf %{_sourcedir}/zen-%{version}-%{_arch}.tar.xz

%build

%install
install -d %{buildroot}%{_libdir}
cp -a zen %{buildroot}%{_libdir}/%{name}
# The image is the unit of update.
rm %{buildroot}%{_libdir}/%{name}/updater %{buildroot}%{_libdir}/%{name}/updater.ini \
   %{buildroot}%{_libdir}/%{name}/update-settings.ini
install -Dpm0644 %{SOURCE3} %{buildroot}%{_libdir}/%{name}/distribution/policies.json
install -pm0644 %{SOURCE4} %{SOURCE5} %{buildroot}%{_libdir}/%{name}/
install -pm0644 %{SOURCE6} %{buildroot}%{_libdir}/%{name}/defaults/pref/

install -d %{buildroot}%{_bindir}
cat >%{buildroot}%{_bindir}/%{name} <<SH
#!/bin/sh
exec %{_libdir}/%{name}/zen "\$@"
SH
chmod 0755 %{buildroot}%{_bindir}/%{name}

desktop-file-install --dir=%{buildroot}%{_datadir}/applications %{SOURCE2}
for size in 16 32 48 64 128; do
  install -Dpm0644 zen/browser/chrome/icons/default/default${size}.png \
    %{buildroot}%{_datadir}/icons/hicolor/${size}x${size}/apps/%{name}.png
done

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/zen.desktop
grep -qx 'Version=%{version}' %{buildroot}%{_libdir}/%{name}/application.ini

%files
%{_bindir}/%{name}
%{_libdir}/%{name}
%{_datadir}/applications/zen.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png

%changelog
* Fri Jan 01 2027 Ivy Evans <ivy@ivyevans.net> - 1.25.1b-4.kiln
- Wear kiln's colours, light and dark

* Mon Dec 28 2026 Ivy Evans <ivy@ivyevans.net> - 1.25.1b-3.kiln
- Let compact mode's sidebar open in full screen

* Sat Dec 26 2026 Ivy Evans <ivy@ivyevans.net> - 1.25.1b-2.kiln
- Turn the password manager off and install the owner's extensions by policy

* Mon Dec 07 2026 Ivy Evans <ivy@ivyevans.net> - 1.25.1b-1.kiln
- Zen 1.25.1b from its release build
