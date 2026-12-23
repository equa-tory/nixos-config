#!/usr/bin/env python3
"""Exercise the keyboard interface in a real pseudo-terminal."""
import os
import pty
import select
import subprocess
import tempfile
import time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
ENV = os.environ.copy()
ENV['TERM'] = 'xterm-256color'

class Session:
    def __init__(self, command):
        self.pid, self.fd = pty.fork()
        if self.pid == 0:
            os.chdir(REPO)
            os.execvpe('bash', ['bash', '-c', command], ENV)
        self.data = b''

    def until(self, text, timeout=10):
        target = text.encode()
        deadline = time.monotonic() + timeout
        while target not in self.data:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise AssertionError(f'missing {text!r}: {self.data[-2000:]!r}')
            if select.select([self.fd], [], [], remaining)[0]:
                try:
                    chunk = os.read(self.fd, 65536)
                except OSError:
                    break
                if not chunk:
                    break
                self.data += chunk
        if target not in self.data:
            raise AssertionError(f'missing {text!r}: {self.data[-2000:]!r}')
        self.data = self.data.split(target, 1)[1]

    def send(self, value):
        os.write(self.fd, value)
        time.sleep(0.08)

    def finish(self):
        _, status = os.waitpid(self.pid, 0)
        os.close(self.fd)
        if os.waitstatus_to_exitcode(status) != 0:
            raise AssertionError(f'child exited with status {status}')

s = Session("source packages/install-ui.sh; UI_NOTICE='' UI_DETAILS=''; ui_select 'Choose' 'Tip' 0 One Two; printf '\\nRESULT %s %s\\n' \"$UI_ACTION\" \"$UI_INDEX\"")
s.until('Two')
s.send(b'\x1b[B')
s.send(b' ')
s.until('RESULT select 1')
s.finish()

# Long disk lists remain navigable on a small terminal.
s = Session("source packages/install-ui.sh; UI_NOTICE='' UI_DETAILS=''; items=(); for i in $(seq -w 1 30); do items+=(\"Item $i\"); done; ui_select 'Long list' 'Tip' 0 \"${items[@]}\"; printf '\\nRESULT %s %s\\n' \"$UI_ACTION\" \"$UI_INDEX\"")
s.until('Item 01')
for _ in range(15):
    s.send(b'\x1b[B')
s.until('more above')
s.until('Item 16')
s.send(b'\n')
s.until('RESULT select 15')
s.finish()

s = Session("source packages/install-ui.sh; UI_NOTICE='' UI_DETAILS=''; ui_input 'Username' 'Tip' torii; printf '\\nRESULT %s %s\\n' \"$UI_ACTION\" \"${UI_VALUE:-}\"")
s.until('Username')
for char in b'john':
    s.send(bytes([char]))
s.send(b'\n')
s.until('RESULT select john')
s.finish()

s = Session("source packages/install-ui.sh; UI_NOTICE='' UI_DETAILS=''; ui_input 'Username' 'Tip' torii; printf '\\nRESULT %s\\n' \"$UI_ACTION\"")
s.until('Username')
s.send(b'\x1b[B')
s.send(b'\x1b[C')
s.send(b'\n')
s.until('RESULT back')
s.finish()

with tempfile.TemporaryDirectory() as tmp:
    image = Path(tmp) / 'disk.img'
    with image.open('wb') as f:
        f.truncate(52 * 1024**3)
    subprocess.run(['sfdisk', str(image)], input=b'label: gpt\nunit: sectors\n\nstart=2048,size=2048,type=L\nstart=4096,size=100663296,type=L\n', stdout=subprocess.DEVNULL, check=True)
    command = r'''source packages/install-ui.sh
source packages/partition-free.sh
UI_ACTIVE=1 UI_NOTICE='' UI_DETAILS=''
partition_target_clear() { return 0; }
partition_unmounted() { return 0; }
partition_kernel_matches() { return 0; }
lsblk() { echo '50G ext4'; }
before=$(sfdisk --dump "$IMAGE")
if partition_free_space "$IMAGE" false; then rc=0; else rc=$?; fi
[[ $(sfdisk --dump "$IMAGE") == "$before" ]] && unchanged=yes || unchanged=no
printf '\nRESULT %s %s %s\n' "$rc" "$PARTITION_APPLIED" "$unchanged"
'''
    ENV['IMAGE'] = str(image)
    s = Session(command)
    s.until(f'[ ] {image}2')
    s.send(b'\x1b[B')
    s.send(b' ')
    s.until(f'[x] {image}2')
    s.send(b'\x1b[B')
    s.send(b'\n')
    s.until('Apply disk changes?')
    s.until(f'Disk: {image}')
    # Back is the default: Enter must never apply the destructive plan.
    s.send(b'\n')
    s.until('queued deletions are kept')
    s.send(b'q')
    s.until('RESULT 3 0 yes')
    s.finish()

print('Installer keyboard UI tests passed.')
