"""Remove the mark, wordmark and progress bar from the boot-splash mockup.

Fills a rectangle with the sky's gradient, interpolated between the columns on
either side, plus the fine detail (stars, grain) of a same-sized patch of sky
to its left, feathered into the surroundings.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

src, dst = sys.argv[1], sys.argv[2]
img = Image.open(src).convert("RGB")
a = np.asarray(img).astype(np.float32)

x0, x1, y0, y1 = 600, 1072, 250, 580
w = x1 - x0
left = np.median(a[y0:y1, x0 - 20:x0], axis=1)
right = np.median(a[y0:y1, x1:x1 + 20], axis=1)
t = np.linspace(0, 1, w)[None, :, None]
base = left[:, None, :] * (1 - t) + right[:, None, :] * t

# Detail from sky further left, with its own low frequencies removed.
px0 = x0 - w - 60
patch = img.crop((px0, y0, px0 + w, y1))
blur = np.asarray(patch.filter(ImageFilter.GaussianBlur(12))).astype(np.float32)
detail = np.asarray(patch).astype(np.float32) - blur
fill = np.clip(base + detail, 0, 255)

# Feather: weight 1 inside, falling to 0 over 24 px at the rectangle's edges.
f = 24
yy = np.minimum(np.arange(y1 - y0), np.arange(y1 - y0)[::-1])[:, None]
xx = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :]
mask = np.clip(np.minimum(yy, xx) / f, 0, 1)[..., None]

region = a[y0:y1, x0:x1]
a[y0:y1, x0:x1] = region * (1 - mask) + fill * mask
Image.fromarray(a.astype(np.uint8)).save(dst)
