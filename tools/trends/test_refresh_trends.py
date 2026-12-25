import copy
import json
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace as NS

import refresh_trends as R

GOOD = json.loads((Path(__file__).resolve().parents[2] / 'assets/live/trends.json').read_text(encoding='utf-8'))


def good():
    return {'trends': copy.deepcopy(GOOD['trends']), 'tips': copy.deepcopy(GOOD['tips'][:4])}


class FakeClient:
    def __init__(self, replies):
        self.replies = list(replies)
        self.calls = []
        self.messages = self

    def create(self, **kw):
        self.calls.append(kw)
        return self.replies.pop(0)


def reply(text, stop='end_turn'):
    return NS(stop_reason=stop, content=[NS(type='text', text=text)])


class Validate(unittest.TestCase):
    def test_the_starter_file_passes(self):
        R.validate(good())

    def test_rejections(self):
        for mutate in (
            lambda d: d['trends'][0].update(conceptId='nope'),
            lambda d: d['trends'][0].update(hook='English only hook'),
            lambda d: d['trends'][0].update(hook='हुक {secret}'),
            lambda d: d['trends'][0].update(hashtags=['#ok', 'bad tag']),
            lambda d: d['trends'][0].update(hashtags=['#a1', '#b2', '#c3', '#d4', '#e5']),
            lambda d: d['trends'][0].update(audio='call 8619767291'),
            lambda d: d['trends'][0].update(whyEn='see https://x.example'),
            lambda d: d['trends'][1].update(id=d['trends'][0]['id']),
            lambda d: d.update(trends=d['trends'][:2]),
            lambda d: d.update(tips=[]),
        ):
            d = good()
            mutate(d)
            with self.assertRaises(R.Invalid):
                R.validate(d)

    def test_extract_json_handles_noise_and_braces_in_strings(self):
        obj = R.extract_json('Here you go:\n```json\n{"a": "x } y", "b": {"c": 1}}\n```')
        self.assertEqual(obj['b']['c'], 1)
        with self.assertRaises(R.Invalid):
            R.extract_json('{"a": 1')
        with self.assertRaises(R.Invalid):
            R.extract_json('nothing')


class Run(unittest.TestCase):
    def test_continues_a_paused_turn_then_writes(self):
        c = FakeClient([reply('', 'pause_turn'), reply(json.dumps(good(), ensure_ascii=False))])
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / 't.json'
            data = R.run(c, today='2027-01-05', out=out)
            saved = json.loads(out.read_text(encoding='utf-8'))
        self.assertEqual(len(c.calls), 2)
        self.assertEqual(c.calls[0]['tools'][0]['type'], 'web_search_20260318')
        self.assertEqual(saved['source'], 'ai')
        self.assertEqual(saved['updated'], '2027-01-05')
        self.assertEqual(len(data['trends']), len(GOOD['trends']))

    def test_a_bad_answer_leaves_the_existing_file_alone(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / 't.json'
            out.write_text('KEEP', encoding='utf-8')
            for bad in ('no json here', json.dumps({'trends': [], 'tips': []})):
                with self.assertRaises(R.Invalid):
                    R.run(FakeClient([reply(bad)]), out=out)
            self.assertEqual(out.read_text(encoding='utf-8'), 'KEEP')

    def test_refusal_or_truncation_is_not_accepted(self):
        for stop in ('refusal', 'max_tokens'):
            with self.assertRaises(R.Invalid):
                R.run(FakeClient([reply('{}', stop)]), out=Path('/nonexistent/x.json'))


if __name__ == '__main__':
    unittest.main()
