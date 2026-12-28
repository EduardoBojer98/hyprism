#!/usr/bin/env python3
"""Hyprism's translations (config/quickshell/.config/quickshell/lang/): every key must still be a text in the source.
  translations.py                 checks every language, says how much of it is done
  translations.py missing ID      the texts ID ("sr@latin") doesn't have yet, as JSON to fill in"""
import glob, json, os, re, sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../config/quickshell/.config/quickshell"))
source = "".join(open(f, encoding="utf-8").read() for f in glob.glob("**/*.qml", recursive=True))
quoted = {json.loads(q) for q in re.findall(r'"(?:[^"\\\n\x00-\x1f]|\\["\\/bfnrt]|\\u[0-9a-fA-F]{4})*"', source)}
fields = {json.loads('"' + v + '"') for v in re.findall(r'\b(?:label|title|text|placeholder|ask|name|hint): "((?:[^"\\\n]|\\["\\n])*)"', source)}
texts = {t for t in fields if re.search("[A-Za-z]{2}", t) and not re.fullmatch(r"\W*[a-z-]+", t)}

bad = 0
for f in sorted(glob.glob("lang/*.json")):
    lang = os.path.basename(f)[:-5]
    words = json.load(open(f, encoding="utf-8"))
    if sys.argv[1:2] == ["missing"]:
        if sys.argv[2:] == [lang]:
            print(json.dumps({t: "" for t in sorted(texts - words.keys())}, ensure_ascii=False, indent=1))
        continue
    for k, v in words.items():
        if k != "_name" and k not in quoted:
            print(f"xx {f}: \"{k}\" is no longer in the shell")
            bad = 1
        if not isinstance(v, str) or not v.strip():
            print(f"xx {f}: \"{k}\" has no translation")
            bad = 1
    if not words.get("_name"):
        print(f"xx {f}: no \"_name\"")
        bad = 1
    print(f"ok: {lang}: {len(texts & words.keys())} of {len(texts)} texts")
sys.exit(bad)
