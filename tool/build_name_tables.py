#!/usr/bin/env python3
"""Builds the offline station / train name tables for the non-Hindi languages.

    python tool/build_name_tables.py [--eval]

Inputs (assets/data):  stations.json, trains.json, stations_hi.json, trains_hi.json
Outputs (assets/data): stations_<lang>.json {CODE: name}, trains_<lang>.json {NUMBER: name}
                       for lang in gu, mr, bn, te, pa, or.

How a name is produced, best source first:
  1. Wikidata label for the station (property P5696 = station code) in that
     language, but only when Wikidata's Hindi label for the same item agrees with
     our Hindi table (guards against items matched to the wrong station).
  2. The existing Hindi name converted to the target script (Devanagari block ->
     target block, with per-script fixes: nasals, short e/o in Telugu, Gurmukhi
     addak, ...), using a hand-written word list for the most common railway
     words (Junction, Express, Passenger, ...).

Step 2 is an approximation: it reproduces the Hindi spelling in another script,
so it can differ from how locals spell a name. Native review is needed before a
language is marked `reviewed` in lib/utils/app_languages.dart.

Wikidata responses are cached in tool/.wikidata_names_cache.json (git-ignored).
"""
import difflib
import json
import os
import re
import sys
import unicodedata as ud
import urllib.parse
import urllib.request
from collections import Counter, defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, 'assets', 'data')
CACHE = os.path.join(ROOT, 'tool', '.wikidata_names_cache.json')
LANGS = ['gu', 'mr', 'bn', 'te', 'pa', 'or']

SPARQL = """
SELECT ?code ?hi ?gu ?mr ?bn ?te ?pa ?or WHERE {
  ?s wdt:P5696 ?code .
  OPTIONAL { ?s rdfs:label ?hi . FILTER(LANG(?hi) = "hi") }
  OPTIONAL { ?s rdfs:label ?gu . FILTER(LANG(?gu) = "gu") }
  OPTIONAL { ?s rdfs:label ?mr . FILTER(LANG(?mr) = "mr") }
  OPTIONAL { ?s rdfs:label ?bn . FILTER(LANG(?bn) = "bn") }
  OPTIONAL { ?s rdfs:label ?te . FILTER(LANG(?te) = "te") }
  OPTIONAL { ?s rdfs:label ?pa . FILTER(LANG(?pa) = "pa") }
  OPTIONAL { ?s rdfs:label ?or . FILTER(LANG(?or) = "or") }
}
"""


def fetch_wikidata():
    if os.path.exists(CACHE):
        return json.load(open(CACHE, encoding='utf-8'))
    url = 'https://query.wikidata.org/sparql?format=json&query=' + urllib.parse.quote(SPARQL)
    req = urllib.request.Request(url, headers={
        'Accept': 'application/sparql-results+json',
        'User-Agent': 'IndianRailNameDictionaryBuilder/1.0',
    })
    data = json.load(urllib.request.urlopen(req, timeout=180))
    json.dump(data, open(CACHE, 'w', encoding='utf-8'))
    return data


# --------------------------------------------------------------------------
# Devanagari -> other Indic scripts
# --------------------------------------------------------------------------
BASE = {'gu': 0x0A80, 'bn': 0x0980, 'pa': 0x0A00, 'or': 0x0B00, 'te': 0x0C00}
DEV0 = 0x0900
VIRAMA, NUKTA, ANUSVARA = '्', '़', 'ं'
CONSONANTS = {chr(c) for c in range(0x0915, 0x093A)}
# Nasal that goes with each varga, used where Bengali/Odia write "mb" not "m̐b".
VARGA_NASAL = {}
for letters, nasal in (('कखगघ', 'ङ'), ('चछजझ', 'ञ'), ('टठडढ', 'ण'), ('तथदध', 'न'), ('पफबभ', 'म')):
    for ch in letters:
        VARGA_NASAL[ch] = nasal

