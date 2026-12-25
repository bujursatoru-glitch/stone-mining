"""Memberi warna akhir pada tangkapan layar gim untuk gambar layar memuat (assets/ui/muat.jpg).
Pakai: python3 tools/buat_muat.py tangkapan.png"""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
im = Image.open(sys.argv[1]).convert("RGB").resize((1600, 900), Image.LANCZOS)
a = np.asarray(im).astype(np.float32) / 255
h, w, _ = a.shape
y, x = np.mgrid[0:h, 0:w].astype(np.float32); y /= h; x /= w
l = a @ np.array([.3, .59, .11], np.float32)
a = l[..., None] + (a - l[..., None]) * 1.18                       # sedikit lebih jenuh
a = np.clip(a, 0, 1); a = a * a * (3 - 2 * a) * .62 + a * .38        # kontras kurva S
langit = np.clip(1 - y / .50, 0, 1)[..., None]                       # langit: jingga dekat ufuk, biru tua di atas
hangat = np.array([1.12, .90, .66], np.float32); dingin = np.array([.60, .70, .84], np.float32)
a *= 1 + langit ** .5 * (hangat * (1 - langit) + dingin * langit - 1)
a *= np.array([1.06, .99, .90], np.float32)
s = np.exp(-(((x - .30) / .34) ** 2 + ((y - .40) / .22) ** 2))[..., None]  # pendar matahari rendah
a = 1 - (1 - np.clip(a, 0, 1)) * (1 - s * np.array([.34, .20, .07], np.float32))
v = np.clip(1.12 - ((x - .5) ** 2 * 1.5 + (y - .48) ** 2 * 1.7), .35, 1)[..., None]
o = Image.fromarray((np.clip(a * v, 0, 1) * 255).astype(np.uint8))
halus = o.filter(ImageFilter.GaussianBlur(14)); o = Image.blend(o, Image.fromarray(np.maximum(np.asarray(o), np.asarray(halus))), .25)
p = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "muat.jpg"); o.save(p, quality=86); print(os.path.getsize(p) // 1024, "KB")
