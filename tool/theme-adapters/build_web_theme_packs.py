#!/usr/bin/env python3
"""Build the Web v1.71.2 theme packs (Raft UI 0.118.0 `themes.css`) for raft_theme.

The Web app ships eleven looks (design/foundations/themes.md): Raft Yellow is
the foundation (`assets/themes/raft.theme.json`, built by build_raft_pack.py)
and ten themes override a handful of colour tokens per mode on top of it:
`@botiverse/raft-ui` `dist/themes.css` (vendored here as
`tool/design-source/raft-ui-0.118.0/themes.css`; byte-identical to 0.119.1's).

Each theme block in themes.css sets CSS custom properties (oklch() colours,
`var(--token)` references, `color-mix(in oklch, …)`) on `.light[data-theme=x]`
and `.dark[data-theme=x]`. This script resolves them against the current
raft-ui token scopes (tool/gen-tokens `RaftUiModel`, the same colour pipeline
Chrome paints with) and writes one `raft-theme/1` pack per theme that
`extends: "raft"` with those colours for light and dark.

It also exports each theme's frame decor (`--theme-decor-top` / `-rail`,
inline SVG data URIs) to `assets/themes/decor/<id>-top.svg` / `-rail.svg`.

  python3 tool/theme-adapters/build_web_theme_packs.py           # write
  python3 tool/theme-adapters/build_web_theme_packs.py --check   # exit 1 when stale
"""
from __future__ import annotations

import argparse
import importlib.machinery
import importlib.util
import json
import pathlib
import re
import sys
import urllib.parse

ROOT = pathlib.Path(__file__).resolve().parents[2]
THEMES_CSS = 'tool/design-source/raft-ui-0.118.0/themes.css'
RAFT_PACK = 'packages/raft_theme/assets/themes/raft.theme.json'
PACK_DIR = 'packages/raft_theme/assets/themes'
DECOR_DIR = 'packages/raft_theme/assets/themes/decor'
PACK_DART = 'packages/raft_theme/lib/src/web_packs.g.dart'
PACK_VERSION = '0.118.0'

# AUTHORED: the Web theme ids in `packages/shared/src/raftThemes.ts` order
# (raft is the foundation pack, built elsewhere) and their picker names
# (`packages/web/src/i18n/messages/{en,zh-cn}.ts` settings.theme.name.*).
THEMES = [
    ('boring', 'Boring Gray', '无聊灰'),
    ('bots', 'Bots', '机器人'),
    ('critters', 'Critters', '小动物'),
    ('space', 'Space', '太空'),
    ('desk', 'Desk', '工位'),
    ('food', 'Food', '食物'),
    ('quest', 'Quest', '冒险'),
    ('weather', 'Weather', '天气'),
    ('plants', 'Plants', '植物'),
    ('spooky', 'Spooky', '怪谈'),
]


def gen_tokens_module():
    loader = importlib.machinery.SourceFileLoader('gen_tokens', str(ROOT / 'tool/gen-tokens'))
    spec = importlib.util.spec_from_loader('gen_tokens', loader)
    module = importlib.util.module_from_spec(spec)
    sys.modules['gen_tokens'] = module
    loader.exec_module(module)
    return module


def color_text(gen, c):
    r, g, b = c.bytes()
    if c.alpha >= 1:
        return f'#{r:02x}{g:02x}{b:02x}'
    alpha = f'{c.alpha:.6f}'.rstrip('0').rstrip('.')
    return f'rgba({r} {g} {b} / {alpha or "0"})'