# Letters that need an explicit substitute because the offset target is empty
# or wrong for the sounds Hindi uses them for.
SUBST = {
    'bn': {'व': 'ब', 'ळ': 'ल', 'ऑ': 'अ', 'ॉ': '', 'ऍ': 'ए', 'ॅ': 'े', 'ऩ': 'न', 'ऱ': 'र', 'ऴ': 'ल'},
    'or': {'व': 'ब', 'ऑ': 'अ', 'ॉ': '', 'ऍ': 'ए', 'ॅ': 'े', 'ऩ': 'न', 'ऱ': 'र', 'ऴ': 'ळ'},
    'gu': {'ऩ': 'न', 'ऱ': 'र', 'ऴ': 'ळ'},
    'te': {'ऑ': 'ओ', 'ॉ': 'ो', 'ऍ': 'ए', 'ॅ': 'े', 'ऩ': 'न', 'ऱ': 'र', 'ऴ': 'ळ',
           'ए': 'ऎ', 'े': 'ॆ', 'ओ': 'ऒ', 'ो': 'ॊ', 'ँ': 'ं'},
    'pa': {'ष': 'श', 'ळ': 'ल', 'ऑ': 'ओ', 'ॉ': 'ो', 'ऍ': 'ए', 'ॅ': 'े', 'ऋ': 'रि', 'ृ': 'रि',
           'ऩ': 'न', 'ऱ': 'र', 'ऴ': 'ल'},
    'mr': {},
}
# Nukta is kept only where the script actually writes the letter that way.
NUKTA_OK = {
    'bn': set('डढय'), 'or': set('डढ'), 'pa': set('जखगफलस'), 'gu': set(), 'te': set(), 'mr': set('जफ'),
}


def _target_char(ch, lang):
    """Devanagari char -> char in target script via block offset (None if unassigned)."""
    cp = ord(ch)
    if not (DEV0 <= cp <= 0x097F):
        return ch
    t = chr(BASE[lang] + (cp - DEV0))
    try:
        ud.name(t)
    except ValueError:
        return None
    return t


