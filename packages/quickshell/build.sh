#!/bin/bash
# Build quickshell 0.3.2 as an RPM for Fedora 44 from Fedora's own
# spec with the version bumped. Runs inside a throwaway fedora:44 container.
set -euxo pipefail
dnf --assumeyes --setopt=install_weak_deps=False install rpm-build rpmdevtools dnf-plugins-core
dnf --assumeyes builddep /work/quickshell.spec
rpmdev-setuptree
cp /work/quickshell.spec ~/rpmbuild/SPECS/quickshell.spec
spectool -g -R ~/rpmbuild/SPECS/quickshell.spec
rpmbuild -bb ~/rpmbuild/SPECS/quickshell.spec
mkdir -p /work/out && cp ~/rpmbuild/RPMS/*/*.rpm /work/out/
ls -l /work/out
