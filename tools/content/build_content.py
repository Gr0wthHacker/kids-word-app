#!/usr/bin/env python3
"""Build Letterlark content JSON from the curated lists.

Outputs (into app/assets/content/):
  words.json      every word with tags
  letters.json    the 26 letters with order, sounds and keywords
  sentences.json  decodable sentences with pictures
  audio_manifest.json  every clip the app needs, with the text/phonemes to synthesize
Also writes tools/content/report.md with counts and everything filtered out.
"""
import json, re, sys, os, hashlib
from collections import defaultdict, Counter
sys.path.insert(0, os.path.dirname(__file__))
import cmudict
from wordfreq import zipf_frequency
from word_lists import PATTERNS, DOLCH, PICTURE_VOCAB, BLOCKLIST, LISTEN_VOCAB
from emoji_map import EMOJI
from sentences_src import SENTENCES

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "content")
os.makedirs(OUT, exist_ok=True)
CMU = cmudict.dict()

# Pictures that are not good enough for a 3-6 year old to name exactly.
WEAK_PICTURES = set("""mole fig plum jam skull fight blade tail turn curl loop high dry mud dirt soil ground floor
 tape kit sack pipe lid deck neck chin tank skip spin smell steam coal noise round joy perch purr sport hood lung
 head lace tile bib wig tube cot lip lips cute dove orangutan mammoth sauropod trex bison badger flight bank film
 spray sweep speak throw count shout loud sound dream fry gown growl boil point hay clay play gem dime quiz
 north drip wish dish cash money float foam dawn lawn crawl jaw draw sauce brain ox dot cook farm park town
 stick morning goodbye picture letter children farmer birthday hug wink smile think laugh kiss sneeze
 hose pump cone cream desk table napkin towel tool ham gum toast yam top
 barn button cave dive fern fog garden grass jug pocket nail noon oil path porch jelly puppet shy zip spring""".split())

# Words that are the same picture idea; never shown together as choices.
SYNONYMS = [
    {"cat", "kitty", "kitten", "purr"}, {"dog", "puppy", "pup"}, {"rabbit", "bunny"}, {"horse", "pony", "foal"},
    {"hen", "chicken", "rooster"}, {"cup", "mug", "tea"}, {"bike", "bicycle"}, {"cab", "taxi"}, {"sea", "wave"},
    {"stone", "rock"}, {"log", "wood"}, {"bug", "caterpillar", "worm"}, {"lamb", "sheep"}, {"cupcake", "muffin"},
    {"bread", "toast", "bun"}, {"cake", "birthday"}, {"lemon", "lime"}, {"moon", "night"}, {"sun", "summer"},
    {"snow", "snowflake", "winter"}, {"frog", "toad"}, {"jet", "airplane"}, {"meat", "ham"}, {"pea", "peas"},
    {"bean", "beans"}, {"grape", "grapes"}, {"teeth", "tooth"}, {"foot", "feet"}, {"car", "jeep"},
    {"house", "home"}, {"bird", "robin"}, {"plate", "tray", "dish"}, {"flower", "garden", "spring"},
    {"beach", "sand", "shore", "sandbox"}, {"bulb", "lamp", "light"}, {"seed", "grass", "lawn"},
    {"candy", "gum"}, {"bowl", "soup"}, {"ring", "bell"}, {"barn", "cabin"}, {"hill", "mountain"},
    {"tub", "bathtub", "bath"}, {"note", "song", "tune", "music"}, {"cone", "cream"}, {"jelly", "pudding"},
    {"pumpkin", "orange"}, {"coat", "jacket"}, {"mitten", "gloves"}, {"skirt", "dress"}, {"van", "bus"},
    {"crib", "bed"}, {"desk", "table", "chair"}, {"saw", "hammer", "tool"}, {"pocket", "jeans"},
    {"crab", "claw"}, {"bee", "hive"}, {"pond", "duck"}, {"glass", "milk"}, {"straw", "drink"},
]
SYN_GROUP = {}
for i, g in enumerate(SYNONYMS):
    for w in g:
        SYN_GROUP[w] = i

GRAPHEMES = ["tch", "dge", "igh", "sh", "ch", "th", "wh", "ph", "ck", "ng", "qu", "ai", "ay", "ee", "ea", "oa",
             "ow", "oo", "ou", "oi", "oy", "aw", "au", "ar", "or", "er", "ir", "ur", "ff", "ll", "ss", "zz", "kn", "wr"]
