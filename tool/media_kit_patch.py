"""Prepare the pinned media_kit dependency without changing Pub's shared cache."""

import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
from urllib.request import urlopen

VERSION = '1.2.6'
ARCHIVE_URL = f'https://pub.dev/api/archives/media_kit-{VERSION}.tar.gz'
ARCHIVE_SHA256 = 'ae9e79597500c7ad6083a3c7b7b7544ddabfceacce7ae5c9709b0ec16a5d6643'
PATCH_PATH = Path('tool/reference-patches/media_kit.patch')
PACKAGE_PATH = Path('.dart_tool/patched/media_kit')
STAMP_NAME = '.raft-patch'
WORKSPACE_COMMANDS = {'analyze', 'assemble', 'build', 'drive', 'install', 'pub', 'run', 'test',
                      'widget-preview'}


def needs_media_kit(root, cwd, args):
    command = next((arg for arg in args if not arg.startswith('-')), None)
    if command not in WORKSPACE_COMMANDS or '--help' in args:
        return False
    # Windows checkouts may be reached through a short junction path.
    cwd = cwd.resolve()
    if not cwd.is_relative_to(root):
        return False
    # The lint tool and bindings generator have independent lockfiles.
    for directory in (cwd, *cwd.parents):
        if directory == root:
            return True
        pubspec = directory / 'pubspec.yaml'
        if pubspec.is_file():
            return 'resolution: workspace' in pubspec.read_text(encoding='utf-8')
    return False


def _prepared(package, fingerprint):
    try:
        return (package / STAMP_NAME).read_text(encoding='ascii') == fingerprint
    except FileNotFoundError:
        return False


def _publish(package, staged, fingerprint):
    # A fresh checkout can run more than one Flutter command at once.
    with package.with_suffix('.lock').open('a+b') as lock:
        if os.name == 'nt':
            import msvcrt
            msvcrt.locking(lock.fileno(), msvcrt.LK_LOCK, 1)
        else:
            import fcntl
            fcntl.flock(lock, fcntl.LOCK_EX)
        if _prepared(package, fingerprint):
            return
        if package.exists():
            shutil.rmtree(package)
        staged.rename(package)


def prepare(root, *, offline=False, env=None):
    patch = (root / PATCH_PATH).read_bytes()
    fingerprint = f'{ARCHIVE_SHA256}\n{hashlib.sha256(patch).hexdigest()}\n'
    package = root / PACKAGE_PATH
    if _prepared(package, fingerprint):
        return
    if offline:
        raise RuntimeError('run tool/flutter pub get --enforce-lockfile online first '
                           'to prepare the patched dependency for this checkout')

    package.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=package.parent) as temporary:
        temporary = Path(temporary)
        archive = temporary / 'media_kit.tar.gz'
        with urlopen(ARCHIVE_URL, timeout=30) as response, archive.open('wb') as output:
            shutil.copyfileobj(response, output)
        with archive.open('rb') as data:
            if hashlib.file_digest(data, 'sha256').hexdigest() != ARCHIVE_SHA256:
                raise RuntimeError(f'pub.dev archive checksum differs for media_kit {VERSION}')
        staged = temporary / 'media_kit'
        staged.mkdir()
        with tarfile.open(archive, 'r:gz') as tar:
            tar.extractall(staged, filter='data')

        # Run against the extracted archive, with context and only worktree changes.
        subprocess.run(['git', 'apply', '--no-index', '--whitespace=nowarn', '-'],
                       cwd=staged, input=patch, env=env, check=True)
        (staged / STAMP_NAME).write_bytes(fingerprint.encode('ascii'))
        _publish(package, staged, fingerprint)
