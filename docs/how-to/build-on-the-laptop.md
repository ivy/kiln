# Build kiln on the laptop

Change kiln on the device that runs it, and boot the result, without the build host. For an image other devices can boot, or one built with the release keys, use [`bin/kiln-dev`](experiment-on-a-device.md#boot-a-branch).

## Once per device

Clone kiln, and name the copies of its base images, `MIRROR` below, such as `registry.example:5443/kiln-base`. Upstream deletes a base within about a day of replacing it, and a build then needs kiln's copy:

```bash
git clone https://github.com/ivy/kiln.git ~/src/github.com/ivy/kiln
mkdir -p ~/.config/kiln && echo MIRROR > ~/.config/kiln/base-mirror
sudo /usr/libexec/kiln/trust-registry MIRROR
```

To push commits, sign in with `gh auth login`.

## Build and boot a change

1. Plug the laptop in. The first build compiles every package kiln builds itself, which takes about an hour on an XPS 13; a later one reuses what hasn't changed, and takes a few minutes.
2. Build the checkout as it is, committed or not, and stage it:

   ```bash
   bin/kiln-local
   ```

3. Reboot. The boot menu names the build `local.DATE.TIME`.

`bin/kiln-local --build-only` stops after the build.

## Go back

```bash
bin/kiln-local --back
```

It stages the release the device followed before; reboot to boot it. If a build doesn't come up, pick the previous entry in the boot menu instead.

A device running a local build gets no updates until it goes back.

## With Secure Boot on

A local build is signed with keys made on the laptop, which its firmware doesn't trust, so `bin/kiln-local` refuses to stage one while Secure Boot is on. The release keys stay on the build host: a key on the laptop that its firmware trusts would let anything with root there sign its own boot image. With Secure Boot on, build with `bin/kiln-dev` and `KILN_BUILD_HOST`.