VOWELS = set("aeiou")

def segment(word):
    out, i = [], 0
    w = word.lower()
    while i < len(w):
        for g in GRAPHEMES:
            if w.startswith(g, i):
                out.append(g); i += len(g); break
        else:
            out.append(w[i]); i += 1
    return out

ARPA_VOWELS = {"AA", "AE", "AH", "AO", "AW", "AY", "EH", "ER", "EY", "IH", "IY", "OW", "OY", "UH", "UW"}

def pron(word):
    p = CMU.get(word.lower())
    return p[0] if p else None

def syllables(p):
    return sum(1 for ph in p if ph.rstrip("012") in ARPA_VOWELS)

def rhyme_key(p):
    # from the last stressed vowel (or last vowel) to the end, stress removed
    idx = None
    for i, ph in enumerate(p):
        if ph[-1] in "12":
            idx = i
    if idx is None:
        for i, ph in enumerate(p):
            if ph.rstrip("012") in ARPA_VOWELS:
                idx = i
    if idx is None:
        return None
    return "-".join(ph.rstrip("012") for ph in p[idx:])

def first_phoneme(p):
    return p[0].rstrip("012")

def last_phoneme(p):
    return p[-1].rstrip("012")

def medial_vowel(p):
    for ph in p:
        if ph.rstrip("012") in ARPA_VOWELS:
            return ph.rstrip("012")
    return None

def rime_spelling(word):
    m = re.search(r"([aeiouy]+[^aeiouy]*e?)$", word)
    return m.group(1) if m else word

def words_of(s):
    return [w.strip() for w in s.split() if w.strip()]

report = defaultdict(list)
entries = {}

def add(word, *, stage, pattern=None, sight=None, picture_only=False):
    w = word.strip()
    if not w:
        return
    key = w.lower()
    if key in BLOCKLIST and not sight:
        report["blocked"].append(key); return
    if key in ("christmas", "santa", "claus"):
        report["blocked"].append(key); return
    p = pron(key)
    if p is None and key not in ("don't",):
        report["not_in_dictionary"].append(key); return
    z = zipf_frequency(key, "en")
    if not sight and not picture_only and z < 2.6:
        report["too_rare"].append(f"{key} ({z:.2f})"); return
    e = entries.get(key)
    if e is None:
        e = entries[key] = {"word": key, "stage": 99, "patterns": [], "sight": None, "freq": round(z, 2), "_listen": 99}
    if picture_only:
        e["_listen"] = min(e["_listen"], stage)
    else:
        e["stage"] = min(e["stage"], stage)
    if pattern and pattern not in e["patterns"]:
        e["patterns"].append(pattern)
    if sight and not e["sight"]:
        e["sight"] = sight

for pattern, (stage, text) in PATTERNS.items():
    for w in words_of(text):
        add(w, stage=stage, pattern=pattern)

SIGHT_STAGE = {"pre_primer": 3, "primer": 5, "first": 7, "second": 9, "third": 11, "nouns": 6}
for level, text in DOLCH.items():
    for w in words_of(text):
        add(w.lower(), stage=SIGHT_STAGE[level], sight=level)

for w in words_of(PICTURE_VOCAB):
    if w in EMOJI:
        add(w, stage=1, picture_only=True)
    else:
        report["picture_vocab_without_picture"].append(w)

for w in words_of(LISTEN_VOCAB):
    add(w, stage=2, picture_only=True)
    entries.get(w, {}).setdefault("category", "describing")

# Plurals of picturable decodable nouns: cats, dogs, ships ...
for key in list(entries):
    e = entries[key]
    if not e["patterns"] or key not in EMOJI:
        continue
    pl = key + ("es" if re.search(r"(s|x|z|sh|ch)$", key) else "s")
    if pl in CMU and pl not in entries and zipf_frequency(pl, "en") >= 2.6 and pl not in BLOCKLIST:
        add(pl, stage=max(e["stage"], 7), pattern="suffix_s")
        entries[pl]["plural_of"] = key

