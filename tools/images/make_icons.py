#!/usr/bin/env python3
"""Builds Android launcher icons from the rendered Lark art in test/store/out
(run the store art test first). Writes legacy and adaptive icons."""
import os
from PIL import Image, ImageDraw
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "test/store/out")
RES = os.path.join(ROOT, "android/app/src/main/res")
icon = Image.open(os.path.join(OUT, "icon_512.png")).convert("RGBA")
fg = Image.open(os.path.join(OUT, "icon_foreground_432.png")).convert("RGBA")
# The foreground render has a plain background: make it transparent.
px = fg.load(); bg = px[0, 0]
for y in range(fg.height):
    for x in range(fg.width):
        r, g, b, a = px[x, y]
        if abs(r - bg[0]) < 6 and abs(g - bg[1]) < 6 and abs(b - bg[2]) < 6:
            px[x, y] = (0, 0, 0, 0)
sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
fg_sizes = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
for d, s in sizes.items():
    folder = os.path.join(RES, f"mipmap-{d}"); os.makedirs(folder, exist_ok=True)
    sq = icon.resize((s, s), Image.LANCZOS)
    mask = Image.new("L", (s * 4, s * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, s * 4 - 1, s * 4 - 1], radius=s * 4 // 5, fill=255)
    rounded = Image.new("RGBA", (s, s)); rounded.paste(sq, (0, 0), mask.resize((s, s), Image.LANCZOS))
    rounded.save(os.path.join(folder, "ic_launcher.png"))
    circle = Image.new("L", (s * 4, s * 4), 0); ImageDraw.Draw(circle).ellipse([0, 0, s * 4 - 1, s * 4 - 1], fill=255)
    rnd = Image.new("RGBA", (s, s)); rnd.paste(sq, (0, 0), circle.resize((s, s), Image.LANCZOS))
    rnd.save(os.path.join(folder, "ic_launcher_round.png"))
    fg.resize((fg_sizes[d], fg_sizes[d]), Image.LANCZOS).save(os.path.join(folder, "ic_launcher_foreground.png"))
any_dir = os.path.join(RES, "mipmap-anydpi-v26"); os.makedirs(any_dir, exist_ok=True)
xml = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
'''
for n in ("ic_launcher.xml", "ic_launcher_round.xml"):
    open(os.path.join(any_dir, n), "w").write(xml)
vals = os.path.join(RES, "values"); os.makedirs(vals, exist_ok=True)
open(os.path.join(vals, "ic_launcher_background.xml"), "w").write(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#6CC4FF</color>\n    <color name="launch_background">#FFF8EC</color>\n</resources>\n')
icon.save(os.path.join(ROOT, "store", "icon-512.png")) if os.path.isdir(os.path.join(ROOT, "store")) else None
print("icons written")
