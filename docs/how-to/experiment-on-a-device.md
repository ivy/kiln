# Experiment on a device

Try a change to kiln on the laptop itself: a package for this boot only, or a branch built into a dev image that the device boots. `/usr` is sealed, so nothing here changes the running image in place, and a reboot or a `bootc switch` always gets back to a release.

## Try a package until the next reboot

```bash
sudo dnf install --transient PACKAGE
```

`/usr` becomes an overlay with a writable upper layer; the composefs root underneath is untouched, and the overlay is gone at the next reboot. `sudo bootc usr-overlay` makes the same overlay without installing anything. Both work on the sealed image ([composefs-lifecycle.md](../spikes/composefs-lifecycle.md#transient-packages)).

## Boot a branch

A dev image is a full kiln release of a branch, pushed to a development repository, `DEV` below: the release repository's name with `-dev` on the end. It's signed with the release keys, so the device boots it with Secure Boot enforced, and `bin/kiln-promote` never moves `stable` to it.

**Once per device**, as root, trust `DEV` the way the release repository is trusted ([publish-a-release.md](publish-a-release.md#before-the-first-release)):

```bash
/usr/libexec/kiln/trust-registry --reject-others DEV
```

**For each experiment**, commit on a branch, then from that checkout:

```bash
bin/kiln-dev DEV --device HOST
```

It pushes the branch, builds its commit with `bin/kiln-release DEV`, and runs `bootc switch DEV:git-SHA` on `HOST` over ssh. Reboot `HOST` to boot the experiment. A commit `DEV` holds already isn't built again, so running it twice only switches.

The build needs the release keys, so it runs as root on the build host: set `KILN_BUILD_HOST` to the build host's ssh name to build there from another machine, such as the laptop. It uses the kiln checkout at `KILN_BUILD_CHECKOUT` there, default `src/github.com/ivy/kiln` under the home directory. Without `KILN_BUILD_HOST`, it builds in the checkout it's run from. `REGISTRY_AUTH_FILE` names root's login for the registry, as for a release.

`DEV:git-SHA` never moves, so the device stays on that build. To follow the newest dev image instead:

```bash
sudo bootc switch DEV:candidate
```

bootc's composefs backend refuses a switch to another name for the image the device is running, so this works once `candidate` names a different build, such as the next dev release ([upstream-issues.md](../upstream-issues.md#bootc-117-on-the-composefs-backend-a-device-cant-change-the-name-it-follows-for-the-image-its-running)).

## Go back

```bash
sudo bootc switch REPO:stable
```

Then reboot. `sudo bootc rollback` instead returns to the deployment booted before the last switch, without a download.