# Tag everything
for key, e in entries.items():
    if e["stage"] == 99:
        e["stage"] = e["_listen"]
    e.pop("_listen", None)
    p = pron(key) or ["D", "OW1", "N", "T"]
    e["graphemes"] = segment(key)
    e["phonemes"] = [ph.rstrip("012") for ph in p]
    e["syllables"] = syllables(p) if key != "don't" else 1
    e["rhyme"] = rhyme_key(p)
    e["rime"] = rime_spelling(key)
    e["first_sound"] = first_phoneme(p)
    e["last_sound"] = last_phoneme(p)
    e["vowel"] = medial_vowel(p)
    pic = EMOJI.get(key)
    if pic and key not in WEAK_PICTURES:
        e["emoji"] = pic
    else:
        e["emoji"] = None
    e["syn"] = SYN_GROUP.get(key)
    # decodable: spelled by its pattern (not sight-only, not picture-only vocab)
    e["decodable"] = bool(e["patterns"])
    # picture vocab default stage: words used for listening games only (stage 1)
    if not e["patterns"] and not e["sight"]:
        e["listen_only"] = True

# category from a small hand map for picture words
CATEGORIES = {
    "animals": "ant bat bear bee beetle bird bug butterfly camel cat caterpillar chicken cow crab crocodile deer dog dolphin duck eagle elephant fish flamingo fly fox frog giraffe goat gorilla hamster hedgehog hippo horse kangaroo koala ladybug leopard lion lizard llama lobster monkey mouse octopus otter owl panda parrot peacock penguin pig poodle rabbit raccoon ram rhino rooster seal shark sheep shrimp skunk sloth snail snake spider squid squirrel swan tiger turkey turtle unicorn whale wolf worm zebra dinosaur beaver hen chick lamb yak puppy kitten kitty bunny pony donkey goose jellyfish moth pup cub toad crow robin foal mule chipmunk dragon mice",
    "food": "apple avocado bacon bagel banana bread broccoli burger butter cake candy carrot cheese cherry chestnut coconut cookie corn croissant cucumber cupcake donut egg eggplant fries garlic grapes grape honey kiwi lemon lettuce lollipop mango melon milk mushroom noodles olive onion orange pancakes peach peanut pear peas pea pepper pie pineapple pizza popcorn potato pretzel pumpkin rice salad sandwich soup strawberry taco tea tomato waffle watermelon juice pudding hotdog muffin lime nut beans bean jelly meat toast beef yam cream ham bun gum snack slice",
    "things": "ball balloon bike book boat box bus car crayon doll drum gift kite puzzle robot rocket teddy train truck yoyo blocks top wagon trumpet guitar violin piano bell bed chair clock couch cup door fork key lamp mirror pan pen pencil plate scissors soap sponge table toothbrush umbrella vase window bucket basket broom candle magnet ladder hammer map pin tent jar jug mug net sled flag lock phone rope bone spoon dice flute horn tub bathtub laptop ticket button pocket napkin skate crib brick bowl tray coin towel cube fan van cab taxi jet ship sax web nail chain wheel tool hook gong airplane ambulance anchor helicopter tractor bicycle scooter skateboard jeep cart yarn card dart straw mask desk vest bulb shelf pill ramp pump glass clip plug string swing sink game prize hose globe stove sail mail pail toy coin",
    "clothes": "bag boot cap coat dress gloves hat jeans mitten shirt shoe sock scarf crown glasses ring watch skirt jacket",
    "body": "arm ear eye foot hand leg nose feet teeth tooth mouth knee face paw feather",
    "nature": "cloud fire flower leaf moon mountain rain rainbow rock snow star sun tree volcano wave cactus snowflake tornado comet planet island rose log wood stone seed night sky sea pond lake hill sand beach nest storm light vine pine oak fog ice sunset garden grass shell plant spring fern hive cone fire flame cave",
    "places": "house castle barn school bridge home road street zoo church jeep cabin camp bath path porch shore",
    "people": "baby boy girl king queen man clown nurse vet elf mother father sister brother",
    "colors": "red blue green yellow purple brown black white pink gray orange",
    "numbers": "one two three four five six seven eight nine ten",
    "shapes": "heart circle square triangle star",
}
for cat, text in CATEGORIES.items():
    for w in text.split():
        if w in entries and "category" not in entries[w]:
            entries[w]["category"] = cat
for e in entries.values():
    e.setdefault("category", "words")

