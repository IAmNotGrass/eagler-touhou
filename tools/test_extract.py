#!/usr/bin/env python3
"""Synthetic checks that require no game installation or copyrighted fixtures."""
import io
from pathlib import Path
import random
import struct
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import extract


class PackageTests(unittest.TestCase):
    def test_fixed_keystream_and_partial_word(self):
        # Independent modular-power vector, not produced by xor_python.
        self.assertEqual(extract.xor_python(bytes(7), 1).hex(), '7d46e28ffb8dc4')

    def test_filename_hash_and_path_guard(self):
        self.assertEqual(extract.path_hash('data/script/main.nut'), 0x80757f86)
        self.assertEqual(extract.safe_name('data\\script\\main.nut'), 'data/script/main.nut')
        for path in ('../x', '/tmp/x', 'data/../x', 'C:/x', 'data//x', 'data/./x'):
            self.assertIsNone(extract.safe_name(path), path)

    def test_index_and_corrupt_bounds(self):
        payload = b'example!'
        h = extract.path_hash('data/example.txt')
        table = struct.pack('<QQQ', h, 0, len(payload))
        table_offset = len(payload)
        footer_offset = table_offset + len(table)
        footer = struct.pack('<8I', 0, 0, 0, 0, 0, 24, 1, 32)
        def package(index):
            return io.BytesIO(payload + extract.xor_python(index, table_offset ^ len(index))
                              + extract.xor_python(footer, footer_offset ^ 32))
        metadata, entries = extract.read_index(package(table), extract.xor_python)
        self.assertEqual(metadata['count'], 1)
        self.assertEqual(entries, [(h, 0, len(payload))])
        with self.assertRaises(ValueError):
            extract.read_index(package(struct.pack('<QQQ', h, 7, 9)), extract.xor_python)
        with self.assertRaises(ValueError):
            extract.read_index(io.BytesIO(b'short'), extract.xor_python)

    def test_native_matches_python(self):
        rng = random.Random(175)
        with tempfile.TemporaryDirectory() as cache:
            try:
                native = extract.native_xor(cache)
            except (OSError, extract.subprocess.CalledProcessError):
                self.skipTest('C compiler unavailable')
            for length in range(80):
                data, seed, position = rng.randbytes(length), rng.getrandbits(32), rng.randrange(10000) * 4
                encrypted = native(data, seed, position)
                self.assertEqual(encrypted, extract.xor_python(data, seed, position))
                self.assertEqual(native(encrypted, seed, position), data)

    def test_utf8_sample_boundary(self):
        self.assertEqual(extract.classify(b'X' * 4095 + '\u6771\u65b9'.encode()), 'txt')
        self.assertEqual(extract.classify('\u6771\u65b9\u3000\u6e38\u620f'.encode()), 'txt')


if __name__ == '__main__':
    unittest.main()
