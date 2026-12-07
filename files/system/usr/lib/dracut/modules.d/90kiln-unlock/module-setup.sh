#!/usr/bin/bash
# The disk passphrase prompt waits for its owner however long they take, and
# a failed unlock ends the boot instead of leaving it waiting for a root that
# never appears. Both drop-ins live only in the initramfs, so the
# running system keeps systemd's device timeouts
# (docs/upstream-issues.md#systemd-262-an-unanswered-passphrase-prompt-on-a-gpt-auto-root-ends-in-emergency-mode-after-45-seconds).

check() {
    return 0
}

depends() {
    echo systemd-cryptsetup
}

install() {
    # shellcheck disable=SC2154 # dracut sets moddir and systemdsystemunitdir
    inst_simple "$moddir/root-device-wait.conf" \
        "$systemdsystemunitdir/dev-gpt\\x2dauto\\x2droot.device.d/kiln-unlock.conf"
    inst_simple "$moddir/cryptsetup-root-failure.conf" \
        "$systemdsystemunitdir/systemd-cryptsetup@root.service.d/kiln-unlock.conf"
}