def build():
    gen = gen_tokens_module()
    model = gen.RaftUiModel()
    rules = gen.parse_rules(gen.strip_comments((ROOT / THEMES_CSS).read_text()))
    base = json.loads((ROOT / RAFT_PACK).read_text())
    pack_keys = set(base['modes']['light']['colors'])
    outputs = {}
    decor_files = {}
    names = {}

    for theme_id, en, zh in THEMES:
        light_decls = None
        dark_decls = None
        decor = {}
        for rule in rules:
            prelude = gen.norm_sel(rule.prelude)
            if f'data-theme="{theme_id}"' not in prelude:
                continue
            decls = gen.declarations(rule.body)
            if prelude.startswith(f'.light[data-theme="{theme_id}"]'):
                if light_decls is not None:
                    raise SystemExit(f'gen: two light blocks for {theme_id}')
                light_decls = decls
            elif prelude == f'.dark[data-theme="{theme_id}"]':
                if dark_decls is not None:
                    raise SystemExit(f'gen: two dark blocks for {theme_id}')
                dark_decls = decls
            elif prelude == f':is(:root, .light, .dark)[data-theme="{theme_id}"]':
                decor = decls
        if light_decls is None or dark_decls is None:
            raise SystemExit(f'gen: theme {theme_id} has no light or dark block in {THEMES_CSS}')

        modes = {}
        for mode, decls in (('light', light_decls), ('dark', dark_decls)):
            scope = gen.Scope({**model.scopes[mode].decls, **decls})
            colors = {}
            for name, value in decls.items():
                if name.startswith('--theme-decor'):
                    continue
                key = name[2:]
                if key not in pack_keys:
                    raise SystemExit(f'gen: {theme_id} {mode} {name}: no colour slot in the raft pack')
                colors[key] = color_text(gen, gen.parse_color(scope.resolve(name)))
            modes[mode] = {'colors': dict(sorted(colors.items()))}

        pack = {
            'format': 'raft-theme/1',
            'id': theme_id,
            'name': {'en': en, 'zh': zh},
            'version': PACK_VERSION,
            'extends': 'raft',
            'builtIn': True,
            'author': 'Raft Design System',
            'source': {'themes': THEMES_CSS, 'themesVersion': PACK_VERSION},
            'modes': modes,
        }
        text = json.dumps(pack, ensure_ascii=False, indent=2) + '\n'
        outputs[f'{PACK_DIR}/{theme_id}.theme.json'] = text
        names[theme_id] = text

        for slot in ('top', 'rail'):
            raw = decor.get(f'--theme-decor-{slot}')
            if raw is None:
                continue
            m = re.fullmatch(r'url\("data:image/svg\+xml,(.+)"\)', raw.strip(), re.S)
            if not m:
                raise SystemExit(f'gen: {theme_id} --theme-decor-{slot} is not an SVG data URI')
            svg = urllib.parse.unquote(m.group(1))
            if not svg.lstrip().startswith('<svg'):
                raise SystemExit(f'gen: {theme_id} --theme-decor-{slot} did not decode to SVG')
            decor_files[f'{DECOR_DIR}/{theme_id}-{slot}.svg'] = svg + '\n'

    lines = [
        '// GENERATED - do not edit. Regenerate with',
        '// `python3 tool/theme-adapters/build_web_theme_packs.py`.',
        '//',
        '// The Web v1.71.2 theme packs (Raft UI 0.118.0 themes.css) as compile-time',
        '// constants so the first frame can be themed synchronously. Each pack',
        '// extends `raft` and overrides only the colours themes.css sets.',
        '//',
        '// ignore_for_file: lines_longer_than_80_chars',
        'library;',
        '',
        '/// Theme ids in the Web picker order (`RAFT_THEME_IDS` without `raft`).',
        'const List<String> webThemePackIds = <String>[',
    ]
    for theme_id, _, _ in THEMES:
        lines.append(f"  '{theme_id}',")
    lines += [
        '];',
        '',
        'const Map<String, String> webThemePacksJson = <String, String>{',
    ]
    for theme_id, _, _ in THEMES:
        lines.append(f"  '{theme_id}': r'''{names[theme_id]}''',")
    lines.append('};')
    lines.append('')
    outputs[PACK_DART] = '\n'.join(lines)
    outputs.update(decor_files)
    return outputs


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    outputs = build()
    if args.check:
        stale = [name for name, text in outputs.items()
                 if not (ROOT / name).exists() or (ROOT / name).read_text() != text]
        if stale:
            print('stale: ' + ', '.join(stale) +
                  '; run python3 tool/theme-adapters/build_web_theme_packs.py')
            return 1
        print(f'{len(outputs)} web theme pack files are current')
        return 0
    for name, text in outputs.items():
        path = ROOT / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        print(f'wrote {name}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
