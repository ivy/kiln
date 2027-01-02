# A cursor that moves while Hyprland is stuck

Hyprland 0.57.2 with aquamarine 0.16.0 reads input, works out where the cursor is and tells the display, all on its main thread. When that thread stalls, the cursor freezes with it. kiln's patches to both (`cursor-while-stuck.patch` in `packages/aquamarine` and `packages/hyprland`) keep it moving. This is their design, and the evidence behind it. Kernel sources are 7.3.11's; measurements are from the [XPS 13](../hardware/dell-xps-13-dx13260.md) (xe driver, 120 Hz panel).

## Design: a backup thread

A second thread in aquamarine waits for input beside the main thread and acts only when the main thread is late.

1. Both wait on libinput's file descriptor. If input has been waiting for more than 8 ms (about a frame) and the main thread hasn't taken it, the backup thread takes the input lock and reads the events itself.
2. It puts every event in a queue, in order. For pointer motion it also adds the movement to its own copy of the cursor position, keeps that inside the screen, and moves the hardware cursor with the kernel's cursor call (`DRM_IOCTL_MODE_CURSOR`).
3. When the main thread returns, it handles the queued events first, in order and through the usual code. It adds up the same movements from the same starting point, so the cursor is already where the main thread puts it, and clicks land where the cursor was shown.

While the main thread keeps up, the backup thread does nothing, so games, acceleration, gestures and frame timing behave as they do upstream.

### What it needs from the main thread

Hyprland publishes a small snapshot each time one of these changes: the cursor's position, the screens (position, size, scale, rotation, display controller), the cursor image's hotspot, and whether the backup may move the cursor. It may not when the cursor is hidden or drawn in software, when a program has locked, confined or captured the pointer, while the touchpad's axes are flipped or acceleration is overridden in Hyprland, or while the session is locked or inactive. Events are still queued then.

If a snapshot is out of date, the cursor is drawn in the wrong place until the main thread returns and corrects it. Nothing else depends on it.

### Shared state

| State | Protection |
|---|---|
| libinput, its events and the queue | One mutex, held while reading events and never while handling them. Hyprland's own libinput calls (device settings) take it too |
| Devices plugged in or removed during a stall | The backup thread never opens or closes one. It leaves both to the main thread, which reopens all input devices after one was added |
| The snapshot, and which motions the main thread has handled | A second mutex, held for a few calculations and never during a system call |
| Whether the main thread has read input | An atomic counter |

Hyprland's real-time priority is set with reset-on-fork, so new threads don't inherit it, and the session may not ask for any. `/usr/libexec/kiln/desktop-priority`, which raises Hyprland's main thread, raises this one too, to one above it.

If a submitted move reaches the display after the main thread has come back and moved the cursor elsewhere, the backup thread corrects it.

`cursor:move_while_stuck = false` in Hyprland's configuration stops the thread, at once.

## What it covers

| Main thread is | Covered |
|---|---|
| Waiting for a graphics memory lock (`xe_exec_ioctl`) | Yes |
| Reclaiming memory, outside a display call | Yes, if the backup thread's own allocations don't stall. The kernel allocates a little for each cursor call |
| Busy in Hyprland's own code | Yes |
| Stuck inside a display call | No: it holds the display controller's lock, which the cursor call needs |
| Holding the input lock when it stalls | No |
| Running, but a submitted frame that also moves the cursor is waiting for the GPU | Partly: the cursor call waits for that frame |
| Drawing the cursor in software, or on a rotated screen | No |
| Stuck while the pointer crosses to another screen | No: the cursor's image is only on the screen it was on. It stops at the edge |

## Tests

`tests/CursorRescue.cpp` in the aquamarine patch runs when the package is built: a main thread that is stuck for 2 s, one that gets stuck again while catching up, one that keeps up, software cursors, absolute positions, screen edges, and 3000 motions with random stalls. It is clean under ThreadSanitizer and AddressSanitizer.

In a VM, on a virtual display with a cursor plane (the kernel's `vkms`), with Hyprland's main thread put to sleep while a mouse moved 250 times a second:

| `cursor:move_while_stuck` | Asleep for 1 s | Asleep for 2 s |
|---|---|---|
| on | 22 ms | 24 ms |
| off | 1002 ms | 2007 ms |

These are the longest times without a new cursor position, on a 60 Hz display read every 3 ms. Plugging a mouse in, removing one and switching to a text console while it slept all worked, and both agreed on the position afterwards.

`bin/kiln-stalls HOST --load stuck` repeats the test on a device.

## Evidence

**A cursor update through the atomic interface is refused while a frame is pending.** `stall_checks()` in `drm_atomic_helper.c` returns `EBUSY` for a non-blocking commit when the previous one on that display controller hasn't finished. Making aquamarine's commit thread send cursor-only commits would fail in the cases that matter.

**The older cursor call isn't.** On Intel, `intel_legacy_cursor_update()` in `intel_cursor.c` writes the new position at once, unless a mode change is under way or the pending frame also changes the cursor. In that case it takes the atomic path, where it waits instead of failing.

Measured on the running XPS desktop, calling it on Hyprland's own display connection from another process, 500 times a second:

| Hyprland | Calls | Refused | Median | 95% | Worst |
|---|---|---|---|---|---|
| Idle | 937 | 0 | 0.05 ms | 0.13 ms | 7.2 ms |
| Committing cursor moves constantly | 241 | 0 | 6.3 ms | 6.3 ms | 6.6 ms |

The second row is the slow path, and costs less than one frame. Waiting behind a frame that the GPU is late for hasn't been measured.

**aquamarine's commit thread doesn't help today.** `render:async_commit` is off by default and on the XPS. When on, every frame it sends carries the cursor's position, so cursor calls would take the slow path.

**libinput reads hotplug events too.** aquamarine uses `libinput_udev_create_context()`, so reading events can open devices through libseat, whichever thread does it. That is why libseat shares the lock.

## Rejected

- **Cursor-only atomic commits from the commit thread:** refused while a frame is pending, as above.
- **All input on its own thread, always:** every pointer rule in Hyprland would have to be shared or moved (62 lines of `InputManager.cpp` alone call libinput), for stalls that last a fraction of a second. Too much to carry between releases.
- **A second libinput context that only feeds the cursor:** logind hands each input device to a session once, and two contexts would work out different acceleration and gestures.
- **A separate process with Hyprland's display connection:** it works, as the measurement shows, but needs root and can't queue the events for Hyprland.

## Upstream

On 2027-01-02, no open pull request in aquamarine moved input or the cursor off the main thread. aquamarine [#538](https://github.com/hyprwm/aquamarine/pull/538), closed that day, concerned overlay planes for hardware cursors.
