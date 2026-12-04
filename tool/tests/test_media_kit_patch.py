"""Exercise checkout-local patch preparation using a small upstream archive."""

import hashlib
from io import BytesIO
from pathlib import Path
import sys
import tarfile
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import media_kit_patch


class MediaKitPatchTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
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
        checksum = patch.object(media_kit_patch, 'ARCHIVE_SHA256', hashlib.sha256(self.archive).hexdigest())
        checksum.start()
        self.addCleanup(checksum.stop)

    def test_patch_reuses_prepared_copy_offline_and_refreshes_when_patch_changes(self):
        source = self.package / 'source.dart'
        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(self.archive)):
            media_kit_patch.prepare(self.root)
        self.assertEqual(source.read_bytes(), b'new\n')
        media_kit_patch.prepare(self.root, offline=True)
        self.patch_file.write_bytes(self.patch_file.read_bytes().replace(b'+new', b'+updated'))
        with self.assertRaisesRegex(RuntimeError, 'online first'):
            media_kit_patch.prepare(self.root, offline=True)
        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(self.archive)):
            media_kit_patch.prepare(self.root)
        self.assertEqual(source.read_bytes(), b'updated\n')

    def test_wrong_archive_digest_cannot_publish_a_copy(self):
        with patch.object(media_kit_patch, 'urlopen', return_value=BytesIO(b'wrong archive')):
            with self.assertRaisesRegex(RuntimeError, 'checksum differs'):
                media_kit_patch.prepare(self.root)
        self.assertFalse(self.package.exists())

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
