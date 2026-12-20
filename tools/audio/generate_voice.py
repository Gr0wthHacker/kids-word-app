#!/usr/bin/env python3
"""Synthesize every voice clip in tools/audio/audio_manifest.json with Kokoro (Apache 2.0)
via kokoro-onnx, then trim, normalize and encode to Ogg Vorbis in assets/audio/voice/.

Usage: generate_voice.py <model.onnx> <voices.bin> [--workers N] [--only ID,ID]
Clips that already exist are skipped, so the script can be re-run after edits.
"""
import argparse, json, os, subprocess, sys, tempfile
from concurrent.futures import ProcessPoolExecutor
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "voice")
# Bun's voice: an even mix of Kokoro's af_heart and af_bella (Jack's pick, Dec 20).
# LARK_VOICE takes one voice name or two joined by "+" for an even mix.
VOICE_NAME = os.environ.get("LARK_VOICE", "af_heart+af_bella")
VOICE = None
# Jack picked af_heart at about 0.92 from a side-by-side test (Dec 2026). Slowing Kokoro much
# further makes it sound smeared, so single words and sounds are only a touch slower.
SPEED = {"word": 0.9, "letter_name": 0.85, "letter_sound": 0.9, "grapheme_sound": 0.9,
         "sentence": 0.92, "prompt": 0.92}
VOWELS = set("æɛɪɑʌəiuoeaɔʊAIOWYɚɜ")

# Kokoro's one-letter diphthong tokens come out clipped (about 0.22 s); the IPA pairs are full.
DIPHTHONGS = {"A": "eɪ", "I": "aɪ", "O": "oʊ", "W": "aʊ", "Y": "ɔɪ"}

def stressed(ph):
    """An unstressed lone vowel comes out clipped (about 0.18 s for "æ"); primary stress
    gives a full, clear vowel. A held consonant like "sss" needs more repeats to last."""
    ph = "".join(DIPHTHONGS.get(c, c) for c in ph)
    if len(ph) >= 2 and len(set(ph)) == 1:
        return ph[0] * 6
    if "ˈ" in ph:
        return ph
    if ph.endswith("ə"):
        return ph  # "tə": keep the schwa light so the consonant leads ("t", not "tuh")
    for i, ch in enumerate(ph):
        if ch in VOWELS:
            return ph[:i] + "ˈ" + ph[i:]
    return ph

_k = None
def _init(model, voices):
    global _k
    import onnxruntime as ort  # noqa: F401
    from kokoro_onnx import Kokoro
    _k = Kokoro(model, voices)
    global VOICE
    parts = VOICE_NAME.split("+")
    VOICE = parts[0] if len(parts) == 1 else sum(_k.get_voice_style(p) for p in parts) / len(parts)

def trim_normalize(s, sr):
    s = np.asarray(s, dtype=np.float32)
    thr = 0.012 * (np.abs(s).max() or 1.0)
    idx = np.where(np.abs(s) > thr)[0]
    if len(idx):
        a = max(0, idx[0] - int(0.03 * sr)); b = min(len(s), idx[-1] + int(0.08 * sr))
        s = s[a:b]
    peak = np.abs(s).max() or 1.0
    s = s / peak * 0.89  # about -1 dB peak
    fade = min(len(s) // 4, int(0.01 * sr))
    if fade > 0:
        s[:fade] *= np.linspace(0, 1, fade); s[-fade:] *= np.linspace(1, 0, fade)
    pad = np.zeros(int(0.04 * sr), dtype=np.float32)
    return np.concatenate([pad, s, pad])

def make(item):
    cid, spec = item
    import soundfile as sf
    dst = os.path.join(OUT, cid + ".ogg")
    if os.path.exists(dst):
        return cid, "skip", 0.0
    kind = spec.get("kind", "word")
    if "phonemes" in spec:
        s, sr = _k.create(stressed(spec["phonemes"]), voice=VOICE, speed=SPEED[kind], lang="en-us", is_phonemes=True)
    else:
        text = spec["text"]
        if kind == "word" and not text.endswith((".", "!", "?")):
            text = text + "."
        s, sr = _k.create(text, voice=VOICE, speed=SPEED[kind], lang="en-us")
    s = trim_normalize(s, sr)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as t:
        sf.write(t.name, s, sr)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", t.name, "-ac", "1", "-ar", "24000",
                        "-c:a", "libvorbis", "-q:a", "4", dst], check=True)
        os.unlink(t.name)
    return cid, "ok", len(s) / sr

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("model"); ap.add_argument("voices")
    ap.add_argument("--workers", type=int, default=2)
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    manifest = json.load(open(os.path.join(ROOT, "tools", "audio", "audio_manifest.json")))
    os.makedirs(OUT, exist_ok=True)
    items = sorted(manifest.items())
    if a.only:
        keep = set(a.only.split(","))
        items = [i for i in items if i[0] in keep]
    os.environ.setdefault("OMP_NUM_THREADS", "1")
    done = 0
    with ProcessPoolExecutor(a.workers, initializer=_init, initargs=(a.model, a.voices)) as ex:
        for cid, status, dur in ex.map(make, items, chunksize=8):
            done += 1
            if done % 100 == 0:
                print(f"{done}/{len(items)}", flush=True)
    print("finished", done)

if __name__ == "__main__":
    main()