# Hand-written forms of very common railway words (Hindi spelling -> native).
LEX = {
    'gu': {'जंक्शन': 'જંક્શન', 'हाल्ट': 'હોલ્ટ', 'हॉल्ट': 'હોલ્ટ', 'रोड': 'રોડ', 'सिटी': 'સિટી', 'टाउन': 'ટાઉન',
           'केबिन': 'કેબિન', 'पैसेंजर': 'પેસેન્જર', 'एक्सप्रेस': 'એક્સપ્રેસ', 'सुपरफास्ट': 'સુપરફાસ્ટ',
           'स्पेशल': 'સ્પેશિયલ', 'साप्ताहिक': 'સાપ્તાહિક', 'सेंट्रल': 'સેન્ટ્રલ', 'इंटरसिटी': 'ઇન્ટરસિટી',
           'न्यू': 'ન્યૂ', 'नई': 'નવી', 'फास्ट': 'ફાસ્ટ'},
    'mr': {'जंक्शन': 'जंक्शन', 'हाल्ट': 'हॉल्ट', 'पैसेंजर': 'पॅसेंजर', 'एक्सप्रेस': 'एक्सप्रेस',
           'सुपरफास्ट': 'सुपरफास्ट', 'स्पेशल': 'स्पेशल', 'साप्ताहिक': 'साप्ताहिक', 'सेंट्रल': 'सेंट्रल',
           'इंटरसिटी': 'इंटरसिटी', 'नई': 'नवी', 'न्यू': 'न्यू', 'केबिन': 'केबिन', 'छावनी': 'छावणी'},
    'bn': {'जंक्शन': 'জংশন', 'हाल्ट': 'হল্ট', 'हॉल्ट': 'হল্ট', 'रोड': 'রোড', 'सिटी': 'সিটি', 'टाउन': 'টাউন',
           'केबिन': 'কেবিন', 'पैसेंजर': 'প্যাসেঞ্জার', 'एक्सप्रेस': 'এক্সপ্রেস', 'सुपरफास्ट': 'সুপারফাস্ট',
           'स्पेशल': 'স্পেশাল', 'साप्ताहिक': 'সাপ্তাহিক', 'सेंट्रल': 'সেন্ট্রাল', 'इंटरसिटी': 'ইন্টারসিটি',
           'न्यू': 'নিউ', 'नई': 'নতুন', 'फास्ट': 'ফাস্ট'},
    'te': {'जंक्शन': 'జంక్షన్', 'हाल्ट': 'హాల్ట్', 'हॉल्ट': 'హాల్ట్', 'रोड': 'రోడ్', 'सिटी': 'సిటీ',
           'टाउन': 'టౌన్', 'केबिन': 'కేబిన్', 'पैसेंजर': 'పాసింజర్', 'एक्सप्रेस': 'ఎక్స్‌ప్రెస్',
           'सुपरफास्ट': 'సూపర్‌ఫాస్ట్', 'स्पेशल': 'స్పెషల్', 'साप्ताहिक': 'వీక్లీ', 'सेंट्रल': 'సెంట్రల్',
           'इंटरसिटी': 'ఇంటర్‌సిటీ', 'न्यू': 'న్యూ', 'नई': 'న్యూ', 'फास्ट': 'ఫాస్ట్'},
    'pa': {'जंक्शन': 'ਜੰਕਸ਼ਨ', 'हाल्ट': 'ਹਾਲਟ', 'हॉल्ट': 'ਹਾਲਟ', 'रोड': 'ਰੋਡ', 'सिटी': 'ਸਿਟੀ', 'टाउन': 'ਟਾਊਨ',
           'केबिन': 'ਕੈਬਿਨ', 'पैसेंजर': 'ਪੈਸੰਜਰ', 'एक्सप्रेस': 'ਐਕਸਪ੍ਰੈਸ', 'सुपरफास्ट': 'ਸੁਪਰਫਾਸਟ',
           'स्पेशल': 'ਸਪੈਸ਼ਲ', 'साप्ताहिक': 'ਹਫ਼ਤਾਵਾਰੀ', 'सेंट्रल': 'ਸੈਂਟਰਲ', 'इंटरसिटी': 'ਇੰਟਰਸਿਟੀ',
           'न्यू': 'ਨਿਊ', 'नई': 'ਨਵੀਂ', 'फास्ट': 'ਫਾਸਟ'},
    'or': {'जंक्शन': 'ଜଂସନ', 'हाल्ट': 'ହଲ୍ଟ', 'हॉल्ट': 'ହଲ୍ଟ', 'रोड': 'ରୋଡ', 'सिटी': 'ସିଟି', 'टाउन': 'ଟାଉନ',
           'केबिन': 'କେବିନ', 'पैसेंजर': 'ପ୍ୟାସେଞ୍ଜର', 'एक्सप्रेस': 'ଏକ୍ସପ୍ରେସ', 'सुपरफास्ट': 'ସୁପରଫାଷ୍ଟ',
           'स्पेशल': 'ସ୍ପେଶାଲ', 'साप्ताहिक': 'ସାପ୍ତାହିକ', 'सेंट्रल': 'ସେଣ୍ଟ୍ରାଲ', 'इंटरसिटी': 'ଇଣ୍ଟରସିଟି',
           'न्यू': 'ନ୍ୟୁ', 'नई': 'ନୂଆ', 'फास्ट': 'ଫାଷ୍ଟ'},
}
# Spelling variants in the Hindi table that mean the same word.
LEX_ALIASES = {'जंक्सन': 'जंक्शन', 'जक्शन': 'जंक्शन', 'जंकशन': 'जंक्शन', 'हाल्ट': 'हाल्ट', 'एक्सप्रेस्': 'एक्सप्रेस',
               'पैसेन्जर': 'पैसेंजर', 'पेसेंजर': 'पैसेंजर', 'सुपर': 'सुपर'}


