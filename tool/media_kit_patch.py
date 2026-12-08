"""Prepare the pinned media_kit dependency without changing Pub's shared cache."""

import hashlib
from http.client import HTTPException
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import time
from urllib.error import HTTPError
from urllib.request import urlopen

VERSION = '1.2.6'
ARCHIVE_URL = f'https://pub.dev/api/archives/media_kit-{VERSION}.tar.gz'
ARCHIVE_SHA256 = 'ae9e79597500c7ad6083a3c7b7b7544ddabfceacce7ae5c9709b0ec16a5d6643'
PATCH_PATH = Path('tool/reference-patches/media_kit.patch')
PACKAGE_PATH = Path('.dart_tool/patched/media_kit')
STAMP_NAME = '.raft-patch'
CACHE_DIR_ENV = 'RAFT_MEDIA_KIT_CACHE_DIR'
DOWNLOAD_ATTEMPTS = 3
DOWNLOAD_BACKOFF_SECONDS = (1.0, 2.0)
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


def archive_cache_dir(env=None, *, windows=None):
    environ = os.environ if env is None else env
    override = environ.get(CACHE_DIR_ENV)
    if override:
        return Path(override).expanduser()
    is_windows = (os.name == 'nt') if windows is None else windows
    if is_windows:
        local_app_data = environ.get('LOCALAPPDATA')
        if local_app_data:
            return Path(local_app_data) / 'raft-flutter' / 'Cache' / 'archives'
        return Path.home() / '.cache' / 'raft-flutter' / 'archives'
    xdg_cache = environ.get('XDG_CACHE_HOME')
    if xdg_cache:
        return Path(xdg_cache).expanduser() / 'raft-flutter' / 'archives'
    return Path.home() / '.cache' / 'raft-flutter' / 'archives'


def _cached_archive_path(env=None):
    return archive_cache_dir(env) / f'media_kit-{VERSION}.tar.gz'


def _sha256_file(path):
    with path.open('rb') as data:
        return hashlib.file_digest(data, 'sha256').hexdigest()


def _matches_archive_digest(path):
    try:
        return path.is_file() and _sha256_file(path) == ARCHIVE_SHA256
    except OSError:
        return False


def _copy_verified_cache(cached, destination):
    try:
        shutil.copyfile(cached, destination)
    except OSError:
        return False
    return _sha256_file(destination) == ARCHIVE_SHA256


def _store_cached_archive(source, destination):
    temp_path = None
    try:
        destination.parent.mkdir(parents=True, exist_ok=True)
        fd, temp_name = tempfile.mkstemp(prefix=f'.{destination.name}.', suffix='.tmp', dir=destination.parent)
        temp_path = Path(temp_name)
        try:
            with os.fdopen(fd, 'wb') as output, source.open('rb') as data:
                shutil.copyfileobj(data, output)
            os.replace(temp_path, destination)
            temp_path = None
        finally:
            if temp_path is not None:
                temp_path.unlink(missing_ok=True)
    except OSError:
        return


def _download_archive(destination, *, attempts=DOWNLOAD_ATTEMPTS, backoff=DOWNLOAD_BACKOFF_SECONDS, sleep=time.sleep):
    for attempt in range(attempts):
        try:
            with urlopen(ARCHIVE_URL, timeout=30) as response, destination.open('wb') as output:
                shutil.copyfileobj(response, output)
            return
        except (OSError, HTTPException) as error:
            if isinstance(error, HTTPError) and error.code < 500 and error.code != 429:
                raise
            if attempt + 1 >= attempts:
                raise
            delay = backoff[min(attempt, len(backoff) - 1)] if backoff else 0
            if delay > 0:
                sleep(delay)


def prepare(root, *, offline=False, env=None, sleep=None):
    patch = (root / PATCH_PATH).read_bytes()
    fingerprint = f'{ARCHIVE_SHA256}\n{hashlib.sha256(patch).hexdigest()}\n'
    package = root / PACKAGE_PATH
    if _prepared(package, fingerprint):
        return
    cached = _cached_archive_path(env)
    if offline and not _matches_archive_digest(cached):
        raise RuntimeError('run tool/flutter pub get --enforce-lockfile online first '
                           'to prepare the patched dependency for this checkout')

    package.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=package.parent) as temporary:
        temporary = Path(temporary)
        archive = temporary / 'media_kit.tar.gz'
        if not _copy_verified_cache(cached, archive):
            if offline:
                raise RuntimeError('run tool/flutter pub get --enforce-lockfile online first '
                                   'to prepare the patched dependency for this checkout')
            _download_archive(archive, sleep=time.sleep if sleep is None else sleep)
            if _sha256_file(archive) != ARCHIVE_SHA256:
                raise RuntimeError(f'pub.dev archive checksum differs for media_kit {VERSION}')
            _store_cached_archive(archive, cached)
        staged = temporary / 'media_kit'
        staged.mkdir()
        with tarfile.open(archive, 'r:gz') as tar:
            tar.extractall(staged, filter='data')

        # Run against the extracted archive, with context and only worktree changes.
        subprocess.run(['git', 'apply', '--no-index', '--whitespace=nowarn', '-'],
                       cwd=staged, input=patch, env=env, check=True)
        (staged / STAMP_NAME).write_bytes(fingerprint.encode('ascii'))
        _publish(package, staged, fingerprint)
