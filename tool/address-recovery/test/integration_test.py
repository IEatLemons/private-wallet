#!/usr/bin/env python3
"""Offline integration tests. All wallet material is public synthetic data."""
import json
import os
from pathlib import Path
import signal
import stat
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
BINARY = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / 'build/recover-address'
TOOL = BINARY.parent.parent
SCRIPT = TOOL / 'recovery.sh'
PHRASE = 'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about'
OTHER = 'test test test test test test test test test test test junk'
VECTORS = json.loads((ROOT / 'test/vectors.json').read_text())
FIRST, SECOND = VECTORS[:2]
UNKNOWN = '0x' + '11' * 20

with tempfile.TemporaryDirectory(prefix='address-recovery-') as tmp:
    root = Path(tmp)
    config = root / 'input.env'
    config.write_text(f'MNEMONIC="{PHRASE}"\nIGNORED="never-print-this"\n')
    targets = root / 'targets.txt'

    def write_targets(*lines):
        targets.write_text('\n'.join(lines) + '\n')

    def args(state, *extra):
        return ['--config', str(config), '--targets', str(targets), '--state-dir',
                str(root / state), '--mode', 'index', '--end', '2', *extra]

    def invoke(state, *extra, expected=0):
        p = subprocess.run([str(BINARY), *args(state, *extra)], capture_output=True,
                           text=True, timeout=30)
        assert p.returncode == expected, (p.returncode, p.stdout, p.stderr)
        assert PHRASE not in p.stdout + p.stderr
        assert 'never-print-this' not in p.stdout + p.stderr
        return p

    def checkpoint(state):
        return json.loads((root / state / 'checkpoint.json').read_text())

    def secrets(state):
        return sorted((root / state).glob('*.private.json'))

    def wait_for(test, process=None):
        deadline = time.monotonic() + 20
        while not test():
            if process is not None:
                assert process.poll() is None, process.communicate()
            assert time.monotonic() < deadline, 'Timed out'
            time.sleep(0.05)

    write_targets(f"bsc {FIRST['standard_evm']}", f"bsc {SECOND['standard_evm']}",
                  f"tron {FIRST['standard_tron']}", f"bsc {FIRST['standard_evm'].upper().replace('0X', '0x')}")
    invoke('incremental', '--limit', '1')
    state = checkpoint('incremental')
    assert state['status'] == 'paused' and state['standard_matched_count'] == 2
    assert state['target_count'] == 3 and state['next_cursor'] == 1
    assert len(secrets('incremental')) == 2
    for secret in secrets('incremental'):
        value = json.loads(secret.read_text())
        assert len(value['derived_private_key']) == 64
        assert stat.S_IMODE(secret.stat().st_mode) == 0o600
        assert value['derived_private_key'] not in json.dumps(state)
        assert value['derived_private_key'] not in (root / 'incremental/progress.log').read_text()
    assert stat.S_IMODE((root / 'incremental').stat().st_mode) == 0o700
    assert stat.S_IMODE(config.stat().st_mode) == 0o600
    invoke('incremental', '--cpu-percent', '10')
    assert checkpoint('incremental')['status'] == 'all_standard_matched'
    assert checkpoint('incremental')['next_cursor'] == 2
    assert len(secrets('incremental')) == 3
    invoke('incremental')
    assert len(secrets('incremental')) == 3
    print('PASS immediate per-target persistence, continued search, cross-chain matches, deduplication, permissions and secret-free logs')

    invoke('bsc', '--chain', 'bsc')
    assert checkpoint('bsc')['target_count'] == 2
    assert all(json.loads(p.read_text())['chain'] == 'bsc' for p in secrets('bsc'))
    invoke('tron', '--chain', 'tron')
    assert checkpoint('tron')['target_count'] == 1
    assert all(json.loads(p.read_text())['chain'] == 'tron' for p in secrets('tron'))
    invoke('accounts', '--mode', 'account', '--end', '0', expected=4)
    assert checkpoint('accounts')['family_count'] == 18
    assert checkpoint('accounts')['status'] == 'range_exhausted'
    # The second BSC target belongs to index 1, absent when fixed index is 0.
    print('PASS chain filtering, index mode and historical account families')

    write_targets(f"tron {FIRST['legacy_tron']}", f"bsc {FIRST['standard_evm']}")
    invoke('legacy', expected=4)
    assert checkpoint('legacy')['legacy_matches'] == 1
    assert checkpoint('legacy')['standard_matched_count'] == 1
    assert len(secrets('legacy')) == 2
    invoke('legacy', expected=4)
    assert checkpoint('legacy')['legacy_matches'] == 1
    print('PASS legacy clues are durable and never complete a target')

    write_targets(f"bsc {FIRST['standard_evm']}", f'bsc {UNKNOWN}')
    invoke('replay', '--limit', '1')
    saved = checkpoint('replay')
    saved.update(next_cursor=0, candidates_checked=0)
    (root / 'replay/checkpoint.json').write_text(json.dumps(saved))
    invoke('replay', '--limit', '1')
    assert len(secrets('replay')) == 1 and checkpoint('replay')['next_cursor'] == 1
    secret = secrets('replay')[0]
    original = secret.read_text()
    damaged = json.loads(original)
    damaged['derived_private_key'] = '00' * 32
    secret.write_text(json.dumps(damaged))
    before = (root / 'replay/checkpoint.json').read_bytes()
    invoke('replay', expected=2)
    assert (root / 'replay/checkpoint.json').read_bytes() == before
    assert json.loads(secret.read_text())['derived_private_key'] == '00' * 32
    secret.write_text(original)
    config.write_text(f'MNEMONIC="{OTHER}"\n')
    invoke('replay', expected=2)
    assert (root / 'replay/checkpoint.json').read_bytes() == before
    config.write_text(f'MNEMONIC="{PHRASE}"\n')
    invoke('replay', '--chain', 'bsc', expected=2)
    write_targets(f'bsc {UNKNOWN}')
    invoke('replay', expected=2)
    # A missing durable result must not silently remain marked complete.
    write_targets(f"bsc {FIRST['standard_evm']}", f'bsc {UNKNOWN}')
    invoke('missing-result', '--limit', '1')
    original_progress = (root / 'missing-result/checkpoint.json').read_bytes()
    secrets('missing-result')[0].unlink()
    invoke('missing-result', expected=2)
    assert (root / 'missing-result/checkpoint.json').read_bytes() == original_progress
    write_targets(f'bsc {UNKNOWN}')
    print('PASS crash-window replay, result re-verification, missing-result and changed input rejection')

    (root / 'corrupt').mkdir()
    (root / 'corrupt/checkpoint.json').write_text('broken')
    invoke('corrupt', expected=2)
    assert (root / 'corrupt/checkpoint.json').read_text() == 'broken'
    (root / 'link').mkdir()
    victim = root / 'victim'
    victim.write_text('do not change')
    (root / 'link/checkpoint.json').symlink_to(victim)
    invoke('link', expected=2)
    assert victim.read_text() == 'do not change'
    print('PASS corrupt progress and symlink files are not overwritten')

    invoke('resume', '--limit', '1', '--end', '5')
    invoke('resume', '--limit', '2', '--end', '10', '--start', '5', '--cpu-percent', '10')
    assert checkpoint('resume')['next_cursor'] == 3
    invoke('resume', '--end', '5', expected=2)
    # Resource limit checked before loading seeds; no checkpoint should be created.
    invoke('memory', '--max-rss-mb', '1', expected=2)
    assert not (root / 'memory/checkpoint.json').exists()
    print('PASS exact resume, range expansion, ignored restart start and memory ceiling')

    logdir = root / 'rotate'
    logdir.mkdir()
    (logdir / 'progress.log').write_text('x' * (512 * 1024))
    invoke('rotate', '--limit', '1')
    assert (logdir / 'progress.log.1').exists()
    assert (logdir / 'progress.log').stat().st_size < 512 * 1024
    print('PASS bounded rotating logs')

    process = subprocess.Popen([str(BINARY), *args('signals', '--end', '1000000', '--cpu-percent', '10')],
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        wait_for(lambda: (root / 'signals/checkpoint.json').exists(), process)
        invoke('signals', '--limit', '1', '--end', '1000000', expected=2)
        process.send_signal(signal.SIGTERM)
        out, err = process.communicate(timeout=10)
        assert process.returncode == 0 and PHRASE not in out + err
        assert checkpoint('signals')['status'] == 'paused'
        cursor = checkpoint('signals')['next_cursor']
        invoke('signals', '--limit', '3', '--end', '1000000')
        assert checkpoint('signals')['next_cursor'] == cursor + 3
    finally:
        if process.poll() is None:
            process.kill()
            process.wait()
    print('PASS exclusive locking, SIGTERM save and resume')

    # New login-style shell launches background worker then exits immediately.
    cmd = [str(SCRIPT), 'start', *args('background', '--end', '1000000')]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=25)
    assert p.returncode == 0, (p.stdout, p.stderr)
    try:
        wait_for(lambda: (root / 'background/runtime.json').exists())
        status = subprocess.run([str(SCRIPT), 'status', '--state-dir', str(root / 'background')], capture_output=True, text=True)
        assert status.returncode == 0 and '运行中' in status.stdout
        duplicate = subprocess.run(cmd, capture_output=True, text=True, timeout=25)
        assert duplicate.returncode == 2, duplicate.stdout
    finally:
        stop = subprocess.run([str(SCRIPT), 'stop', '--state-dir', str(root / 'background')], capture_output=True, text=True, timeout=25)
        assert stop.returncode == 0, stop.stderr
    assert checkpoint('background')['status'] == 'paused'
    assert not (root / 'background/runtime.json').exists()
    print('PASS Bash background survives launching shell, status, duplicate start and graceful stop')

    # A stale PID entry pointing at this test process must never send it SIGTERM.
    stale = root / 'stale'
    stale.mkdir()
    (stale / 'runtime.json').write_text(json.dumps({'pid': os.getpid(), 'identity': 'wrong-birth-time'}))
    stop = subprocess.run([str(SCRIPT), 'stop', '--state-dir', str(stale)], capture_output=True, text=True, timeout=5)
    assert stop.returncode == 0
    print('PASS stale process metadata cannot stop a reused PID')

    invoke('load', '--end', '300', '--limit', '200')
    state = checkpoint('load')
    duty = state['session_active_microseconds'] / max(1, state['session_active_microseconds'] + state['session_sleep_microseconds'])
    assert duty <= 0.251, duty
    assert state['rss_bytes'] < 256 * 1048576
    print(f'PASS duty cycle {duty:.3f}; RSS {state["rss_bytes"] / 1048576:.1f} MiB')
print('All independent recovery integration checks passed.')