# One owner per emoji unless the words are synonyms (synonyms never appear together as choices).
PRIMARY = {"🏖": "beach", "🐕": "dog", "🧺": "basket", "🐻": "bear", "🔔": "bell", "🧱": "brick", "⛵": "boat",
           "👦": "boy", "🪣": "bucket", "🦋": "butterfly", "🛒": "cart", "🐿": "squirrel", "⭕": "circle",
           "🐄": "cow", "🫏": "donkey", "🐘": "elephant", "👨": "man", "🔥": "fire", "👧": "girl", "🥅": "net",
           "🍇": "grapes", "🏠": "house", "🦵": "leg", "🦁": "lion", "🐁": "mouse", "🧻": "napkin",
           "🧑‍⚕️": "nurse", "🥜": "peanut", "🌳": "tree", "🍳": "pan", "🍕": "pizza", "🍿": "popcorn",
           "🛝": "swing", "🟥": "red", "🛣": "road", "🧵": "string", "⛄": "snowman",
           "🧸": "teddy", "🪀": "yoyo", "🧶": "yarn"}
by_emoji = defaultdict(list)
for key, e in entries.items():
    if e.get("emoji"):
        by_emoji[e["emoji"]].append(key)
for em, ws in by_emoji.items():
    if len(ws) < 2:
        continue
    groups = {SYN_GROUP.get(w) for w in ws}
    if None not in groups and len(groups) == 1:
        continue
    owner = PRIMARY.get(em) or max(ws, key=lambda w: (entries[w]["freq"], -len(w)))
    for w in ws:
        if w != owner and SYN_GROUP.get(w) is None or (w != owner and SYN_GROUP.get(w) != SYN_GROUP.get(owner)):
            entries[w]["emoji"] = None
            report["picture_given_to_other_word"].append(f"{w}->{owner}")

# Audit checks
problems = []
emoji_owner = {}
for key, e in sorted(entries.items()):
    if e["emoji"]:
        emoji_owner.setdefault(e["emoji"], []).append(key)
for em, ws in emoji_owner.items():
    if len(ws) > 1:
        groups = {SYN_GROUP.get(w) for w in ws}
        if None in groups or len(groups) > 1:
            problems.append(f"emoji {em} shared by {ws} without a synonym group")
for key, e in entries.items():
    if not re.fullmatch(r"[a-z']+", key):
        problems.append(f"bad spelling chars: {key}")

words = sorted(entries.values(), key=lambda e: (e["stage"], e["word"]))

# Letters
LETTER_ORDER = list("satpinmdgocke") + list("urhbfljvwxyzq")
LETTER_INFO = {
    "a": ("AE", "apple"), "b": ("B", "ball"), "c": ("K", "cat"), "d": ("D", "dog"), "e": ("EH", "egg"),
    "f": ("F", "fish"), "g": ("G", "goat"), "h": ("HH", "hat"), "i": ("IH", "insect"), "j": ("JH", "jam"),
    "k": ("K", "kite"), "l": ("L", "lion"), "m": ("M", "moon"), "n": ("N", "nest"), "o": ("AA", "octopus"),
    "p": ("P", "pig"), "q": ("K-W", "queen"), "r": ("R", "rabbit"), "s": ("S", "sun"), "t": ("T", "tiger"),
    "u": ("AH", "umbrella"), "v": ("V", "van"), "w": ("W", "whale"), "x": ("K-S", "fox"), "y": ("Y", "yoyo"),
    "z": ("Z", "zebra"),
}
LETTER_STAGE = {ch: (1 if i < 6 else 2) for i, ch in enumerate(LETTER_ORDER)}
letters = []
for i, ch in enumerate(LETTER_ORDER):
    snd, kw = LETTER_INFO[ch]
    if kw not in entries:
        add(kw, stage=1, picture_only=True)
        if entries[kw]["stage"] == 99: entries[kw]["stage"] = entries[kw].pop("_listen")
    letters.append({"letter": ch, "order": i, "stage": LETTER_STAGE[ch], "sound": snd, "keyword": kw,
                    "keyword_emoji": EMOJI.get(kw)})
    if not EMOJI.get(kw):
        problems.append(f"letter {ch} keyword {kw} has no picture")

