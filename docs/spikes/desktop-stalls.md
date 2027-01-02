# Why the desktop freezes when memory runs out

While builds ran on the [XPS 13](../hardware/dell-xps-13-dx13260.md) (30 GiB of memory, 8 cores, xe graphics, 120 Hz), the whole desktop stopped for up to several seconds, cursor included. CPU and disk load didn't cause it once Hyprland had real-time priority: under 24 busy processes it waited 0.5 ms at most. Running out of memory did. Kernel sources are 7.3.11's.

## Measuring it

`bin/kiln-stalls HOST` moves the pointer while 8 processes take 4 GB more memory than is available, and reports for each run:

- **cursor:** the longest time the display hardware was given no new cursor position, from the kernel's `xe:intel_plane_update_arm` trace event. Above 25 ms, 3 frames, a person sees it stop.
- **main:** the longest time Hyprland's main thread made no progress, and what it was doing. The kernel shows no stack for a thread that is on a CPU, so those read "on a CPU", with the time spent in the kernel beside it.

It empties compressed swap before each run, because the first run after a quiet spell is otherwise much worse than the next ones. An idle desktop measures 17 to 19 ms. Runs vary a lot: compare settings in random order, with at least 7 runs each, and by the median.

The load is harsher than a build: it takes memory at about 3 GB a second.

## Cause 1: Hyprland has to free memory itself

When free memory falls below the kernel's minimum (`vm.min_free_kbytes`), a program that asks for memory has to free some first. Hyprland's thread was seen compressing other programs' memory into zram:

```
zcomp_stream_get < zram_write_page < zram_bio_write < submit_bio < swap_writeout < shrink_folio_list < try_to_free_pages
```

The kernel lets real-time threads use half of the minimum before that (`ALLOC_MIN_RESERVE` in `mm/page_alloc.c`). Hyprland's thread is one, but Fedora's minimum of 66 MiB is gone in milliseconds. With 512 MiB, Hyprland rarely had to free anything.

| `vm.min_free_kbytes` | Runs | Worst cursor gap in each run, ms | Median |
|---|---|---|---|
| 67584 (default) | 8 | 17, 19, 191, 1081, 1198, 1496, 1552, 3769 | 1140 |
| 524288 | 7 | 17, 27, 149, 154, 268, 284, 415 | 154 |
| 1048576 | 4 | 52, 249, 260, 320 | 254 |

All with zram's zstd, `vm.watermark_scale_factor` 500, Hyprland at real-time priority and 2 GiB reserved for the session.

## Cause 2: another program holds a graphics buffer's lock

Hyprland waits in the xe driver for a buffer it shares with an app, such as the app's window:

```
drm_exec_lock_contended < drm_exec_lock_obj < drm_gpuvm_exec_lock < xe_validation_exec_lock < xe_exec_ioctl
```

Captures of every thread and CPU during such waits show how it comes about:

1. The xe driver gives graphics memory back when the kernel asks (`xe_shrinker_scan`), by copying buffers into memory that can be swapped. The kernel's background thread was seen doing it, and waiting for the GPU while it did: `dma_fence_default_wait < xe_bo_move < ttm_bo_shrink < xe_bo_shrink`. It isn't aware of control groups, so the session's reservation doesn't protect graphics buffers.
2. An app that draws next needs its buffers back. It locks all of them, the shared one included, and allocates memory for the copy (`ttm_tt_restore < xe_vm_validate_rebind < xe_exec_ioctl`). Ghostty's renderer and ChatGPT were both seen here.
3. Memory is short, so that allocation has to free some first, and the app compresses other programs' memory while it holds the locks: `zram_write_page < try_to_free_pages < ttm_pool_alloc_page < ttm_tt_restore`.

Hyprland waits for the whole of step 3. A larger reserve shortens it, but doesn't end it: with 512 MiB, nearly every stall over 100 ms was this one, up to 403 ms.

## What didn't help

- **lz4 instead of zstd for zram:** with the 512 MiB reserve, the median cursor gap was 177 ms against 276 ms over 4 runs each, with overlapping ranges. Not enough to give up zstd's better compression.
- **Limiting builds to half of the memory with `MemoryHigh`:** stalls of up to 481 ms remained.

## Not tried

- **`PR_SET_IO_FLUSHER`** keeps a thread's allocations from starting I/O, writes to zram included. It needs `CAP_SYS_RESOURCE`, and programs Hyprland starts would inherit it. The reserve does the same job without either.
