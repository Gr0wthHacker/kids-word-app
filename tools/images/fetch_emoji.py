#!/usr/bin/env python3
"""Download Noto Emoji 512px PNGs (Apache 2.0) for every picture the content uses,
downscale to 256px and save as WebP into assets/pictures/<codepoints>.webp."""
import json, os, sys, io, urllib.request
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
need = json.load(open(os.path.join(ROOT, "tools", "content", "emoji_needed.json")))
out = os.path.join(ROOT, "assets", "pictures"); os.makedirs(out, exist_ok=True)
cache = os.path.join(ROOT, "tools", "images", "cache"); os.makedirs(cache, exist_ok=True)
# Clone of https://github.com/googlefonts/noto-emoji (images are Apache 2.0). Pass its path as argv[1].
SRC = os.path.join(sys.argv[1] if len(sys.argv) > 1 else "/home/claude/googlefonts/noto-emoji", "2D", "png", "512")
def code(e):
    return "_".join(f"{ord(c):04x}" for c in e if ord(c) != 0xFE0F)
missing = []
for e in need:
    c = code(e); dst = os.path.join(out, c + ".webp")
    if os.path.exists(dst):
        continue
    raw = os.path.join(SRC, f"emoji_u{c}.png")
    if not os.path.exists(raw):
        missing.append((e, c)); continue
    im = Image.open(raw).convert("RGBA").resize((256, 256), Image.LANCZOS)
    im.save(dst, "WEBP", quality=88, method=6)
print("missing:", missing)
total = sum(os.path.getsize(os.path.join(out, f)) for f in os.listdir(out))
print(len(os.listdir(out)), "files", total // 1024, "KB")
sys.exit(1 if missing else 0)
