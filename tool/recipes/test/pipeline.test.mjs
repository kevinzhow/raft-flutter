// End-to-end checks of the generated recipe data.
//  - every tv$1(...) call in raft-ui is extracted with literal options;
//  - every class is resolved by Tailwind or listed in unresolved.json;
//  - Button spot values;
//  - the raft_ui router (gen_router.mjs) matches the committed files;
//  - the pipeline is deterministic and the committed outputs are up to date.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, readdirSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, relative, resolve } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import * as acorn from 'acorn';
import { loadBundle } from '../lib/bundle.mjs';
import {cascade} from '../lib/cascade.mjs';

const here = fileURLToPath(new URL('.', import.meta.url));
const tool = resolve(here, '..');
const repo = resolve(tool, '../..');
const source = process.env.RAFT_UI_SOURCE ?? '/tmp/rui';
const build = join(repo, 'build/recipes');
const raw = JSON.parse(readFileSync(join(build, 'recipes.raw.json'), 'utf8'));
const model = JSON.parse(readFileSync(join(build, 'recipes.json'), 'utf8'));

test('every tv$1 call is extracted with literal options', () => {
  const { code, aliasToLocal } = loadBundle(source);
  const callees = new Set(['tv$1', ...[...aliasToLocal].filter(([, l]) => l === 'tv$1').map(([a]) => a)]);
  let calls = 0;
  const walk = (n) => {
    if (!n || typeof n.type !== 'string') return;
    if (n.type === 'CallExpression' && n.callee.type === 'Identifier' && callees.has(n.callee.name)) calls++;
    for (const [k, v] of Object.entries(n)) {
      if (k === 'loc') continue;
      if (Array.isArray(v)) v.forEach(walk);
      else if (v && typeof v === 'object') walk(v);
    }
  };
  walk(acorn.parse(code, { ecmaVersion: 'latest', sourceType: 'module' }));
  const products = raw.recipes.filter((r) => r.region?.startsWith('Web '));
  assert.equal(products.length, raw.productRecipeCount ?? 0);
  assert.equal(raw.recipes.length - products.length, calls);
  assert.equal(raw.rawCallCount, calls);
  assert.equal(model.recipes.length, calls + products.length);
  for (const product of products) {
    assert.match(product.region, /^Web src\/.+\.tsx? sha256:[a-f0-9]{64}(; src\/.+\.tsx? sha256:[a-f0-9]{64})*$/);
    assert.ok(model.recipes.some((r) => r.name === product.name), product.name);
  }
  assert.deepEqual(raw.recipes.filter((r) => r.nonLiteral.length).map((r) => r.name), []);
  assert.equal(new Set(raw.recipes.map((r) => r.name)).size, calls + products.length);
});

test('every class is resolved, descendant, a marker, or explicitly unresolved', () => {
  const known = JSON.parse(readFileSync(join(tool, 'unresolved.json'), 'utf8')).classes;
  const statuses = new Set(['resolved', 'descendant', 'marker', 'no-css']);
  for (const u of model.utilities) assert.ok(statuses.has(u.status), u.name);
  const noCss = model.utilities.filter((u) => u.status === 'no-css').map((u) => u.name).sort();
  assert.deepEqual(noCss, Object.keys(known).sort(), 'no-css classes must match tool/recipes/unresolved.json');
  for (const u of model.utilities.filter((x) => x.status === 'marker')) assert.match(u.name, /^(group|peer)(\/[\w-]+)?$/);
  for (const u of model.utilities.filter((x) => x.status === 'resolved' || x.status === 'descendant')) {
    assert.ok(u.layers.length > 0 && u.layers.every((l) => l.decls.length > 0), u.name);
  }
});

