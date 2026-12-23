"""tool/theme-adapters/build_web_theme_packs.py: the Web theme packs are current."""
import pathlib
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / 'tool/theme-adapters/build_web_theme_packs.py'


class BuildWebThemePacksTest(unittest.TestCase):
    def test_packs_are_current(self):
        result = subprocess.run([sys.executable, str(SCRIPT), '--check'],
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_every_theme_has_a_pack(self):
        for theme_id in ['boring', 'bots', 'critters', 'space', 'desk', 'food',
                         'quest', 'weather', 'plants', 'spooky']:
            pack = ROOT / f'packages/raft_theme/assets/themes/{theme_id}.theme.json'
            self.assertTrue(pack.exists(), theme_id)


if __name__ == '__main__':
    unittest.main()
