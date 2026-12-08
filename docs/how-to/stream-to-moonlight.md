# Stream the desktop to Moonlight

Use the laptop's desktop from a Moonlight client, such as Moonlight on the Apple Vision Pro. kiln ships Sunshine, the stream's host, ready to pair: its user service runs in every session, its stream ports are open to private networks and the tailnet, and its Desktop app moves the desktop to a display the size of the client's stream for as long as the stream lasts.

## Pair a client

Pairing needs Sunshine's web UI, which it serves to the laptop only.

1. On the laptop, open <https://localhost:47990>. The certificate is Sunshine's own, so the browser asks to trust it once.
2. The first visit asks for a username and a password for the web UI. They stay on the laptop, in `~/.config/sunshine/`.
3. In Moonlight, add the laptop by its tailnet name or its address on the LAN. Moonlight shows a four-digit PIN.
4. In the web UI's **PIN** page, enter that PIN and a name for the client.

The client is paired from then on, across reboots and updates.

## Stream

In Moonlight, pick the resolution and frame rate in its settings, then start **Desktop**. Sunshine runs `/usr/libexec/kiln/sunshine-session start` before the stream:

- Hyprland gets a headless output named `SUNSHINE` at the client's resolution and frame rate, scaled 2 when the stream is 2000 lines or taller, so text stays readable on a 4K stream.
- The laptop's panel, and any other display, turns off, so every window moves to the stream.

Quitting the stream from Moonlight runs `sunshine-session stop`, which removes the headless output and turns each display back on at the mode, position and scale it had. If Sunshine stops mid-stream, its service runs the same undo before it starts again.

Disconnecting without quitting leaves the stream's display in place, so the client can resume. Quit the app from Moonlight, or restart Sunshine, to get the panel back:

```bash
systemctl --user restart sunshine
```

## Why the capture is wlroots screencopy

Sunshine captures the `SUNSHINE` output through Hyprland's wlroots screencopy (`capture = wlr`, `output_name = SUNSHINE`). The headless output exists only in the compositor: there is no KMS plane behind it for Sunshine's KMS capture to read. When no output has that name, Sunshine streams the first monitor instead. Intel's media driver encodes the stream (`encoder = vaapi`).

## Accounts made before Sunshine

The defaults come from `/etc/skel/.config/sunshine/`. A new account copies them, and for an older one kiln's unit copies them in before Sunshine starts: `sunshine.conf` when it's missing or empty, which is how Sunshine leaves it, and `apps.json` when it's missing.

An `apps.json` that Sunshine wrote itself, on an account where it ran before kiln's defaults, stays. Compare it with kiln's and add the Desktop app's `prep-cmd`, or replace it before pairing:

```bash
systemctl --user stop sunshine
cp /etc/skel/.config/sunshine/apps.json ~/.config/sunshine/
systemctl --user start sunshine
```

## Measure a stream

Sunshine logs a timing summary for each stream at debug level. Add the line to `~/.config/sunshine/sunshine.conf`, restart Sunshine, stream for a minute, and read the log:

```bash
echo 'min_log_level = debug' >> ~/.config/sunshine/sunshine.conf
systemctl --user restart sunshine
journalctl --user -u app-dev.lizardbyte.app.Sunshine.service -f
```

Remove the line afterwards: debug logging is verbose.

## Ports

| Port | Protocol | For |
|------|----------|-----|
| 47984, 47989 | TCP | pairing and the app list, over HTTPS and HTTP |
| 48010 | TCP, UDP | RTSP |
| 47998–48000 | UDP | video, control and audio |
| 48002 | UDP | the microphone |
| 47990 | TCP | the web UI: the laptop only |

`/usr/libexec/kiln/sunshine-firewall` opens the stream's ports from 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 and the tailnet interface, once per device.
