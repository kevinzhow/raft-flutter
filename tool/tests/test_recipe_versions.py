"""The generated component recipes, web theme packs and their docs must carry
the raft-ui version pinned in docs/source-reference.json.

A baseline bump that updates the pin without regenerating the recipe layer
leaves every component on the old design system without any test failing.
"""
import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
PIN = ROOT / 'docs/source-reference.json'
RECIPES = ROOT / 'packages/raft_theme/lib/recipes'
THEME_PACKS = ROOT / 'packages/raft_theme/lib/src/web_packs.g.dart'
RECIPE_DOC = ROOT / 'docs/component-recipes.md'


class RecipeVersionsTest(unittest.TestCase):
    def test_recipe_layer_matches_the_pinned_raft_ui_version(self):
        version = json.loads(PIN.read_text())['raftUiNpmVersion']
        headers = {}
        for path in sorted(RECIPES.glob('*.g.dart')):
            if path.name == 'recipe_utilities.g.dart':
                continue
            text = '\n'.join(path.read_text().splitlines()[:3])
            match = re.search(r'raft-ui (?:package )?([0-9]+\.[0-9]+\.[0-9]+)', text)
            self.assertIsNotNone(match, f'{path.name}: no raft-ui version header')
            headers[path.name] = match.group(1)
        self.assertTrue(headers, 'no generated recipe files found')
        stale = {name: v for name, v in headers.items() if v != version}
        self.assertEqual(stale, {}, f'recipes generated from another raft-ui version than {version}')

        doc = RECIPE_DOC.read_text().splitlines()[2]
        self.assertIn(f'from raft-ui {version} ', doc, 'docs/component-recipes.md names another version')

    def test_web_theme_packs_match_the_pinned_raft_ui_version(self):
        version = json.loads(PIN.read_text())['raftUiNpmVersion']
        source = THEME_PACKS.read_text()
        found = re.findall(r'"(?:themesVersion|version)": "([^"]+)"', source)
        self.assertTrue(found, 'web_packs.g.dart has no theme versions')
        stale = sorted({v for v in found if v != version})
        self.assertEqual(stale, [], f'web theme packs carry another raft-ui version than {version}')
        self.assertIn(f'Raft UI {version} themes.css', source)


if __name__ == '__main__':
    unittest.main()
