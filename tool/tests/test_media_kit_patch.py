"""Exercise checkout-local patch preparation using a small upstream archive."""

import hashlib
from io import BytesIO
import os
from pathlib import Path
import sys
import tarfile
import tempfile
import unittest
from unittest.mock import patch
from urllib.error import HTTPError, URLError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import media_kit_patch


class MediaKitPatchTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.temp_root = Path(temporary.name)
        self.root = self.temp_root / 'checkout'
        self.root.mkdir()
        self.cache_dir = self.temp_root / 'cache'
        self.package = self.root / media_kit_patch.PACKAGE_PATH
        self.patch_file = self.root / media_kit_patch.PATCH_PATH
        self.patch_file.parent.mkdir(parents=True)
        self.patch_file.write_bytes(b'--- a/source.dart\n+++ b/source.dart\n@@ -1 +1 @@\n-old\n+new\n')
        source = b'old\n'
        archive = BytesIO()
        with tarfile.open(fileobj=archive, mode='w:gz') as tar:
            entry = tarfile.TarInfo('source.dart')
            entry.size = len(source)
            tar.addfile(entry, BytesIO(source))
        self.archive = archive.getvalue()
        self.cached_archive = self.cache_dir / f'media_kit-{media_kit_patch.VERSION}.tar.gz'
        env_patch = patch.dict(os.environ, {media_kit_patch.CACHE_DIR_ENV: str(self.cache_dir)})
        env_patch.start()
        self.addCleanup(env_patch.stop)
        checksum = patch.object(media_kit_patch, 'ARCHIVE_SHA256', hashlib.sha256(self.archive).hexdigest())
        checksum.start()
        self.addCleanup(checksum.stop)

    def _new_checkout(self, name):
        checkout = self.temp_root / name
        patch_file = checkout / media_kit_patch.PATCH_PATH
        patch_file.parent.mkdir(parents=True)
        patch_file.write_bytes(self.patch_file.read_bytes())
        return checkout

    def test_patch_reuses_prepared_copy_offline_and_refreshes_from_cache_when_patch_changes(self):
        source = self.package / 'source.dart'
        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(self.archive)) as mock_urlopen:
            media_kit_patch.prepare(self.root)
        self.assertEqual(mock_urlopen.call_count, 1)
        self.assertEqual(source.read_bytes(), b'new\n')
        self.assertEqual(self.cached_archive.read_bytes(), self.archive)

        with patch.object(media_kit_patch, 'urlopen', side_effect=AssertionError('unexpected network call')):
            media_kit_patch.prepare(self.root, offline=True)
            self.patch_file.write_bytes(self.patch_file.read_bytes().replace(b'+new', b'+updated'))
            media_kit_patch.prepare(self.root, offline=True)
        self.assertEqual(source.read_bytes(), b'updated\n')

    def test_offline_without_prepared_copy_or_cache_fails(self):
        with self.assertRaisesRegex(RuntimeError, 'online first'):
            media_kit_patch.prepare(self.root, offline=True)
        self.assertFalse(self.package.exists())

    def test_fresh_checkout_reuses_warm_cache_offline_and_online(self):
        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(self.archive)) as mock_urlopen:
            media_kit_patch.prepare(self.root)
        self.assertEqual(mock_urlopen.call_count, 1)

        offline_checkout = self._new_checkout('fresh-offline')
        online_checkout = self._new_checkout('fresh-online')
        with patch.object(media_kit_patch, 'urlopen', side_effect=AssertionError('unexpected network call')):
            media_kit_patch.prepare(offline_checkout, offline=True)
            media_kit_patch.prepare(online_checkout, offline=False)

        self.assertEqual((offline_checkout / media_kit_patch.PACKAGE_PATH / 'source.dart').read_bytes(), b'new\n')
        self.assertEqual((online_checkout / media_kit_patch.PACKAGE_PATH / 'source.dart').read_bytes(), b'new\n')

    def test_corrupt_cached_archive_is_ignored_and_replaced_atomically(self):
        self.cache_dir.mkdir(parents=True)
        self.cached_archive.write_bytes(b'corrupt archive bytes')

        with self.assertRaisesRegex(RuntimeError, 'online first'):
            media_kit_patch.prepare(self.root, offline=True)
        self.assertFalse(self.package.exists())

        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(self.archive)) as mock_urlopen:
            media_kit_patch.prepare(self.root)
        self.assertEqual(mock_urlopen.call_count, 1)
        self.assertEqual((self.package / 'source.dart').read_bytes(), b'new\n')
        self.assertEqual(self.cached_archive.read_bytes(), self.archive)
        self.assertEqual(list(self.cache_dir.iterdir()), [self.cached_archive])

    def test_unwritable_cache_dir_does_not_break_prepare(self):
        blocking_file = self.temp_root / 'not-a-directory'
        blocking_file.write_bytes(b'blocker')
        env = {**os.environ, media_kit_patch.CACHE_DIR_ENV: str(blocking_file / 'archives')}

        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(self.archive)):
            media_kit_patch.prepare(self.root, env=env)
        self.assertEqual((self.package / 'source.dart').read_bytes(), b'new\n')

    def test_retries_transient_download_errors_with_backoff(self):
        sleeps = []
        attempts = [
            TimeoutError('The handshake operation timed out'),
            URLError('temporary network failure'),
            BytesIO(self.archive),
        ]

        def flaky_urlopen(*args, **kwargs):
            outcome = attempts.pop(0)
            if isinstance(outcome, BaseException):
                raise outcome
            return outcome

        with patch.object(media_kit_patch, 'urlopen', side_effect=flaky_urlopen) as mock_urlopen:
            media_kit_patch.prepare(self.root, sleep=sleeps.append)
        self.assertEqual(mock_urlopen.call_count, 3)
        self.assertEqual(sleeps, list(media_kit_patch.DOWNLOAD_BACKOFF_SECONDS))
        self.assertEqual((self.package / 'source.dart').read_bytes(), b'new\n')
        self.assertEqual(self.cached_archive.read_bytes(), self.archive)

    def test_download_exhaustion_raises_after_max_attempts(self):
        sleeps = []
        with patch.object(media_kit_patch, 'urlopen', side_effect=TimeoutError('handshake timeout')) as mock_urlopen:
            with self.assertRaisesRegex(TimeoutError, 'handshake timeout'):
                media_kit_patch.prepare(self.root, sleep=sleeps.append)
        self.assertEqual(mock_urlopen.call_count, media_kit_patch.DOWNLOAD_ATTEMPTS)
        self.assertEqual(sleeps, list(media_kit_patch.DOWNLOAD_BACKOFF_SECONDS))
        self.assertFalse(self.package.exists())
        self.assertFalse(self.cached_archive.exists())

    def test_non_transient_http_error_fails_without_retry(self):
        sleeps = []
        not_found = HTTPError(media_kit_patch.ARCHIVE_URL, 404, 'Not Found', hdrs=None, fp=None)
        with patch.object(media_kit_patch, 'urlopen', side_effect=not_found) as mock_urlopen:
            with self.assertRaises(HTTPError):
                media_kit_patch.prepare(self.root, sleep=sleeps.append)
        self.assertEqual(mock_urlopen.call_count, 1)
        self.assertEqual(sleeps, [])

    def test_wrong_archive_digest_cannot_publish_or_cache_a_copy(self):
        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(b'wrong archive')):
            with self.assertRaisesRegex(RuntimeError, 'checksum differs'):
                media_kit_patch.prepare(self.root)
        self.assertFalse(self.package.exists())
        self.assertFalse(self.cached_archive.exists())

    def test_archive_cache_dir_resolution(self):
        self.assertEqual(
            media_kit_patch.archive_cache_dir({media_kit_patch.CACHE_DIR_ENV: '/custom/cache'}),
            Path('/custom/cache'),
        )
        self.assertEqual(
            media_kit_patch.archive_cache_dir({'XDG_CACHE_HOME': '/xdg/cache'}, windows=False),
            Path('/xdg/cache/raft-flutter/archives'),
        )
        self.assertEqual(
            media_kit_patch.archive_cache_dir({}, windows=False),
            Path.home() / '.cache' / 'raft-flutter' / 'archives',
        )
        self.assertEqual(
            media_kit_patch.archive_cache_dir({'LOCALAPPDATA': '/win/local'}, windows=True),
            Path('/win/local/raft-flutter/Cache/archives'),
        )
        self.assertEqual(
            media_kit_patch.archive_cache_dir({}, windows=True),
            Path.home() / '.cache' / 'raft-flutter' / 'archives',
        )

    def test_only_workspace_commands_prepare_the_dependency(self):
        member = self.root / 'app'
        standalone = member / 'tool/example'
        standalone.mkdir(parents=True)
        (member / 'pubspec.yaml').write_text('resolution: workspace\n', encoding='utf-8')
        (standalone / 'pubspec.yaml').write_text('name: example\n', encoding='utf-8')
        needs = media_kit_patch.needs_media_kit
        self.assertTrue(needs(self.root, self.root, ['pub', 'get', '--enforce-lockfile']))
        self.assertTrue(needs(self.root, member, ['--verbose', 'build', 'windows', '--no-pub']))
        self.assertFalse(needs(self.root, standalone, ['pub', 'get']))
        self.assertFalse(needs(self.root, member, ['--version', '--machine']))
        self.assertFalse(needs(self.root, member, ['clean']))

    def test_workspace_can_be_reached_through_a_directory_alias(self):
        member = self.root / 'app'
        member.mkdir()
        (member / 'pubspec.yaml').write_text('resolution: workspace\n', encoding='utf-8')
        alias = self.root.parent / (self.root.name + '-alias')
        try:
            alias.symlink_to(self.root, target_is_directory=True)
        except OSError as error:
            self.skipTest(f'Cannot create a directory alias: {error}')
        self.addCleanup(alias.unlink)
        self.assertTrue(media_kit_patch.needs_media_kit(self.root.resolve(), alias / 'app', ['pub', 'get']))