# Sentences
sent_out = []
known = set(entries)
for s, pic in SENTENCES:
    toks = re.findall(r"[A-Za-z']+", s)
    missing = [t for t in toks if t.lower() not in known and t != "I"]
    stage = max([entries[t.lower()]["stage"] for t in toks if t.lower() in entries] + [3])
    pem = (entries.get(pic) or {}).get("emoji") or EMOJI.get(pic)
    if not pem or pic in WEAK_PICTURES:
        problems.append(f"sentence picture missing: {s} ({pic})")
        continue
    sent_out.append({"text": s, "words": toks, "picture": pic, "emoji": pem, "stage": max(stage, 6),
                     "unknown_words": missing})
# Templated "I see a X." / "This is a X." sentences for picture nouns that decode
def article(w):
    return "an" if w[0] in "aeiou" else "a"
NO_ARTICLE = set("""corn milk night rain snow sand beans beef meat sea sky soap tea wood popcorn honey rice spring
 home water fire grass juice bread butter cheese candy jelly fog oil salad soup noodles fries pancakes peas grapes cereal
 pasta gum""".split())
templ = ["I see {a} {w}.", "This is {a} {w}.", "Look at the {w}.", "Here is {a} {w}.", "It is {a} {w}."]
for e in words:
    if e["emoji"] and e["decodable"] and e["word"] not in ("home",) and e["category"] in ("animals", "food", "things", "clothes", "nature", "places"):
        # Mass nouns and plurals take no "a": "Look at the milk", never "Here is a milk".
        t = "Look at the {w}." if e["word"] in NO_ARTICLE else templ[int(hashlib.md5(e["word"].encode()).hexdigest(), 16) % len(templ)]
        text = t.format(a=article(e["word"]), w=e["word"])
        text = text[0].upper() + text[1:]
        sent_out.append({"text": text, "words": re.findall(r"[A-Za-z']+", text), "picture": e["word"], "emoji": e["emoji"],
                         "stage": max(e["stage"], 6), "unknown_words": [], "templated": True})
seen = set(); dedup = []
for s in sent_out:
    if s["text"] not in seen:
        seen.add(s["text"]); dedup.append(s)
sent_out = dedup
for s in sent_out:
    if s["unknown_words"]:
        # add as listen words so audio exists and they can be tapped
        for t in s["unknown_words"]:
            report["sentence_words_added"].append(t.lower())
            add(t.lower(), stage=12, picture_only=True)
            e = entries[t.lower()]
            if e.get("stage") == 99: e["stage"] = e.pop("_listen", 12)
            e.pop("_listen", None)
            p = pron(t.lower())
            if p:
                e.update(graphemes=segment(t.lower()), phonemes=[ph.rstrip("012") for ph in p],
                         syllables=syllables(p), rhyme=rhyme_key(p), rime=rime_spelling(t.lower()),
                         first_sound=first_phoneme(p), last_sound=last_phoneme(p), vowel=medial_vowel(p),
                         emoji=None, syn=None, decodable=False, listen_only=True, category="words")
    del s["unknown_words"]
words = sorted(entries.values(), key=lambda e: (e["stage"], e["word"]))
for e in words:
    for k in [k for k, v in e.items() if v is None or v is False or (isinstance(v, list) and not v)]:
        del e[k]

# Audio manifest: id -> text spec. Kokoro synthesizes each.
audio = {}
def clip(cid, text=None, phonemes=None, kind="word"):
    audio[cid] = {k: v for k, v in {"text": text, "phonemes": phonemes, "kind": kind}.items() if v}
for e in words:
    clip(f"w_{e['word'].replace(chr(39), '')}", text=e["word"])