OVERRIDES_PATH = os.path.join(ROOT, 'tool', 'name_overrides.json')


def load_overrides():
    """Reviewer corrections: {lang: {"words": {hindi_word: native}, "stations": {code: name}, "trains": {number: name}}}."""
    if not os.path.exists(OVERRIDES_PATH):
        return {}
    return json.load(open(OVERRIDES_PATH, encoding='utf-8'))


OVERRIDES = load_overrides()


def convert_word(word, lang, place=True):
    word = LEX_ALIASES.get(word, word)
    ow = OVERRIDES.get(lang, {}).get('words', {})
    if word in ow:
        return ow[word]
    if lang in LEX and word in LEX[lang]:
        return LEX[lang][word]
    if lang == 'mr':
        return word
    s = ud.normalize('NFD', word)
    sub = SUBST.get(lang, {})
    chars = []
    for ch in s:
        if ch in sub:
            chars.extend(sub[ch])
        else:
            chars.append(ch)
    # --- pass 1: nukta handling and anusvara -> nasal (bn/or), in Devanagari space
    out = []
    i = 0
    while i < len(chars):
        ch = chars[i]
        nxt = chars[i + 1] if i + 1 < len(chars) else ''
        if ch == NUKTA:
            prev = out[-1] if out else ''
            if prev in NUKTA_OK.get(lang, set()):
                out.append(NUKTA)
            i += 1
            continue
        if ch == ANUSVARA and lang in ('bn', 'or') and nxt in VARGA_NASAL:
            out.append(VARGA_NASAL[nxt])
            out.append(VIRAMA)
            i += 1
            continue
        out.append(ch)
        i += 1
    chars = out
    # --- pass 2: map to the target script
    res = []
    for idx, ch in enumerate(chars):
        if ch == '\0':
            continue
        if not (DEV0 <= ord(ch) <= 0x097F):
            res.append(ch)
            continue
        if lang == 'pa':
            if ch == ANUSVARA:
                # tippi after a short vowel, bindi after a long one
                prev = chars[idx - 1] if idx else ''
                long_vowel = prev in 'ाीूेैोौआईऊएऐओऔ'
                res.append('ਂ' if long_vowel else 'ੰ')
                continue
            if ch == VIRAMA:
                prev = chars[idx - 1] if idx else ''
                nxt = chars[idx + 1] if idx + 1 < len(chars) else ''
                if nxt == prev and prev in CONSONANTS:
                    res.append('ੱ')  # addak: doubled consonant
                    chars[idx + 1] = '\0'  # skip the repeated consonant below
                    # re-emit the consonant after the addak
                    res.append(_target_char(prev, 'pa') or '')
                    continue
                if nxt in ('र', 'ह', 'व'):
                    res.append(_target_char(ch, lang) or '')
                continue
        if ch == 'य' and lang in ('bn', 'or'):
            prev = chars[idx - 1] if idx else ''
            if idx == 0 or prev == VIRAMA and lang == 'bn':
                res.append('য' if lang == 'bn' else 'ଯ')       # j-sound letter, word start / ya-phala
            elif lang == 'bn':
                res.append('য়')                            # য় = y
            else:
                res.append('ୟ')                            # ୟ = y
            continue
        t = _target_char(ch, lang)
        if t is not None:
            res.append(t)
    text = ''.join(res)
    # Word-final long vowels are written short in Bengali, Telugu and Odia names
    # (learned from Wikidata: 49/51 Bengali, 18/18 Telugu, 7/7 Odia cases).
    short_final = {'bn': {'ী': 'ি', 'ূ': 'ু', 'ঈ': 'ই', 'ঊ': 'উ'},
                   'te': {'ీ': 'ి', 'ూ': 'ు', 'ఈ': 'ఇ', 'ఊ': 'ఉ'},
                   'or': {'ୀ': 'ି', 'ୂ': 'ୁ', 'ଈ': 'ଇ', 'ଊ': 'ଉ'}}.get(lang)
    if place and short_final and text and text[-1] in short_final:
        text = text[:-1] + short_final[text[-1]]
    # Telugu: a word ending in a bare consonant needs an explicit virama.
    if lang == 'te' and text:
        last = text[-1]
        if 0x0C15 <= ord(last) <= 0x0C39:
            text += '్'
    return ud.normalize('NFC', text)


