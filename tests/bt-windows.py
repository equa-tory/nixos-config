#!/usr/bin/env python3
import contextlib
import importlib.machinery
import importlib.util
import io
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

loader = importlib.machinery.SourceFileLoader('bt_windows', str(Path(__file__).resolve().parents[1] / 'home/torii/bin/torii-bt-windows'))
spec = importlib.util.spec_from_loader(loader.name, loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)


class SyncTests(unittest.TestCase):
    def test_windows_key_parser_handles_wrapping_and_rejects_short_keys(self):
        data = '"AABBCCDDEEFF"=hex:' + ','.join(['01'] * 8) + ',\\\n  ' + ','.join(['02'] * 8) + '\n"112233445566"=hex:01\n'
        self.assertEqual(mod.windows_keys(data), {'AABBCCDDEEFF': '01' * 8 + '02' * 8})

    def test_updates_only_mismatched_classic_pairings_and_is_idempotent(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            info = root / 'AA:BB:CC:DD:EE:FF' / '11:22:33:44:55:66' / 'info'
            info.parent.mkdir(parents=True)
            original = '[General]\nName=Headphones\n[LinkKey]\nKey=' + 'AA' * 16 + '\nType=4\n'
            info.write_text(original)
            exports = ['"Current"=dword:00000001', '"112233445566"=hex:' + ','.join(['bb'] * 16)]
            calls = []
            def fake_export(hive, key):
                return exports[0] if key == r'\Select' else exports[1]
            with patch.object(mod, 'BLUETOOTH', root), patch.object(mod, 'export', side_effect=fake_export), patch.object(mod.subprocess, 'run', side_effect=lambda args, **kwargs: calls.append(args)), contextlib.redirect_stdout(io.StringIO()):
                mod.sync('hive')
                self.assertIn('Key=' + 'BB' * 16, info.read_text())
                self.assertEqual(list(info.parent.glob('info.backup-*'))[0].read_text(), original)
                self.assertEqual([x[1] for x in calls], ['stop', 'start'])
                calls.clear()
                mod.sync('hive')
                self.assertFalse(calls)


if __name__ == '__main__':
    unittest.main()
