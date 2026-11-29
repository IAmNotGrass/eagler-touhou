import importlib.util
import contextlib
import io
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch


spec = importlib.util.spec_from_file_location('rectrace', Path(__file__).with_name('rectrace.py'))
rectrace = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rectrace)


class ReplayKeysTest(unittest.TestCase):
    def test_same_frame_changes_survive_replay(self):
        raw = rectrace.RawKeys()
        for frame, func, value in (
            (37557, 'GetAsyncKeyState', 0x8001),
            (37557, 'GetKeyState', 1),
            (37557, 'GetAsyncKeyState', 0),
            (37558, 'GetAsyncKeyState', 0),
            (37558, 'GetForegroundWindow', 1),
        ):
            raw.feed({'frame': frame, 'module': 'input.avs', 'func': func, 'arg': 88 if func != 'GetForegroundWindow' else 0,
                      'result': value})
        self.assertEqual(raw.changes, [(37557, 88, 1, 0x8001), (37557, 344, 1, 1),
                                       (37557, 88, 2, 0), (37558, 512, 1, 1)])
        info = {'pins': 255, 'frames': 37559, 'flags': 0}
        with tempfile.TemporaryDirectory() as root:
            replay = Path(root) / 'test.rpy'
            for changes in (None, [], raw.changes + [(37558, 344, 17, 0x80)]):
                with self.subTest(changes=changes):
                    replay.write_bytes(rectrace.encode_replay(info, [], [], [], [], {}, [], changes))
                    self.assertEqual(rectrace.read_replay(replay)['raw_keys'], changes)

    def test_only_plang_getevent_is_a_replay_stream(self):
        self.assertTrue(rectrace.plang_event('getevent@plang.avs+0xa9c0'))
        self.assertFalse(rectrace.plang_event('getevent@keybuffer.avs+0xa9c0'))

    def test_recycled_resolver_address_is_a_new_lifetime(self):
        event = {'t': 'nret', 'native': '_cgs_create_resolver@cgs.avs+0x567', 'r': 1,
                 'value': {'ref': 'userpointer', 'id': 1024}}
        canon = rectrace.Canon()
        self.assertEqual(canon.record(event)['value']['id'], 1)
        self.assertEqual(canon.record(event)['value']['id'], 2)
        frozen = rectrace.Canon(resolver_lifetimes=False)
        self.assertEqual(frozen.record(event), frozen.record(event))


class DestructorTraceTest(unittest.TestCase):
    @staticmethod
    def trace(removals, offset=0, effect=False):
        def ref(kind, identifier):
            return {'ref': kind, 'id': identifier + offset}

        root = ref('table', 1)
        yield dict(t='call', frame=0, depth=0, closure=ref('closure', 2), args=[root])
        yield dict(t='callret', frame=0, r=0, value=None)
        for index in (3, 4):
            instance, handle = ref('table', index), ref('userpointer', index + 2)
            yield dict(t='set', frame=0, kind='newslot', depth=0, target=root, key=index, value=instance)
            yield dict(t='set', frame=0, kind='newslot', depth=0, target=instance, key='native_handle', value=handle)
        native = '_gameobject_remove'
        for index, fun in removals:
            instance = ref('table', index)
            yield dict(t='ncall', frame=1, native=native, depth=1, args=[root, ref('userpointer', index + 2)])
            yield dict(t='call', frame=1, depth=2, closure=ref('closure', fun), args=[instance])
            if effect:
                yield dict(t='set', frame=1, kind='rawset', depth=2, target=root, key='state', value=index)
            yield dict(t='callret', frame=1, r=0, value=None)
            yield dict(t='nret', frame=1, native=native, r=0, value=None)
        yield dict(t='call', frame=2, depth=0, closure=ref('closure', 7), args=[ref('table', 3)])

    def compare(self, a, b, effect=False):
        traces = {'original':self.trace(a, effect=effect), 'port':self.trace(b, offset=100, effect=effect)}
        with patch.object(rectrace, 'records', side_effect=traces.__getitem__), contextlib.redirect_stdout(io.StringIO()):
            # These cases are about destructor id reservation in reordered removal
            # runs, which only --allow-reorder accepts (off by default, notes/22 round 13).
            return rectrace.compare('original','port',port=True,allow_reorder=True)

    def test_reordered_removals_preserve_later_reference(self):
        self.assertEqual(self.compare([(3, 7), (4, 8)], [(4, 8), (3, 7)]), 0)

    def test_shared_closure_is_distinct_from_two_closures(self):
        self.assertEqual(self.compare([(3, 7), (4, 7)], [(4, 8), (3, 7)]), 1)

    def test_removals_with_writes_keep_original_numbering(self):
        self.assertEqual(self.compare([(3, 7), (4, 8)], [(4, 8), (3, 7)], effect=True), 1)


if __name__ == '__main__':
    unittest.main()