test('condition atoms follow the documented grammar', () => {
  // Complex DOM predicates remain explicit state flags; family adapters must
  // supply them from their actual ancestry. Never discard the predicate.
  const re = /^(not:)?([a-z-]+(\*|\^|\$|~|\|)?=[^ ]+|[a-z-]+|(width|height|container-width)(>=|<=|<|>)[\d.]+|dir\((ltr|rtl)\)|(?:is|nth-child)\(.+\)|\(.+\)|has:.+|(group|peer)(\/[\w-]+)?:.+|ancestor:.+|in:.+|container:[\w-]+ \(width (?:>=|<) [\d.]+(?:rem|px)\))$/;
  const bad = new Set();
  for (const u of model.utilities) for (const l of u.layers) for (const a of l.atoms) for (const branch of (a.startsWith('any:') ? a.slice(4).split('|') : [a])) for (const term of branch.split('&')) if (!re.test(term.replace(/^device-height/, 'height'))) bad.add(term);
  assert.deepEqual([...bad], []);
});

test('responsive typography keeps coarse and narrow devices at the base scale', () => {
  const index = model.utilities.findIndex(u => u.name === 'text-body');
  for (const [width, fine, expected] of [[390, false, 16], [390, true, 16], [1280, false, 16], [1280, true, 14]]) {
    const style = cascade(model.utilities, [index], {width, flags: new Set(fine ? ['pointer-fine'] : [])}, {
      registered: new Map(Object.entries(model.registered)), isToken: () => false,
    });
    assert.equal(style.get('self').get('font-size').v, expected, `${width} fine=${fine}`);
  }
});

test('horizontal overflow mask follows logical start and end', () => {
  const index = model.utilities.findIndex(u => u.name === 'mask-fade-x');
  const mask = (overflow, rtl) => {
    const flags = new Set(['data-overflow=' + overflow, ...(rtl ? ['dir(rtl)'] : [])]);
    return cascade(model.utilities, [index], {flags}, {
      registered: new Map(Object.entries(model.registered)),
      isToken: (name) => name === '--fade-edge',
    }).get('self').get('mask-image');
  };
  for (const [overflow, rtl, expected] of [
    ['start', false, 'right'], ['end', false, 'left'],
    ['start', true, 'left'], ['end', true, 'right'],
  ]) {
    assert.equal(mask(overflow, rtl).args[0].items[1].v, expected);
  }
  assert.deepEqual(mask('both', true), mask('both', false));
  assert.equal(mask('none', true), undefined);
});

test('MemberChoiceList retains its always-search scroller and fill branch', () => {
  const recipe = model.recipes.find(r => r.name === 'webMemberPicker');
  const scroll = recipe.combos.find(c => c.props.fill === 'false');
  const fill = recipe.combos.find(c => c.props.fill === 'true');
  const style = (combo, slot) => model.resolved[combo.slots[slot]].self.base;
  assert.equal(style(scroll, 'scroller')['max-height'], 288);
  assert.equal(style(scroll, 'scroller').padding, 4);
  assert.equal(style(fill, 'scroller')['max-height'], undefined);
  assert.deepEqual(style(scroll, 'rows').gap, {row: 2, column: 0});
});

test('Button spot values from the published raft-ui package', () => {
  const r = model.recipes.find((x) => x.name === 'buttonVariants');
  assert.deepEqual(Object.keys(r.definition.variants), ['variant', 'size']);
  const combo = (props) => r.combos.find((c) => Object.entries(props).every(([k, v]) => c.props[k] === v));
  const self = (props) => model.resolved[combo(props).slots.root].self;
  const md = self({ variant: 'default', size: 'md' });
  const smallControlBase = {token: 'controlHeightSmall', fallback: 32};
  assert.deepEqual(md.base.height, smallControlBase);
  assert.equal(md.states['pointer-fine+width>=768'].height, 34);
  assert.deepEqual(md.base.padding, { top: 0, right: 12, bottom: 0, left: 12 });
  assert.equal(md.base['font-size'], 13);
  assert.equal(md.base['font-weight'], 700);
  assert.equal(md.base['border-width'], 1.5);
  assert.equal(md.base['border-radius'], 8);
  assert.deepEqual(md.base['background-color'], { token: 'layerCard' });
  // The source sizes xs, sm and md share the small control height.
  for (const size of ['xs', 'sm']) assert.deepEqual(self({ variant: 'default', size }).base.height, smallControlBase);
  const lg = self({ variant: 'default', size: 'lg' });
  assert.deepEqual(lg.base.height, {token: 'controlHeight'});
  assert.equal(lg.base['font-size'], 15);
  // Disabled swaps to the muted fill; it no longer fades to 40%.
  assert.equal(md.states['aria-disabled=true']['opacity'], '100%');
  assert.deepEqual(md.states['aria-disabled=true']['background-color'], { token: 'fillMuted' });
  // Primary is a sticker: attention fill, sticker-ink border, press overlay.
  const primary = r.definition.variants.variant.primary.root.join(' ');
  assert.ok(primary.includes('bg-attention-400'));
  assert.ok(primary.includes('border-sticker-ink'));
  assert.ok(primary.includes('hover:overlay-sticker-medium'));
  const bg = model.utilities.find((u) => u.name === 'bg-attention-400').layers[0].decls[0].value;
  assert.equal(bg.token, 'attention400');
  const hover = model.utilities.find((u) => u.name === 'hover:overlay-sticker-medium').layers[0];
  assert.deepEqual(hover.atoms, ['hover']);
});