STATION_WORDS = None


def station_words():
    """Words that occur in at least two Hindi station names: treated as place names."""
    global STATION_WORDS
    if STATION_WORDS is None:
        hi = json.load(open(os.path.join(DATA, 'stations_hi.json'), encoding='utf-8'))
        c = Counter(w for v in hi.values() for w in re.split(r'[\s\-]+', v))
        STATION_WORDS = {w for w, n in c.items() if n >= 2}
    return STATION_WORDS


SEP = r'(\s+|[-()/.,\[\]*]+|\d+)'


def convert(text, lang, kind='station'):
    """kind='station': every word is a place name. kind='train': only words that
    also occur in station names are (Sanskrit words like राजधानी keep long vowels)."""
    words = station_words() if kind == 'train' else None
    out = []
    for p in re.split(SEP, text):
        if not p or re.fullmatch(SEP, p) or not re.search(r'[ऀ-ॿ]', p):
            out.append(p)
        else:
            out.append(convert_word(p, lang, place=(words is None or p in words)))
    return ''.join(out)


# --------------------------------------------------------------------------
def norm_hi(s):
    s = ud.normalize('NFD', s).replace(NUKTA, '').replace('ँ', 'ं')
    for a, b in (('ॉ', 'ा'), ('ू', 'ु'), ('ी', 'ि'), ('ँ', 'ं'), ('़', '')):
        s = s.replace(a, b)
    return re.sub(r'[\s\-]+', '', s)


def clean_suffixes(rows):
    """Learn the per-language 'railway station' suffix from the Wikidata labels."""
    sfx = {}
    for lang in LANGS:
        c = Counter()
        for code, lab in rows[lang].items():
            hi = rows['hi'].get(code, '')
            if hi.endswith('रेलवे स्टेशन') or hi.endswith('रेल्वे स्टेशन'):
                w = lab.split()
                if len(w) >= 3:
                    c[' '.join(w[-2:])] += 1
                if len(w) >= 2:
                    c[w[-1]] += 1
        sfx[lang] = [k for k, n in c.most_common(12) if n >= 3]
    return sfx


SCRIPT_RANGE = {'mr': (0x0900, 0x097F), 'gu': (0x0A80, 0x0AFF), 'bn': (0x0980, 0x09FF),
                'te': (0x0C00, 0x0C7F), 'pa': (0x0A00, 0x0A7F), 'or': (0x0B00, 0x0B7F)}


def in_script(text, lang):
    lo, hi = SCRIPT_RANGE[lang]
    if re.search(r'[A-Za-z]{2,}', text):
        return False
    return any(lo <= ord(c) <= hi for c in text)


HI_SFX = re.compile(r'\s*(रेलवे स्टेशन|रेल्वे स्टेशन|रेलवे स्थानक|रेल स्टेशन)\s*$')


def strip_sfx(label, suffixes):
    label = label.strip()
    for s in sorted(suffixes, key=len, reverse=True):
        if label.endswith(' ' + s):
            return label[: -len(s)].strip()
    return label


