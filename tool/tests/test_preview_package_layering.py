"""The dev-only preview packages keep raft_ui away from the app.

`packages/raft_ui` dev-depends on `packages/raft_previews`, so that package must
not reach `package:raft_flutter`; the app's own previews live in
`packages/raft_app_previews`, which only `apps/raft_flutter` dev-depends on.

Nothing else catches a regression here: `avoid_preview_in_lib` (tool/raft_lints)
guards the shipped `lib/` trees, not which package a preview sits in, and pub
resolves the edge happily because every package is in the same workspace.
"""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
APP_PACKAGE = 'package:raft_flutter/'


def declared_dependencies(pubspec, section):
    """Package names under one top-level section (`dependencies:` or `dev_dependencies:`)."""
    names = set()
    current = None
    for line in pubspec.read_text(encoding='utf-8').splitlines():
        if re.match(r'^[a-z_]+:', line):
            current = line.split(':', 1)[0]
            continue
        match = re.match(r'^  ([a-z_0-9]+):', line)
        if match and current == section:
            names.add(match.group(1))
    return names


class PreviewPackageLayeringTest(unittest.TestCase):
    def test_the_raft_ui_preview_package_does_not_depend_on_the_app(self):
        pubspec = ROOT / 'packages/raft_previews/pubspec.yaml'
        self.assertEqual(declared_dependencies(pubspec, 'dependencies'), {'flutter', 'raft_ui'},
                         'see this test\'s docstring')
        self.assertEqual(declared_dependencies(pubspec, 'dev_dependencies'), set())

    def test_no_preview_in_that_package_imports_the_app(self):
        offenders = sorted(
            str(path.relative_to(ROOT))
            for path in (ROOT / 'packages/raft_previews/lib').rglob('*.dart')
            if APP_PACKAGE in path.read_text(encoding='utf-8'))
        self.assertEqual(offenders, [], 'move these to packages/raft_app_previews/lib')

    def test_raft_ui_only_dev_depends_on_the_app_free_package(self):
        pubspec = ROOT / 'packages/raft_ui/pubspec.yaml'
        runtime = declared_dependencies(pubspec, 'dependencies')
        dev = declared_dependencies(pubspec, 'dev_dependencies')
        self.assertIn('raft_previews', dev)
        self.assertNotIn('raft_previews', runtime)
        self.assertNotIn('raft_app_previews', runtime | dev)

    def test_the_app_dev_depends_on_its_own_preview_package(self):
        pubspec = ROOT / 'apps/raft_flutter/pubspec.yaml'
        self.assertIn('raft_app_previews', declared_dependencies(pubspec, 'dev_dependencies'))
        self.assertNotIn('raft_app_previews', declared_dependencies(pubspec, 'dependencies'))

    def test_both_preview_packages_are_workspace_members(self):
        workspace = (ROOT / 'pubspec.yaml').read_text(encoding='utf-8')
        for package in ['packages/raft_previews', 'packages/raft_app_previews']:
            self.assertIn(f'  - {package}\n', workspace)


if __name__ == '__main__':
    unittest.main()
