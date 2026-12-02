import pathlib
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tool"))

import pack_zh_l10n  # noqa: E402
import upstream_sync  # noqa: E402


class PackZhL10nTest(unittest.TestCase):
    def test_packed_zh_is_up_to_date(self):
        self.assertEqual(
            pack_zh_l10n.main(["--check"]),
            0,
            "run python3 tool/pack_zh_l10n.py",
        )

    def test_upstream_sync_reads_canonical_zh_catalog(self):
        ix = upstream_sync.build_our_index(ROOT)
        self.assertGreaterEqual(len(ix.catalog), 7500)


if __name__ == "__main__":
    unittest.main()