# Letter names and sounds (misaki/Kokoro IPA)
LETTER_SOUND_IPA = {
    "a": "æ", "b": "bə", "c": "kə", "d": "də", "e": "ɛ", "f": "fff", "g": "ɡə", "h": "hə", "i": "ɪ", "j": "ʤə",
    "k": "kə", "l": "lll", "m": "mmm", "n": "nnn", "o": "ɑ", "p": "pə", "q": "kwə", "r": "ɹɹɹ", "s": "sss", "t": "tə",
    "u": "ʌ", "v": "vvv", "w": "wə", "x": "ks", "y": "jə", "z": "zzz",
}
for L in letters:
    ch = L["letter"]
    clip(f"ln_{ch}", text=ch.upper() if ch != "a" else "A.", kind="letter_name")
    clip(f"ls_{ch}", phonemes=LETTER_SOUND_IPA[ch], kind="letter_sound")
    # Whole sentences that name the letter, so a child hears "the letter G", not a bare sound.
    U = ch.upper()
    for cid, text in {
        "fl": f"Find the letter {U}!",
        "bp": f"Pop the balloons with the letter {U}!",
        "fs": f"Which picture starts with the letter {U}?",
        "sw": f"starts with the letter {U}.",
        "tb": f"Trace a big {U}.",
        "tl": f"Now trace a little {U}.",
    }.items():
        clip(f"{cid}_{ch}", text=text, kind="prompt")
# digraph / team sounds for Sound Train
GRAPHEME_IPA = {"sh": "ʃʃʃ", "ch": "ʧə", "th": "θθθ", "wh": "wə", "ck": "kə", "ng": "ŋŋ", "qu": "kwə", "ai": "A",
                "ay": "A", "ee": "i", "ea": "i", "oa": "O", "ow": "O", "oo": "u", "ou": "W", "oi": "Y", "oy": "Y",
                "aw": "ɔ", "au": "ɔ", "oo_short": "ʊ", "ow_cow": "W", "y_long_i": "I", "ar": "ɑɹ", "or": "ɔɹ", "er": "ɜɹ", "ir": "ɜɹ", "ur": "ɜɹ", "igh": "I",
                "ff": "fff", "ll": "lll", "ss": "sss", "zz": "zzz", "tch": "ʧə", "dge": "ʤə", "ph": "fff", "kn": "nnn",
                "wr": "ɹɹɹ"}
for g, ipa in GRAPHEME_IPA.items():
    clip(f"gs_{g}", phonemes=ipa, kind="grapheme_sound")
for s in sent_out:
    s["audio"] = "s_" + hashlib.md5(s["text"].encode()).hexdigest()[:10]
    clip(s["audio"], text=s["text"], kind="sentence")

from prompts import PROMPTS
for pid, text in PROMPTS.items():
    clip(f"p_{pid}", text=text, kind="prompt")

with open(os.path.join(OUT, "words.json"), "w") as f:
    json.dump(words, f, ensure_ascii=False, separators=(",", ":"))
with open(os.path.join(OUT, "letters.json"), "w") as f:
    json.dump(letters, f, ensure_ascii=False, indent=1)
with open(os.path.join(OUT, "sentences.json"), "w") as f:
    json.dump(sent_out, f, ensure_ascii=False, separators=(",", ":"))
with open(os.path.join(ROOT, "tools", "audio", "audio_manifest.json"), "w") as f:
    json.dump(audio, f, ensure_ascii=False, indent=0)
emojis = sorted({e["emoji"] for e in words if e.get("emoji")} | {L["keyword_emoji"] for L in letters if L["keyword_emoji"]} | {s["emoji"] for s in sent_out})
with open(os.path.join(ROOT, "tools", "content", "emoji_needed.json"), "w") as f:
    json.dump(emojis, f, ensure_ascii=False)

stage_counts = Counter(e["stage"] for e in words)
with open(os.path.join(ROOT, "tools", "content", "report.md"), "w") as f:
    f.write("# Content build report\n\n")
    f.write(f"Words: {len(words)}\n\nWith pictures: {sum(1 for e in words if e.get('emoji'))}\n\n")
    f.write(f"Decodable: {sum(1 for e in words if e.get('decodable'))}\n\nSight words: {sum(1 for e in words if e.get('sight'))}\n\n")
    f.write(f"Sentences: {len(sent_out)}\n\nAudio clips: {len(audio)}\n\nPictures: {len(emojis)}\n\n")
    f.write("Per stage: " + ", ".join(f"{k}: {v}" for k, v in sorted(stage_counts.items())) + "\n\n")
    for k, v in report.items():
        f.write(f"## {k} ({len(v)})\n\n{' '.join(sorted(set(v)))}\n\n")
    f.write(f"## Problems ({len(problems)})\n\n" + "\n".join(f"- {p}" for p in problems) + "\n")
print(open(os.path.join(ROOT, "tools", "content", "report.md")).read()[:3000])
sys.exit(1 if problems else 0)