def write_review(lang, stations, trains, st_hi, tr_hi, st_out, tr_out, st_src, top_st=400, top_tr=300):
    """CSV for a native speaker: the busiest stations and a sample of express trains."""
    import csv
    use = Counter()
    for t in trains:
        use[t['from']] += 1
        use[t['to']] += 1
    names = {x['code']: x['name'] for x in stations}
    out_dir = os.path.join(ROOT, 'translation_review')
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, f'names_{lang}_review.csv')
    with open(path, 'w', encoding='utf-8-sig', newline='') as f:
        w = csv.writer(f)
        w.writerow(['type', 'code / number', 'English', 'Hindi', f'{lang} (new)', 'source',
                    'Reviewer verdict (OK/Fix)', 'Reviewer correction'])
        rows = [c for c, _ in use.most_common() if c in st_out][:top_st]
        for code in rows:
            w.writerow(['station', code, names.get(code, ''), st_hi.get(code, ''), st_out[code],
                        st_src.get(code, ''), '', ''])
        express = [t for t in trains if t['number'][:1] in '12' and t['number'] in tr_out]
        express.sort(key=lambda t: t['number'])
        step = max(1, len(express) // top_tr)
        for t in express[::step][:top_tr]:
            w.writerow(['train', t['number'], t['name'], tr_hi.get(t['number'], ''), tr_out[t['number']],
                        'converted from Hindi', '', ''])


def main():
    do_eval = '--eval' in sys.argv
    stations = json.load(open(os.path.join(DATA, 'stations.json'), encoding='utf-8'))
    trains = json.load(open(os.path.join(DATA, 'trains.json'), encoding='utf-8'))
    st_hi = json.load(open(os.path.join(DATA, 'stations_hi.json'), encoding='utf-8'))
    tr_hi = json.load(open(os.path.join(DATA, 'trains_hi.json'), encoding='utf-8'))

    wd = fetch_wikidata()['results']['bindings']
    rows = {l: {} for l in ['hi'] + LANGS}
    for r in wd:
        code = r['code']['value']
        for l in rows:
            if l in r:
                rows[l].setdefault(code, r[l]['value'])
    sfx = clean_suffixes(rows)

    report = {}
    for lang in LANGS:
        st_out, st_src, from_wd, auto = {}, {}, 0, 0
        gold_total = gold_match = 0
        for s in stations:
            code = s['code']
            hi = st_hi.get(code)
            if not hi:
                continue
            conv = convert(hi, lang)
            chosen = conv
            wd_label = rows[lang].get(code)
            wd_hi = rows['hi'].get(code)
            if wd_label and wd_hi:
                agree = difflib.SequenceMatcher(
                    None, norm_hi(HI_SFX.sub('', wd_hi)), norm_hi(hi)).ratio() >= 0.8
                if agree:
                    cand = strip_sfx(wd_label, sfx[lang])
                    # Some Wikidata labels are tagged with the language but are
                    # really English; require the target script and no Latin words.
                    if cand and in_script(cand, lang):
                        chosen = cand
                        from_wd += 1
                        gold_total += 1
                        gold_match += int(cand == conv)
            if chosen == conv:
                auto += 1
            ov = OVERRIDES.get(lang, {}).get('stations', {}).get(code)
            if ov:
                chosen = ov
            st_out[code] = chosen
            st_src[code] = 'converted from Hindi' if chosen == conv and not (wd_label and chosen == strip_sfx(wd_label, sfx[lang])) else 'Wikidata'
        tr_out = {}
        for t in trains:
            hi = tr_hi.get(t['number'])
            if hi:
                tr_out[t['number']] = (OVERRIDES.get(lang, {}).get('trains', {}).get(t['number'])
                                       or convert(hi, lang, 'train'))
        json.dump(st_out, open(os.path.join(DATA, f'stations_{lang}.json'), 'w', encoding='utf-8'),
                  ensure_ascii=False, separators=(',', ':'))
        json.dump(tr_out, open(os.path.join(DATA, f'trains_{lang}.json'), 'w', encoding='utf-8'),
                  ensure_ascii=False, separators=(',', ':'))
        report[lang] = (len(st_out), from_wd, gold_total, gold_match, len(tr_out))
        write_review(lang, stations, trains, st_hi, tr_hi, st_out, tr_out, st_src)
        print(f'{lang}: stations={len(st_out)} wikidata={from_wd} '
              f'(auto==wikidata on {gold_match}/{gold_total}) trains={len(tr_out)}')


if __name__ == '__main__':
    main()
