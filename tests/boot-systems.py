#!/usr/bin/env python3
import importlib.machinery
import importlib.util
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
import uuid
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
loader = importlib.machinery.SourceFileLoader('torii_boot_systems', str(ROOT / 'home/torii/bin/torii-boot-systems'))
spec = importlib.util.spec_from_loader(loader.name, loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)


def bootvar(name, partuuid, loader_path, active=True):
    hd = struct.pack('<BBHIQQ16sBB', 4, 1, 42, 1, 2048, 9999, uuid.UUID(partuuid).bytes_le, 2, 2)
    path = (loader_path + '\0').encode('utf-16le')
    fp = struct.pack('<BBH', 4, 4, len(path) + 4) + path
    end = struct.pack('<BBH', 127, 255, 4)
    return struct.pack('<I', 7) + struct.pack('<IH', int(active), len(hd + fp + end)) + (name + '\0').encode('utf-16le') + hd + fp + end


class BootSystemsTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.old = (m.EFI_DIR, m.GRUB_DIR, m.STATE)
        m.EFI_DIR = self.root / 'efivars'; m.EFI_DIR.mkdir()
        m.GRUB_DIR = self.root / 'grub'; m.GRUB_DIR.mkdir()
        m.STATE = self.root / 'state' / 'boot.json'
        self.guid = '12345678-1234-5678-abcd-0123456789ab'
        self.loader = '/EFI/Microsoft/Boot/bootmgfw.efi'

    def tearDown(self):
        m.EFI_DIR, m.GRUB_DIR, m.STATE = self.old
        self.temp.cleanup()

    def test_efi_decoding_and_rejects_bad_paths(self):
        item = m.parse_efi(bootvar('Windows', self.guid, self.loader.replace('/', '\\')))
        self.assertEqual(item['partuuid'], self.guid)
        self.assertEqual(item['loader'], self.loader)
        self.assertIsNone(m.parse_efi(b'short'))
        self.assertIsNone(m.parse_efi(bootvar('Bad', self.guid, '/EFI/../bad.efi')))
        self.assertFalse(m.valid_path('/EFI/x/evil.efi;reboot'))

    def test_discovery_ignores_stale_and_duplicate_uuids(self):
        (m.EFI_DIR / 'Boot0001-test').write_bytes(bootvar('Windows', self.guid, self.loader))
        part = {'name': '/dev/test1', 'type': 'part', 'partuuid': self.guid,
                'uuid': 'ABCD-1234', 'fstype': 'vfat', 'parttype': m.EFI_TYPE, 'label': '', 'rm': False}
        self.assertEqual(len(m.efi_entries({self.guid: part})), 1)
        clone = dict(part, name='/dev/test2', partuuid='b')
        self.assertEqual(m.efi_entries({self.guid: part, 'b': clone}), [])
        self.assertEqual(m.efi_entries({}), [])

    def test_scan_verifies_file_and_preserves_no_external_mounts(self):
        esp = self.root / 'esp'; (esp / 'EFI/Microsoft/Boot').mkdir(parents=True)
        (esp / 'EFI/Microsoft/Boot/bootmgfw.efi').write_bytes(b'test')
        (m.EFI_DIR / 'Boot0001-test').write_bytes(bootvar('Windows', self.guid, self.loader.upper()))
        part = {'name': '/dev/test1', 'type': 'part', 'partuuid': self.guid, 'uuid': 'ABCD-1234',
                'fstype': 'vfat', 'parttype': m.EFI_TYPE, 'label': '', 'rm': False, 'mountpoints': [str(esp)]}
        with mock.patch.object(m, 'partitions', return_value={self.guid: part}):
            entries = m.scan_root()
        self.assertEqual(len(entries), 1)
        (esp / 'EFI/Microsoft/Boot/bootmgfw.efi').unlink()
        with mock.patch.object(m, 'partitions', return_value={self.guid: part}):
            self.assertEqual(m.scan_root(), [])

    def test_preserve_entries_toggle_and_render(self):
        (m.GRUB_DIR / 'grub.cfg').write_text('''menuentry "Windows" {\n  search --no-floppy --fs-uuid --set=root ABCD-1234\n  chainloader /EFI/Microsoft/Boot/bootmgfw.efi\n}\n''')
        data = m.discover()
        self.assertEqual(len(data['systems']), 1)
        self.assertFalse(data['pending'])
        data['systems'][0]['enabled'] = False
        m.save(data)
        self.assertTrue(m.discover()['pending'])
        self.assertNotIn('menuentry', m.render(m.discover()['systems']))
        data['systems'][0]['enabled'] = True
        text = m.render(data['systems'])
        self.assertIn("--id 'torii-", text)
        self.assertEqual(len(m.grub_entries(text)), 1)
        bad = dict(data['systems'][0], loader='/EFI/../evil.efi')
        with self.assertRaises(ValueError):
            m.render([bad])

    def test_old_grub_generation_ignores_managed_file(self):
        (m.GRUB_DIR / 'grub.cfg').write_text('''menuentry "Windows" {\n  search --no-floppy --fs-uuid --set=root ABCD-1234\n  chainloader /EFI/Microsoft/Boot/bootmgfw.efi\n}\n''')
        (m.GRUB_DIR / 'torii-systems.cfg').write_text('set torii_boot_systems=1\n')
        self.assertEqual([x['name'] for x in m.read_grub()], ['Windows'])

    def test_apply_writes_only_selected_entries_after_validation(self):
        repo = self.root / 'nixos-config'; repo.mkdir(); (repo / 'flake.nix').write_text('{}')
        main = m.GRUB_DIR / 'grub.cfg'; main.write_text('# torii-boot-systems hook\n')
        first = {'uuid': 'ABCD-1234', 'loader': self.loader, 'name': 'Windows', 'enabled': True}
        first['id'] = m.make_id(first['uuid'], first['loader'])
        second = {'uuid': 'BEEF-1234', 'loader': '/EFI/arch/grubx64.efi', 'name': 'Arch', 'enabled': False}
        second['id'] = m.make_id(second['uuid'], second['loader'])
        real_run = subprocess.run

        def fake_run(args, **kwargs):
            if args[0] == 'grub-script-check':
                return real_run(args, **kwargs)
            if args[:2] == ['sudo', 'install']:
                shutil.copyfile(args[-2], args[-1])
            elif args[:2] == ['sudo', 'mv']:
                os.replace(args[-2], args[-1])
            else:
                self.fail(f'unexpected command: {args}')
            return subprocess.CompletedProcess(args, 0)

        with mock.patch.object(m.Path, 'home', return_value=self.root), mock.patch.object(m.subprocess, 'run', side_effect=fake_run):
            m.apply({'systems': [first, second]})
        generated = (m.GRUB_DIR / 'torii-systems.cfg').read_text()
        self.assertIn('Windows', generated)
        self.assertNotIn('Arch', generated)
        self.assertEqual(main.read_text(), '# torii-boot-systems hook\n')

        invalid = dict(first, loader='/EFI/../bad.efi')
        with mock.patch.object(m.Path, 'home', return_value=self.root):
            with self.assertRaises(ValueError):
                m.apply({'systems': [invalid]})
        self.assertEqual((m.GRUB_DIR / 'torii-systems.cfg').read_text(), generated)

    def test_start_uses_one_shot_boot_and_reverts_on_failure(self):
        item = {'id': m.make_id('ABCD-1234', self.loader), 'name': 'Windows',
                'uuid': 'ABCD-1234', 'loader': self.loader, 'enabled': True,
                'found': True, 'applied': True, 'bootnum': '0001'}
        (m.GRUB_DIR / 'grub.cfg').write_text('# torii-boot-systems hook\n')
        (m.GRUB_DIR / 'torii-systems.cfg').write_text(m.render([item]))
        with mock.patch.object(sys, 'argv', ['torii-boot-systems', 'start', item['id']]), \
             mock.patch.object(m, 'discover', return_value={'systems': [item]}), \
             mock.patch.object(m.subprocess, 'run') as run:
            m.main()
        self.assertEqual(run.call_args_list[0].args[0], ['sudo', 'grub-reboot', '--', item['id']])
        self.assertEqual(run.call_args_list[1].args[0], ['sudo', 'systemctl', 'reboot'])

        item['applied'] = False
        candidate = dict(item)
        with mock.patch.object(sys, 'argv', ['torii-boot-systems', 'start', item['id']]), \
             mock.patch.object(m, 'discover', return_value={'systems': [item]}), \
             mock.patch.object(m, 'partitions', return_value={}), \
             mock.patch.object(m, 'efi_entries', return_value=[candidate]), \
             mock.patch.object(m.shutil, 'which', return_value='/bin/efibootmgr'), \
             mock.patch.object(m.subprocess, 'run') as run:
            m.main()
        self.assertEqual(run.call_args_list[0].args[0], ['sudo', 'efibootmgr', '-n', '0001'])
        self.assertEqual(run.call_args_list[1].args[0], ['sudo', 'systemctl', 'reboot'])

        item['applied'] = True
        def fail_reboot(args, **kwargs):
            if args[1:3] == ['systemctl', 'reboot']:
                raise subprocess.CalledProcessError(1, args)
            return subprocess.CompletedProcess(args, 0)
        with mock.patch.object(sys, 'argv', ['torii-boot-systems', 'start', item['id']]), \
             mock.patch.object(m, 'discover', return_value={'systems': [item]}), \
             mock.patch.object(m.subprocess, 'run', side_effect=fail_reboot) as run:
            with self.assertRaises(subprocess.CalledProcessError):
                m.main()
        self.assertEqual(run.call_args_list[-1].args[0], ['sudo', 'grub-editenv', str(m.GRUB_DIR / 'grubenv'), 'unset', 'next_entry'])


if __name__ == '__main__':
    unittest.main()
