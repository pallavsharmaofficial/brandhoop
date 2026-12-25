#!/usr/bin/env python3
"""Weekly refresh of assets/live/trends.json for the app's Reel Maker.

Asks Claude, with live web search, what Instagram Reels formats, hooks and
hashtags are working right now for a small-town Indian mobile phone shop, and
writes the answer in the file's fixed shape.

Safety: anything that fails validation, or any error at all, leaves the file
that is already there untouched, so the app always has a good list.
It needs ANTHROPIC_API_KEY. Without one it does nothing.

    python3 tools/trends/refresh_trends.py            # writes assets/live/trends.json
    python3 tools/trends/refresh_trends.py --dry-run  # prints, writes nothing
"""
import datetime
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets' / 'live' / 'trends.json'
MODEL = os.environ.get('TRENDS_MODEL', 'claude-sonnet-5-6')

CONCEPTS = ['new-arrival', 'price-drop', 'lucky-draw', 'repair-before-after', 'happy-delivery', 'three-reasons', 'festival-offer']

PROMPT = """You help Brandhoop Mobile Point, a mobile phone shop in Neem Ka Thana, Rajasthan (new phones, EMI, repair, accessories, a lucky gift box with every phone), plan Instagram Reels.

Today is __TODAY__. Use web search to find what is working on Instagram Reels RIGHT NOW (this month) for small local retail and phone shops in India: formats, hook styles, hashtags and how to pick audio. Do not invent statistics, hashtags or trends you did not find support for. Prefer recent, specific, practical findings over generic advice.

Then return ONLY one JSON object, no prose, no code fence, in exactly this shape:
{
  "trends": [
    {"id": "short-kebab-id", "conceptId": "<one of __CONCEPTS__>", "titleHi": "...", "titleEn": "...", "whyHi": "...", "whyEn": "...", "hook": "...", "hashtags": ["#..."], "audio": "..."}
  ],
  "tips": [ {"hi": "...", "en": "..."} ]
}

Rules:
- 4 to 6 trends, each a different idea a phone shop can film in a few minutes with its own phone.
- Hindi text in Devanagari, simple spoken Hindi a shopkeeper would use. English is a plain translation.
- "hook" is the first on-screen line (Hindi, at most 60 characters). It may use these placeholders and no others: {name} for the phone, {price}, {offer}.
- "hashtags": 2 to 4 per trend, each starting with # and relevant; no more than 4.
- "audio": one short sentence saying how to choose a song inside Instagram. Never name a copyrighted song unless it is clearly listed as trending, and remember business accounts have limited commercial music.
- "tips": 3 to 5 short, practical, current tips.
- No phone numbers, links or prices in any field.
"""

DEVANAGARI = re.compile(r'[\u0900-\u097F]')
TAG = re.compile(r'^#[\w]{2,40}$', re.UNICODE)
PLACEHOLDER = re.compile(r'\{(\w+)\}')
BAD = re.compile(r'(https?://|www\.|\b\d{10}\b|\d{5} ?\d{5})', re.I)


class Invalid(Exception):
    pass


def _text(v, name, lo=1, hi=400):
    if not isinstance(v, str):
        raise Invalid(f'{name} is not text')
    v = v.strip()
    if not lo <= len(v) <= hi:
        raise Invalid(f'{name} has length {len(v)}')
    if BAD.search(v):
        raise Invalid(f'{name} contains a link or phone number')
    return v


