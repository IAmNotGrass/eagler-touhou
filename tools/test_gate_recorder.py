"""Launcher gate recorder contract, without running Proton or a native game."""
import json
from pathlib import Path
from subprocess import CompletedProcess
import tempfile
import unittest
from unittest.mock import patch

if __package__:
    from . import gate_record, gate_run
else:
    import gate_record, gate_run


class GateRecorderTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.gate = self.root / 'work/gate'
        self.runs = self.root / 'work/oracle/runs'
        for p in (patch.multiple(gate_record, ROOT=self.root, GATE=self.gate),
                  patch.object(gate_run, 'ROOT', self.root)):
            p.start()
            self.addCleanup(p.stop)

    def record(self):
        return gate_record.record('demo', 'reimu', 0, 'story', 1, 60, 7)

    def test_record_rpy_without_trace_and_reuse_sample(self):
        route = self.root / 'tools/autoplay/gate_route.nut'
        route.parent.mkdir(parents=True)
        route.touch()
        run = self.runs / 'gate-demo'
        run.mkdir(parents=True)
        (run / 'replay.rpy').write_bytes(b'sample')
        with patch('subprocess.run', return_value=CompletedProcess([], 0)) as invoke:
            sample = self.record()
            self.assertEqual(self.root / sample['file'], self.gate / 'samples/demo/demo.rpy')
            self.assertEqual(self.record(), sample)
            self.assertEqual(invoke.call_count, 2)
            command = invoke.call_args.args[0]
            self.assertIn('--no-trace', command)
            self.assertNotIn('--trace', command)

    def test_legacy_sample_is_not_replaced(self):
        path = self.gate / 'samples/demo/demo.th175r'
        path.parent.mkdir(parents=True)
        path.write_bytes(b'legacy')
        sample = {'file': str(path.relative_to(self.root)), 'name': 'demo'}
        path.with_name('sample.json').write_text(json.dumps(sample))
        with patch('subprocess.run') as invoke:
            self.assertEqual(self.record(), sample)
            invoke.assert_not_called()
        self.assertEqual(path.read_bytes(), b'legacy')

    def test_acceptance_requests_trace_for_both_extensions(self):
        original = self.runs / 'gate-run-demo'
        original.mkdir(parents=True)
        (original / 'recorder.log').write_text('finish: playback 60 of 60 frames, sync checked 1, mismatched 0')
        hashes = ''.join(f'{i} aa\n' for i in range(1, 61))
        (original / 'frame-hashes.txt').write_text(hashes)
        (self.root / 'demo.port-hashes.txt').write_text(hashes)
        for suffix in ('.rpy', '.th175r'):
            path = self.root / ('demo' + suffix)
            path.write_bytes(b'sample')
            sample = dict(name='demo', file=path.name, sha256=gate_run.sha256(path), frames=60)
            result = CompletedProcess([], 0, 'identical: 60 script records', '')
            with self.subTest(suffix=suffix), patch('subprocess.run', return_value=result) as invoke:
                report = gate_run.run_sample(sample, self.root)
                self.assertTrue(report['passed'])
                command = invoke.call_args_list[0].args[0]
                self.assertEqual(command[command.index('--play') + 1], str(path))
                self.assertIn('--no-record', command)
                self.assertIn('--trace', command)
                self.assertNotIn('--no-trace', command)


if __name__ == '__main__':
    unittest.main()
