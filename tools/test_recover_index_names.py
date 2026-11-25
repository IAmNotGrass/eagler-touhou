#!/usr/bin/env python3
"""Synthetic checks for directory-index traversal, overlays and safe alias creation."""
import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location('recover', Path(__file__).with_name('recover_index_names.py'))
recover = importlib.util.module_from_spec(spec); spec.loader.exec_module(recover)


class RecoveryTests(unittest.TestCase):
    def fixture(self, root, bad=False):
        packages = {'base': {'entries': []}, 'patch': {'entries': []}}
        effective = {}
        def add(package, name, data, named=False):
            key = recover.fnv(name); file = name if named else '__unknown/' + key + '.bin'
            path = root / package / file; path.parent.mkdir(parents=True, exist_ok=True); path.write_bytes(data)
            row = {'hash': key, 'file': file, 'sha256': hashlib.sha256(data).hexdigest(), 'size': len(data), 'type': 'bin'}
            if named: row['name'] = name
            packages[package]['entries'].append(row)
            effective[key] = dict(row, package=package)
        add('base', 'data/init/start.nut', b'known', True)
        index = b'../escape.nut,32\n' if bad else b'"a,b.nut",32\r\nchild,16\r\n'
        add('base', 'data/init/.index', index)
        add('base', 'data/init/a,b.nut', b'old')
        add('patch', 'data/init/a,b.nut', b'new')
        add('base', 'data/init/child/.index', b'leaf.png,32\n')
        add('base', 'data/init/child/leaf.png', b'png')
        for name, package in packages.items():
            (root / name).mkdir(exist_ok=True)
            (root / name / 'manifest.json').write_text(json.dumps(package))
        (root / 'manifest.json').write_text(json.dumps({'archives': list(packages), 'effective': effective, 'named_entries': 1}))

    def test_nested_overlay_and_repeat(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp); self.fixture(root)
            summary, packages, report = recover.plan(root)
            self.assertEqual(report['index_count'], 2)
            self.assertEqual(report['recovered_entries'], 5)
            self.assertEqual(report['collisions'], {})
            self.assertFalse((root / 'patch/data/init/a,b.nut').exists())
            recover.apply(root, summary, packages, report)
            self.assertEqual((root / 'patch/data/init/a,b.nut').read_bytes(), b'new')
            self.assertEqual((root / 'base/data/init/a,b.nut').read_bytes(), b'old')
            key = recover.fnv('data/init/a,b.nut')
            self.assertEqual(summary['effective'][key]['package'], 'patch')
            self.assertTrue((root / 'patch/__unknown' / (key + '.bin')).exists())
            self.assertEqual(recover.plan(root)[2]['recovered_entries'], 0)

    def test_unsafe_index_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp); self.fixture(root, bad=True)
            with self.assertRaises(ValueError): recover.plan(root)
            self.assertFalse((root / 'base/data/escape.nut').exists())

    def test_conflicting_alias_is_not_overwritten(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp); self.fixture(root)
            summary, packages, report = recover.plan(root)
            alias = root / 'base/data/init/a,b.nut'; alias.parent.mkdir(parents=True, exist_ok=True); alias.write_bytes(b'keep')
            with self.assertRaises(ValueError): recover.apply(root, summary, packages, report)
            self.assertEqual(alias.read_bytes(), b'keep')
            self.assertEqual(json.loads((root / 'manifest.json').read_text())['named_entries'], 1)


if __name__ == '__main__': unittest.main()