def validate(obj):
    """Returns the cleaned trends and tips, or raises Invalid."""
    if not isinstance(obj, dict):
        raise Invalid('not an object')
    raw = obj.get('trends')
    if not isinstance(raw, list) or not 3 <= len(raw) <= 8:
        raise Invalid('need 3 to 8 trends')
    trends, ids = [], set()
    for i, t in enumerate(raw):
        if not isinstance(t, dict):
            raise Invalid(f'trend {i} is not an object')
        tid = _text(t.get('id'), 'id', 2, 40)
        if not re.fullmatch(r'[a-z0-9-]+', tid) or tid in ids:
            raise Invalid(f'bad or repeated id {tid}')
        ids.add(tid)
        if t.get('conceptId') not in CONCEPTS:
            raise Invalid(f'unknown conceptId in {tid}')
        title_hi = _text(t.get('titleHi'), 'titleHi', 2, 80)
        hook = _text(t.get('hook'), 'hook', 3, 80)
        if not DEVANAGARI.search(title_hi) or not DEVANAGARI.search(hook):
            raise Invalid(f'{tid}: titleHi and hook must be Hindi')
        for p in PLACEHOLDER.findall(hook):
            if p not in ('name', 'price', 'offer'):
                raise Invalid(f'{tid}: unknown placeholder {{{p}}}')
        tags = t.get('hashtags')
        if not isinstance(tags, list) or not 1 <= len(tags) <= 4 or not all(isinstance(x, str) and TAG.match(x.strip()) for x in tags):
            raise Invalid(f'{tid}: bad hashtags')
        trends.append({
            'id': tid, 'conceptId': t['conceptId'], 'titleHi': title_hi,
            'titleEn': _text(t.get('titleEn'), 'titleEn', 2, 80),
            'whyHi': _text(t.get('whyHi'), 'whyHi', 5, 300), 'whyEn': _text(t.get('whyEn'), 'whyEn', 5, 300),
            'hook': hook, 'hashtags': [x.strip() for x in tags],
            'audio': _text(t.get('audio'), 'audio', 5, 200),
        })
    raw_tips = obj.get('tips')
    if not isinstance(raw_tips, list) or not 3 <= len(raw_tips) <= 6:
        raise Invalid('need 3 to 6 tips')
    tips = []
    for i, t in enumerate(raw_tips):
        if not isinstance(t, dict):
            raise Invalid(f'tip {i} is not an object')
        hi = _text(t.get('hi'), 'tip hi', 5, 300)
        if not DEVANAGARI.search(hi):
            raise Invalid('tip must be Hindi')
        tips.append({'hi': hi, 'en': _text(t.get('en'), 'tip en', 5, 300)})
    return trends, tips


def extract_json(text):
    """The first complete JSON object in the model's final text."""
    start = text.find('{')
    if start < 0:
        raise Invalid('no JSON in the answer')
    depth, in_str, esc = 0, False, False
    for i in range(start, len(text)):
        c = text[i]
        if in_str:
            if esc:
                esc = False
            elif c == '\\':
                esc = True
            elif c == '"':
                in_str = False
        elif c == '"':
            in_str = True
        elif c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0:
                return json.loads(text[start:i + 1])
    raise Invalid('JSON was cut off')


def ask(client, today):
    """One research run. Search can take several turns on the server, so a
    paused turn is simply continued."""
    messages = [{'role': 'user', 'content': PROMPT.replace('__TODAY__', today).replace('__CONCEPTS__', json.dumps(CONCEPTS))}]
    tools = [{'type': 'web_search_20260318', 'name': 'web_search', 'max_uses': 6}]
    for _ in range(6):
        resp = client.messages.create(model=MODEL, max_tokens=16000, tools=tools, messages=messages)
        if resp.stop_reason == 'pause_turn':
            messages.append({'role': 'assistant', 'content': resp.content})
            continue
        if resp.stop_reason not in ('end_turn', 'stop_sequence'):
            raise Invalid(f'stopped with {resp.stop_reason}')
        return ''.join(b.text for b in resp.content if getattr(b, 'type', '') == 'text')
    raise Invalid('research did not finish')


def build(trends, tips, today):
    return {'updated': today, 'source': 'ai', 'note': 'Refreshed weekly with Claude and live web search. Check the audio tab inside Instagram before posting.', 'trends': trends, 'tips': tips}


def run(client, today=None, out=OUT, dry=False):
    today = today or datetime.date.today().isoformat()
    trends, tips = validate(extract_json(ask(client, today)))
    data = build(trends, tips, today)
    if dry:
        print(json.dumps(data, ensure_ascii=False, indent=2))
    else:
        out.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        print(f'Wrote {len(trends)} trends to {out}')
    return data


def main():
    if not os.environ.get('ANTHROPIC_API_KEY'):
        print('No ANTHROPIC_API_KEY: keeping the current trends.json')
        return 0
    try:
        import anthropic
        run(anthropic.Anthropic(), dry='--dry-run' in sys.argv)
    except Exception as e:  # never let a bad week break the deploy
        print(f'Trend refresh skipped, keeping the current file: {type(e).__name__}: {e}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