function files(dir) {
  const out = [];
  for (const f of readdirSync(dir)) {
    const p = join(dir, f);
    if (statSync(p).isDirectory()) out.push(...files(p));
    else out.push(p);
  }
  return out.sort();
}

test('pipeline is deterministic and committed outputs are current', { timeout: 120000 }, () => {
  const runs = [mkdtempSync(join(tmpdir(), 'recipes-a-')), mkdtempSync(join(tmpdir(), 'recipes-b-'))];
  try {
    for (const dir of runs) {
      const node = process.execPath;
      execFileSync(node, [join(tool, 'extract.mjs'), '--source', source, '--out', join(dir, 'build')], { stdio: 'pipe' });
      execFileSync(node, [join(tool, 'resolve.mjs'), '--source', source, '--out', join(dir, 'build'), '--docs', join(dir, 'docs/component-recipes.md')], { stdio: 'pipe' });
      execFileSync(node, [join(tool, 'gen_dart.mjs'), '--build', join(dir, 'build'), '--package', join(dir, 'pkg')], { stdio: 'pipe' });
    }
    const [a, b] = runs.map((d) => files(d).map((f) => [relative(d, f), readFileSync(f)]));
    assert.deepEqual(a.map(([f]) => f), b.map(([f]) => f));
    for (let i = 0; i < a.length; i++) assert.ok(a[i][1].equals(b[i][1]), `non-deterministic output: ${a[i][0]}`);
    // Committed generated files match a fresh run.
    const committed = [
      ['docs/component-recipes.md', 'docs/component-recipes.md'],
      ...files(join(runs[0], 'pkg')).map((f) => {
        const rel = relative(join(runs[0], 'pkg'), f);
        return [join('pkg', rel), join('packages/raft_theme', rel)];
      }),
    ];
    for (const [fresh, repoPath] of committed) {
      assert.ok(readFileSync(join(runs[0], fresh)).equals(readFileSync(join(repo, repoPath))), `${repoPath} is stale; run tool/recipes/run`);
    }
  } finally {
    for (const d of runs) rmSync(d, { recursive: true, force: true });
  }
});

test('the raft_ui recipe router is current', () => {
  execFileSync(process.execPath, [join(tool, 'gen_router.mjs'), '--check'], { stdio: 'pipe' });
});

test('short-head deltas and screen-height witnesses reach the published artifacts', () => {
  const docs = readFileSync(join(repo, 'docs/component-recipes.md'), 'utf8');
  assert.match(docs, /any:height<=600.*headerHeightShort/);
  const fixture = JSON.parse(readFileSync(join(repo, 'packages/raft_theme/test/recipes/recipe_parity_cases.g.json'), 'utf8'));
  assert.ok(fixture.cases.some(c => c.height === 600 && JSON.stringify(c.expected).includes('headerHeightShort')));
  assert.ok(fixture.cases.some(c => c.deviceHeight === 699.98 && c.width < 768 && JSON.stringify(c.expected).includes('headerHeightShort')));
});
