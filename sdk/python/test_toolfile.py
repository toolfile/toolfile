import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import toolfile

CASES = json.loads((Path(__file__).resolve().parents[2] / 'tests' / 'cases.json').read_text(encoding='utf-8'))


class Cases(unittest.TestCase):
    def test_cases(self):
        for case in CASES:
            with self.subTest(case['name']), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                for name, text in case['files'].items():
                    (root / name).parent.mkdir(parents=True, exist_ok=True)
                    (root / name).write_bytes(text.encode('utf-8'))
                (root / 'home').mkdir(exist_ok=True)
                (root / case['dir']).mkdir(parents=True, exist_ok=True)
                with mock.patch.dict(os.environ, {'HOME': str(root / 'home')}):
                    if case.get('error'):
                        with self.assertRaises(ValueError):
                            toolfile.load(root / case['dir'])
                    else:
                        self.assertEqual(toolfile.load(root / case['dir']), case['expected'])


if __name__ == '__main__':
    unittest.main()
