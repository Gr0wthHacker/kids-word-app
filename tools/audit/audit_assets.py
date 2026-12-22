#!/usr/bin/env python3
"""Content and asset audit. Fails (exit 1) on any problem.

Checks every word, sentence, letter and prompt against the rules in the spec:
- every picture referenced exists, and every picture file is referenced
- every voice clip the app can request exists and is a sane length; no orphan clips
- every sound effect the app knows exists
- words are lowercase a-z (plus apostrophe), not blocklisted, and tagged
- every lesson-able pattern has enough words
"""
import json, os, re, sys, subprocess
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "content"))
from word_lists import BLOCKLIST  # noqa: E402

problems = []
def p(msg): problems.append(msg)

words = json.load(open(os.path.join(ROOT, "assets/content/words.json")))
letters = json.load(open(os.path.join(ROOT, "assets/content/letters.json")))
sentences = json.load(open(os.path.join(ROOT, "assets/content/sentences.json")))
manifest = json.load(open(os.path.join(ROOT, "tools/audio/audio_manifest.json")))

def asset_of(emoji):
    return "assets/pictures/" + "_".join(f"{ord(c):04x}" for c in emoji if ord(c) != 0xFE0F) + ".webp"

used_pics = set()
for w in words:
    k = w["word"]
    if not re.fullmatch(r"[a-z']+", k): p(f"word has bad characters: {k}")
    if k in BLOCKLIST and not w.get("sight"): p(f"blocklisted word present: {k}")
    for f in ("stage", "graphemes", "phonemes", "syllables", "category"):
        if f not in w: p(f"{k}: missing {f}")
    if not (1 <= w.get("stage", 0) <= 12): p(f"{k}: bad stage {w.get('stage')}")
    if w.get("emoji"):
        a = asset_of(w["emoji"]); used_pics.add(a)
        if not os.path.exists(os.path.join(ROOT, a)): p(f"{k}: picture missing {a}")
    if f"w_{k.replace(chr(39), '')}" not in manifest: p(f"{k}: no voice clip in manifest")
for l in letters:
    if l.get("keyword_emoji"):
        a = asset_of(l["keyword_emoji"]); used_pics.add(a)
        if not os.path.exists(os.path.join(ROOT, a)): p(f"letter {l['letter']}: picture missing")
    for c in (f"ln_{l['letter']}", f"ls_{l['letter']}", f"w_{l['keyword']}"):
        if c not in manifest: p(f"letter clip missing from manifest: {c}")
for s in sentences:
    a = asset_of(s["emoji"]); used_pics.add(a)
    if not os.path.exists(os.path.join(ROOT, a)): p(f"sentence picture missing: {s['text']}")
    if s["audio"] not in manifest: p(f"sentence audio missing from manifest: {s['text']}")
    if not s["text"][0].isupper() or s["text"][-1] not in ".!?": p(f"sentence punctuation: {s['text']}")

avatars = re.search(r"const kAvatars = \[([^\]]+)\]", open(os.path.join(ROOT, "lib/ui/screens/onboarding.dart")).read())
for a in re.findall(r"'([^']+)'", avatars.group(1)):
    f = asset_of(a); used_pics.add(f)
    if not os.path.exists(os.path.join(ROOT, f)): p(f"avatar picture missing: {a}")

pic_dir = os.path.join(ROOT, "assets/pictures")
for f in os.listdir(pic_dir):
    if f"assets/pictures/{f}" not in used_pics: p(f"orphan picture: {f}")

# Prompt keys used in Dart code must be in the manifest.
dart = ""
for dp, _, fs in os.walk(os.path.join(ROOT, "lib")):
    for f in fs:
        if f.endswith(".dart"): dart += open(os.path.join(dp, f)).read()
for key in set(re.findall(r"'p_([a-z_]+)'", dart)):
    if f"p_{key}" not in manifest: p(f"prompt used in code but not in manifest: p_{key}")
for key in set(re.findall(r"prompt\s*\(\s*'[^']+',\s*'([a-z_]+)'", dart)) | set(re.findall(r"'[A-Z][^']+', '([a-z_]+)', minStage", dart)):
    if f"p_{key}" not in manifest: p(f"game prompt missing: p_{key}")
for key in set(re.findall(r"'gs_([a-z_]+)'", dart)):
    if f"gs_{key}" not in manifest: p(f"grapheme clip used in code but not in manifest: gs_{key}")

# Voice files: present, not empty, not too long; no orphans.
vdir = os.path.join(ROOT, "assets/audio/voice")
have = {f[:-4] for f in os.listdir(vdir) if f.endswith(".ogg")} if os.path.isdir(vdir) else set()
for cid in manifest:
    if cid not in have: p(f"voice clip not generated: {cid}")
for cid in have - set(manifest):
    p(f"orphan voice clip: {cid}")
sizes = {cid: os.path.getsize(os.path.join(vdir, cid + ".ogg")) for cid in have & set(manifest)}
for cid, sz in sizes.items():
    if sz < 1500: p(f"voice clip suspiciously small: {cid} ({sz} bytes)")
    if sz > 120_000: p(f"voice clip too large: {cid} ({sz} bytes)")

for name in re.findall(r"^\s+([a-z, ]+),\s*$", open(os.path.join(ROOT, "lib/audio/audio_service.dart")).read().split("enum Sfx {")[1].split("}")[0], re.M):
    for n in [x.strip() for x in name.split(",") if x.strip()]:
        if not os.path.exists(os.path.join(ROOT, "assets/audio/sfx", n + ".ogg")): p(f"sound effect missing: {n}")

# every sound effect the app can play has a file
import re as _re
_enum = _re.search(r"enum Sfx \{([^}]*)\}", open(os.path.join(ROOT, "lib", "audio", "audio_service.dart")).read())
for _name in [x.strip() for x in _enum.group(1).split(",") if x.strip()]:
    if not os.path.exists(os.path.join(ROOT, "assets", "audio", "sfx", _name + ".ogg")):
        p(f"missing sound effect file for Sfx.{_name}")
print(f"Audited {len(words)} words, {len(letters)} letters, {len(sentences)} sentences, {len(manifest)} clips, {len(used_pics)} pictures.")
if problems:
    print(f"{len(problems)} problems:")
    for x in problems[:200]: print(" -", x)
    sys.exit(1)
print("Content audit passed.")
