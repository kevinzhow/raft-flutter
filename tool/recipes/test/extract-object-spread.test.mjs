import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

const extract = fileURLToPath(new URL('../extract.mjs', import.meta.url));

function extractFixture(t, body) {
  const path = mkdtempSync(join(tmpdir(), 'raft-recipe-object-spread-'));
  t.after(() => rmSync(path, {recursive: true, force: true}));
  mkdirSync(join(path, 'dist'));
  writeFileSync(join(path, 'package.json'), '{"name":"fixture","version":"0.0.0"}');
  writeFileSync(join(path, 'dist/index.mjs'), `
    import { tv } from "tailwind-variants";
    const tv$1 = (options) => tv(options);
    ${body}
  `);
  const output = join(path, 'out');
  const result = spawnSync(process.execPath, [extract, '--source', path, '--out', output], {
    encoding: 'utf8',
    env: {...process.env, RAFT_WEB_CSS: ''},
  });
  return {result, output};
}

test('statically resolved object spreads preserve variants and override order', (t) => {
  const {result, output} = extractFixture(t, `
    const headingColors = { default: ["text-foreground"], note: ["text-foreground-hint"] };
    const textColors = { ...headingColors, default: ["text-brand-strong"], muted: ["text-foreground-muted"] };
    const sans = tv$1({ variants: { variant: textColors } });
  `);
  assert.equal(result.status, 0, result.stderr);
  const {recipes} = JSON.parse(readFileSync(join(output, 'recipes.raw.json'), 'utf8'));
  assert.deepEqual(recipes[0].options.variants.variant, {
    default: ['text-brand-strong'],
    note: ['text-foreground-hint'],
    muted: ['text-foreground-muted'],
  });
});

test('unresolved object spreads fail extraction', (t) => {
  const {result} = extractFixture(t, `
    const sans = tv$1({ variants: { variant: { ...unknownColors } } });
  `);
  assert.equal(result.status, 1);
  assert.match(result.stderr, /Unsupported recipe expressions: sans:.*options\.variants\.variant.*unknownColors/);
});
