# kiln-branding: kiln's look (docs/design-language.md) as files the image
# installs: the Plymouth theme that draws the boot splash and asks for the disk
# passphrase, the SDDM login screen, the wallpapers, the Kiln and Kiln Light
# Omarchy themes, and the mark's source. Built from src/ in this
# repository; the PNGs are rendered from SVG at build time. The art in src/art
# is AI-generated, supplied by kiln's owner; splash.png is the boot-splash
# mockup with its mark and progress bar painted out by src/art/clean-splash.py.

Name:           kiln-branding
Version:        1
Release:        9.kiln%{?dist}
Summary:        kiln's boot splash, disk unlock and login screens, wallpapers and themes
License:        ISC
URL:            https://github.com/ivy/kiln
BuildArch:      noarch

BuildRequires:  ImageMagick
BuildRequires:  librsvg2-tools
BuildRequires:  python3
BuildRequires:  rsms-inter-fonts
# Image.Text, for messages, needs the label plugin; Plymouth's dracut module
# copies the theme's Inter into the initramfs.
Requires:       plymouth-plugin-label
Requires:       plymouth-plugin-script
Requires:       rsms-inter-fonts

%description
kiln's Beyond the Horizon look: a Plymouth theme with the night sky over the
mountains, kiln's mark and wordmark, a progress bar while booting and an
"Unlock Disk" field for the disk passphrase; an SDDM login screen with the
time, the owner's name and a password field; the dark and light
wallpapers; the Kiln and Kiln Light desktop themes for Omarchy, in
Catppuccin Mocha and Latte with a mauve accent; and the Kiln and Kiln Light
icon themes, whose app icons are tiles tinted from each app's accent.

%prep
%setup -q -c -T
cp -a %{_sourcedir}/%{name}/. .

%build
./render out

%install
install -d %{buildroot}%{_datadir}/plymouth/themes %{buildroot}%{_datadir}/backgrounds
cp -a out/plymouth/kiln %{buildroot}%{_datadir}/plymouth/themes/kiln
cp -a out/backgrounds/kiln %{buildroot}%{_datadir}/backgrounds/kiln
install -d %{buildroot}%{_datadir}/sddm/themes
cp -a sddm/kiln %{buildroot}%{_datadir}/sddm/themes/kiln
install -d %{buildroot}%{_datadir}/omarchy/themes
cp -a out/omarchy-themes/. %{buildroot}%{_datadir}/omarchy/themes/
install -d %{buildroot}%{_datadir}/icons
cp -a out/icons/Kiln out/icons/Kiln-Light %{buildroot}%{_datadir}/icons/
install -Dpm0644 svg/mark.svg %{buildroot}%{_datadir}/kiln/branding/mark.svg
install -Dpm0644 plymouth/fonts.conf %{buildroot}%{_datadir}/kiln/branding/plymouth-fonts.conf
install -Dpm0644 gschema/90_kiln-branding.gschema.override %{buildroot}%{_datadir}/glib-2.0/schemas/90_kiln-branding.gschema.override

%files
%{_datadir}/plymouth/themes/kiln
%{_datadir}/backgrounds/kiln
%{_datadir}/sddm/themes/kiln
%{_datadir}/omarchy/themes/kiln
%{_datadir}/omarchy/themes/kiln-light
%{_datadir}/icons/Kiln
%{_datadir}/icons/Kiln-Light
%{_datadir}/kiln/branding
%{_datadir}/glib-2.0/schemas/90_kiln-branding.gschema.override

%changelog
* Mon Dec 07 2026 Ivy Evans <ivy@ivyevans.net> - 1-9.kiln
- Kiln icons for Zen and Luciole, which take the dock's browser and files

* Mon Dec 07 2026 Ivy Evans <ivy@ivyevans.net> - 1-8.kiln
- The Kiln icon theme as GNOME's default, for a session's first frame

* Mon Dec 07 2026 Ivy Evans <ivy@ivyevans.net> - 1-7.kiln
- The Kiln Light icon theme, pale tiles for light mode, for Kiln Light

* Mon Dec 07 2026 Ivy Evans <ivy@ivyevans.net> - 1-6.kiln
- App icons redrawn to the dock and app icon style guide, with a gallery icon
- Kiln Light uses the Kiln icon theme too

* Mon Dec 07 2026 Ivy Evans <ivy@ivyevans.net> - 1-5.kiln
- The Kiln icon theme, with app icons in kiln's look, for the Kiln theme

* Sun Dec 06 2026 Ivy Evans <ivy@ivyevans.net> - 1-4.kiln
- Inter as the boot splash's text font in the initramfs

* Sun Dec 06 2026 Ivy Evans <ivy@ivyevans.net> - 1-3.kiln
- The Kiln and Kiln Light Omarchy themes

* Sun Dec 06 2026 Ivy Evans <ivy@ivyevans.net> - 1-2.kiln
- The login screen

* Sun Dec 06 2026 Ivy Evans <ivy@ivyevans.net> - 1-1.kiln
- The Beyond the Horizon boot splash, disk unlock and wallpapers
