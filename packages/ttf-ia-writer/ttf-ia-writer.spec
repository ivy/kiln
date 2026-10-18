# ttf-ia-writer: the static iA Writer Mono, Duo and Quattro families and
# the legacy Duospace, which Omarchy uses for its writing apps. Fedora has
# no package. Translated from omacom/omarchy-pkgs pkgbuilds/ttf-ia-writer at
# the 4.0.4 release (5fe23673), with both commit pins kept.
# The PKGBUILD pins sha512 sums. Each of the sixteen fonts spectool fetches
# from these URLs was checked against the PKGBUILD's sha512 (the same list
# as files/scripts/ia-writer-fonts.sha512) before its sha256 went into
# `sources`.
# Paths are the PKGBUILD's, /usr/share/fonts/ttf-ia-writer, so
# files/scripts/fonts.sh can be dropped without moving a file. fontconfig's
# file triggers refresh the cache.
%global _commit f32c04c3058a75d7ce28919ce70fe8800817491b
# Duospace was removed upstream; the PKGBUILD keeps it at its last commit.
%global _legacy_commit b337fe1a4c93026268f70e4b2678371f3e89e2ce
%global _baseurl %{url}/raw/%{_commit}
%global _legacy_baseurl %{url}/raw/%{_legacy_commit}

Name:           ttf-ia-writer
Version:        20230616.r62
Release:        1.kiln%{?dist}
Summary:        Subset of the fonts provided by iA Writer
License:        OFL-1.1-RFN
URL:            https://github.com/iaolo/iA-Fonts
Source0:        %{_baseurl}/iA%%20Writer%%20Mono/Static/iAWriterMonoS-Bold.ttf
Source1:        %{_baseurl}/iA%%20Writer%%20Mono/Static/iAWriterMonoS-BoldItalic.ttf
Source2:        %{_baseurl}/iA%%20Writer%%20Mono/Static/iAWriterMonoS-Italic.ttf
Source3:        %{_baseurl}/iA%%20Writer%%20Mono/Static/iAWriterMonoS-Regular.ttf
Source4:        %{_baseurl}/iA%%20Writer%%20Quattro/Static/iAWriterQuattroS-Bold.ttf
Source5:        %{_baseurl}/iA%%20Writer%%20Quattro/Static/iAWriterQuattroS-BoldItalic.ttf
Source6:        %{_baseurl}/iA%%20Writer%%20Quattro/Static/iAWriterQuattroS-Italic.ttf
Source7:        %{_baseurl}/iA%%20Writer%%20Quattro/Static/iAWriterQuattroS-Regular.ttf
Source8:        %{_baseurl}/iA%%20Writer%%20Duo/Static/iAWriterDuoS-Bold.ttf
Source9:        %{_baseurl}/iA%%20Writer%%20Duo/Static/iAWriterDuoS-BoldItalic.ttf
Source10:       %{_baseurl}/iA%%20Writer%%20Duo/Static/iAWriterDuoS-Italic.ttf
Source11:       %{_baseurl}/iA%%20Writer%%20Duo/Static/iAWriterDuoS-Regular.ttf
Source12:       %{_legacy_baseurl}/iA%%20Writer%%20Duospace/TTF%%20(PC)/iAWriterDuospace-Bold.ttf
Source13:       %{_legacy_baseurl}/iA%%20Writer%%20Duospace/TTF%%20(PC)/iAWriterDuospace-BoldItalic.ttf
Source14:       %{_legacy_baseurl}/iA%%20Writer%%20Duospace/TTF%%20(PC)/iAWriterDuospace-Italic.ttf
Source15:       %{_legacy_baseurl}/iA%%20Writer%%20Duospace/TTF%%20(PC)/iAWriterDuospace-Regular.ttf
# The three families carry the same license text; the PKGBUILD installs none.
Source16:       %{_baseurl}/iA%%20Writer%%20Mono/LICENSE.md
BuildArch:      noarch

BuildRequires:  fonts-rpm-macros
Requires:       fonts-filesystem

%description
iA Writer Mono, Duo and Quattro (static TTFs, each in Regular, Italic,
Bold and Bold Italic) and the earlier iA Writer Duospace: the typefaces of
the iA Writer editor, derived from IBM Plex.

%prep
%setup -q -c -T
cp -p %{SOURCE16} LICENSE.md

%build

%install
install -m0644 -D -t %{buildroot}%{_fontbasedir}/%{name} %{_sourcedir}/*.ttf

%files
%license LICENSE.md
%dir %{_fontbasedir}/%{name}
%{_fontbasedir}/%{name}/*.ttf

%changelog
* Sun Oct 18 2026 Ivy Evans <ivy@ivyevans.net> - 20230616.r62-1.kiln
- Package the release Omarchy v4.0.4 pins (ttf-ia-writer 20230616.r62-1)
