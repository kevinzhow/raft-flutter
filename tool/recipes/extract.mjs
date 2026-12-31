#!/usr/bin/env node
// Extract every tailwind-variants recipe (`tv$1({...})` call) from the compiled
// raft-ui bundle and statically evaluate its literal options object.
//
// Output: build/recipes/recipes.raw.json
//
// Usage: node tool/recipes/extract.mjs [--source /tmp/rui] [--out build/recipes]
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import * as acorn from 'acorn';
import { loadBundle } from './lib/bundle.mjs';
import { extractWeb124Compositions } from './lib/web124-compositions.mjs';
import ts from 'typescript';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '../..');

function arg(name, fallback) {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 ? process.argv[i + 1] : fallback;
}

export const sourceRoot = arg('source', process.env.RAFT_UI_SOURCE ?? '/tmp/rui');
const outDir = resolve(repo, arg('out', 'build/recipes'));
const TV_CALLEE = 'tv$1';

const bundle = loadBundle(sourceRoot);
const code = bundle.code;
// `import { S as tv }` from the shared chunk: `tv` is the chunk's `tv$1`.
const TV_CALLEES = new Set([TV_CALLEE, ...[...bundle.aliasToLocal].filter(([, l]) => l === TV_CALLEE).map(([a]) => a)]);
const pkg = JSON.parse(readFileSync(join(sourceRoot, 'package.json'), 'utf8'));

const comments = [];
const ast = acorn.parse(code, {
  ecmaVersion: 'latest',
  sourceType: 'module',
  locations: true,
  onComment: comments,
});

// `//#region src/components/button/button.tsx` markers emitted by the bundler.
const regions = [];
for (const c of comments) {
  const m = /^#region (.+)$/.exec(c.value.trim());
  if (m) regions.push({ start: c.start, path: m[1] });
}
function regionAt(pos) {
  let found = null;
  for (const r of regions) if (r.start <= pos) found = r.path;
  return found;
}

// Generic child iteration over ESTree nodes.
function* children(node) {
  for (const key of Object.keys(node)) {
    if (key === 'loc' || key === 'start' || key === 'end') continue;
    const v = node[key];
    if (Array.isArray(v)) {
      for (const c of v) if (c && typeof c.type === 'string') yield c;
    } else if (v && typeof v.type === 'string') {
      yield v;
    }
  }
}

function walk(node, visit, parents = []) {
  visit(node, parents);
  parents.push(node);
  for (const c of children(node)) walk(c, visit, parents);
  parents.pop();
}

// Top-level declarations: name -> node (for identifier resolution and usage).
const topLevel = new Map();
for (const stmt of ast.body) {
  if (stmt.type === 'VariableDeclaration') {
    for (const d of stmt.declarations) if (d.id.type === 'Identifier') topLevel.set(d.id.name, { kind: stmt.kind, node: d, stmt });
  } else if (stmt.type === 'FunctionDeclaration' && stmt.id) {
    topLevel.set(stmt.id.name, { kind: 'function', node: stmt, stmt });
  }
}

// Exports: local -> [exported names].
const exportsByLocal = new Map();
for (const stmt of ast.body) {
  if (stmt.type !== 'ExportNamedDeclaration') continue;
  for (const s of stmt.specifiers ?? []) {
    const local0 = s.local.name ?? s.local.value;
    const local = bundle.aliasToLocal.get(local0) ?? local0;
    const exported = s.exported.name ?? s.exported.value;
    if (!exportsByLocal.has(local)) exportsByLocal.set(local, []);
    exportsByLocal.get(local).push(exported);
  }
  if (stmt.declaration) {
    const d = stmt.declaration;
    const names = d.type === 'VariableDeclaration' ? d.declarations.map((x) => x.id.name) : [d.id.name];
    for (const n of names) exportsByLocal.set(n, [...(exportsByLocal.get(n) ?? []), n]);
  }
}

const src = (n) => code.slice(n.start, n.end);

// Static evaluation of literal option objects. Anything that is not a plain
// literal is recorded as {$nonLiteral: source} and reported.
function evaluate(node, ctx, path) {
  switch (node.type) {
    case 'Literal':
      return node.value;
    case 'TemplateLiteral': {
      if (node.expressions.length === 0) return node.quasis[0].value.cooked;
      // `border-sticker-ink ${fill} ...` inside a class helper: substitute
      // string-valued parameters, give up (non-literal) on anything else.
      const parts = node.expressions.map((e) => evaluate(e, ctx, path));
      if (parts.every((v) => typeof v === 'string')) {
        return node.quasis.map((q, i) => q.value.cooked + (i < parts.length ? parts[i] : '')).join('');
      }
      break;
    }
    case 'ArrayExpression': {
      const out = [];
      node.elements.forEach((e, i) => {
        if (!e) return out.push(null);
        if (e.type === 'SpreadElement') {
          const v = evaluate(e.argument, ctx, `${path}[${i}]`);
          if (Array.isArray(v)) return out.push(...v);
          ctx.nonLiteral.push({ path: `${path}[${i}]`, source: src(e) });
          return out.push({ $nonLiteral: src(e) });
        }
        out.push(evaluate(e, ctx, `${path}[${i}]`));
      });
      return out;
    }
    case 'ObjectExpression': {
      let out = {};
      for (const p of node.properties) {
        if (p.type === 'SpreadElement') {
          const unresolved = ctx.nonLiteral.length;
          const value = evaluate(p.argument, ctx, path);
          if (ctx.nonLiteral.length !== unresolved) continue;
          if (value && Object.getPrototypeOf(value) === Object.prototype &&
              !Object.hasOwn(value, '$recipe') && !Object.hasOwn(value, '$recipeSlot')) {
            out = {...out, ...value};
          } else {
            ctx.nonLiteral.push({ path, source: src(p) });
          }
          continue;
        }
        if (p.type !== 'Property' || p.computed) {
          ctx.nonLiteral.push({ path, source: src(p) });
          continue;
        }
        const key = p.key.type === 'Identifier' ? p.key.name : String(p.key.value);
        out[key] = evaluate(p.value, ctx, `${path}.${key}`);
      }
      return out;
    }
    case 'UnaryExpression':
      if (node.operator === '!' && node.argument.type === 'Literal') return !node.argument.value;
      if (node.operator === '-' && node.argument.type === 'Literal') return -node.argument.value;
      // `void 0` is the minifier's spelling of `undefined`.
      if (node.operator === 'void' && node.argument.type === 'Literal') return null;
      break;
    case 'Identifier': {
      if (node.name === 'undefined') return null;
      // Parameter of a class helper currently being inlined (see CallExpression).
      if (ctx.env?.has(node.name)) return ctx.env.get(node.name);
      const decl = topLevel.get(node.name);
      if (decl && ['const', 'var'].includes(decl.kind) && decl.node.init) {
        ctx.resolvedIdentifiers.push({ path, name: node.name });
        return evaluate(decl.node.init, ctx, path);
      }
      break;
    }
    case 'MemberExpression': {
      const object = evaluate(node.object, ctx, path);
      const key = node.computed ? evaluate(node.property, ctx, path) : node.property.name;
      if (object && typeof object === 'object' && key in object) return object[key];
      break;
    }
    case 'CallExpression':
      if (node.callee.type === 'Identifier' && TV_CALLEES.has(node.callee.name)) {
        const inner = callNames.get(node);
        return { $recipe: inner };
      }
      if (node.callee.type === 'MemberExpression' && node.callee.object.type === 'CallExpression') {
        const call = node.callee.object;
        if (call.callee.type === 'Identifier' && callNamesByBinding.has(call.callee.name) && node.arguments.length === 0) {
          return { $recipeSlot: callNamesByBinding.get(call.callee.name),
            props: call.arguments.length ? evaluate(call.arguments[0], ctx, path) : {},
            slot: node.callee.computed ? evaluate(node.callee.property, ctx, path) : node.callee.property.name };
        }
      }
      // raft-ui 0.7.0 factors repeated class lists into top-level helpers
      // (`const sticker = (fill) => [...]`, `outline`, `chip`, `linkChip`).
      // Inline a call to such an expression-bodied arrow function by binding
      // its identifier parameters to the evaluated literal arguments, so the
      // recipe sees exactly the class list the Web runtime builds.
      if (node.callee.type === 'Identifier') {
        const decl = topLevel.get(node.callee.name);
        const fn = ['const', 'var'].includes(decl?.kind) ? decl.node.init : null;
        if (
          fn?.type === 'ArrowFunctionExpression' &&
          fn.expression &&
          fn.params.every((p) => p.type === 'Identifier') &&
          node.arguments.length === fn.params.length &&
          node.arguments.every((a) => a.type !== 'SpreadElement')
        ) {
          const env = new Map(ctx.env ?? []);
          fn.params.forEach((p, i) => env.set(p.name, evaluate(node.arguments[i], ctx, path)));
          return evaluate(fn.body, { ...ctx, env }, path);
        }
      }
      break;
  }
  ctx.nonLiteral.push({ path, source: src(node) });
  return { $nonLiteral: src(node) };
}

// Pass 1: find tv$1 calls and name them.
const calls = [];
const callNames = new Map();
walk(ast, (node, parents) => {
  if (node.type !== 'CallExpression' || node.callee.type !== 'Identifier' || !TV_CALLEES.has(node.callee.name)) return;
  calls.push({ node, parents: [...parents] });
});
// Name outer calls first so nested `extend: tv$1(...)` can derive from them.
for (const { node, parents } of calls) {
  const parent = parents[parents.length - 1];
  if (parent?.type === 'VariableDeclarator' && parent.id.type === 'Identifier') callNames.set(node, parent.id.name);
}
for (const { node, parents } of calls) {
  if (callNames.has(node)) continue;
  // Find the nearest named outer tv$1 call and the property key chain.
  let name = null;
  const keys = [];
  for (let i = parents.length - 1; i >= 0; i--) {
    const p = parents[i];
    if (p.type === 'Property') keys.unshift(p.key.name ?? p.key.value);
    if (callNames.has(p)) {
      name = `${callNames.get(p)}$${keys.join('$')}`;
      break;
    }
    if (p.type === 'VariableDeclarator' && p.id.type === 'Identifier') {
      name = `${p.id.name}$${keys.join('$') || 'anonymous'}`;
      break;
    }
  }
  callNames.set(node, name ?? `anonymous$${node.start}`);
}

// Pass 2: usages of recipe bindings in top-level functions/consts.
const callNamesByBinding = new Map([...callNames.values()].map((name) => [name, name]));
function enclosingTopLevel(parents) {
  for (const p of parents) {
    if (p.type === 'FunctionDeclaration' && p.id && topLevel.get(p.id.name)?.node === p) return p.id.name;
    if (p.type === 'VariableDeclarator' && p.id.type === 'Identifier' && topLevel.get(p.id.name)?.node === p) return p.id.name;
  }
  return null;
}
const recipeNames = new Set([...callNames.values()]);
const usage = new Map(); // recipe -> Map(user -> Set(keys))
walk(ast, (node, parents) => {
  if (node.type !== 'Identifier' || !recipeNames.has(node.name)) return;
  const parent = parents[parents.length - 1];
  if (parent?.type === 'VariableDeclarator' && parent.id === node) return;
  if (parent?.type === 'Property' && parent.key === node && !parent.shorthand) return;
  if (parent?.type === 'MemberExpression' && parent.property === node && !parent.computed) return;
  const user = enclosingTopLevel(parents);
  if (!user || user === node.name) return;
  if (!usage.has(node.name)) usage.set(node.name, new Map());
  const m = usage.get(node.name);
  if (!m.has(user)) m.set(user, new Set());
  // Record which variant props a direct call passes: recipe({theme, size}).
  if (parent?.type === 'CallExpression' && parent.callee === node) {
    const a = parent.arguments[0];
    if (a?.type === 'ObjectExpression') {
      for (const p of a.properties) if (p.type === 'Property' && !p.computed) m.get(user).add(p.key.name ?? String(p.key.value));
    }
  }
});

// Transitive exported components that use each recipe (through local helpers).
const references = new Map(); // top-level name -> Set(top-level users)
walk(ast, (node, parents) => {
  if (node.type !== 'Identifier' || !topLevel.has(node.name)) return;
  const parent = parents[parents.length - 1];
  if (parent?.type === 'VariableDeclarator' && parent.id === node) return;
  if (parent?.type === 'FunctionDeclaration' && parent.id === node) return;
  if (parent?.type === 'Property' && parent.key === node && !parent.shorthand) return;
  if (parent?.type === 'MemberExpression' && parent.property === node && !parent.computed) return;
  const user = enclosingTopLevel(parents);
  if (!user || user === node.name) return;
  if (!references.has(node.name)) references.set(node.name, new Set());
  references.get(node.name).add(user);
});
function exportedUsers(name) {
  const seen = new Set([name]);
  const queue = [name];
  const out = new Set();
  while (queue.length) {
    const n = queue.shift();
    for (const e of exportsByLocal.get(n) ?? []) if (n !== name) out.add(e);
    for (const u of references.get(n) ?? []) {
      if (seen.has(u)) continue;
      seen.add(u);
      // Only follow through direct users of the recipe and helpers one level
      // removed; stop at exported components so Button users are not all
      // attributed to buttonVariants.
      if (exportsByLocal.has(u)) for (const e of exportsByLocal.get(u)) out.add(e);
      else queue.push(u);
    }
  }
  return [...out].sort();
}

const recipes = calls
  .map(({ node }) => {
    const name = callNames.get(node);
    const ctx = { nonLiteral: [], resolvedIdentifiers: [] };
    const options = node.arguments.length === 1 ? evaluate(node.arguments[0], ctx, 'options') : { $nonLiteral: src(node) };
    const direct = usage.get(name) ?? new Map();
    return {
      name,
      line: node.loc.start.line,
      region: regionAt(node.start),
      exported: exportsByLocal.get(name) ?? [],
      directUsers: [...direct.keys()].sort().map((u) => ({
        name: u,
        exportedAs: exportsByLocal.get(u) ?? [],
        variantProps: [...direct.get(u)].sort(),
      })),
      exportedComponents: exportedUsers(name),
      options,
      nonLiteral: ctx.nonLiteral,
      resolvedIdentifiers: ctx.resolvedIdentifiers,
    };
  })
  .sort((a, b) => a.line - b.line);

// Web-authored menu compositions still belong to the same generated family.
// Parse their actual TSX class expressions; never copy a list into Dart.
const webCss = process.env.RAFT_WEB_CSS;
let productRecipeCount = 0;
if (webCss) {
  const web = dirname(dirname(resolve(webCss)));
  const usesProductCompositions = ['0.95.3', '0.102.11', '0.107.0', '0.118.0', '0.119.1'].includes(pkg.version);
  if (usesProductCompositions) {
    const products = extractWeb124Compositions(web, ts);
    recipes.push(...products);
    productRecipeCount += products.length;
  }
  for (const family of usesProductCompositions ? ['choice'] : ['menu', 'dialog', 'member-picker', 'choice']) {
    const products = JSON.parse(execFileSync(process.execPath, [
      join(here, `${family}-compositions.mjs`), '--web', web, '--raw',
    ], { encoding: 'utf8' }));
    recipes.push(...products);
    productRecipeCount += products.length;
  }
}

// Sanity: count raw `tv$1(` occurrences so the test can assert full coverage.
const rawCallCount = [...TV_CALLEES].reduce((n, c) => n + (code.match(new RegExp(`\\b${c.replace(/\$/g, '\\$')}\\(`, 'g')) ?? []).length, 0);

// The bundle's own `tv$1` wrapper (tailwind-variants + raft-ui cn), kept as
// source so resolve.mjs evaluates recipes exactly like the Web runtime.
const wrapperDecl = topLevel.get(TV_CALLEE);
const tvWrapperSource = wrapperDecl ? src(wrapperDecl.node.init) : null;
const tvImport = ast.body
  .filter((s) => s.type === 'ImportDeclaration' && s.specifiers.some((x) => x.local.name === 'tv'))
  .map((s) => src(s))[0] ?? null;

if (!calls.length || !tvWrapperSource || !tvImport) {
  throw new Error(`Unsupported raft-ui bundle: ${calls.length} recipes, wrapper=${!!tvWrapperSource}, import=${!!tvImport}`);
}
if (recipes.some((r) => r.nonLiteral.length)) {
  throw new Error(`Unsupported recipe expressions: ${recipes.filter((r) => r.nonLiteral.length).map((r) => `${r.name}: ${JSON.stringify(r.nonLiteral)}`).join('\n')}`);
}

const out = {
  source: {
    package: pkg.name,
    version: pkg.version,
    file: 'dist/index.mjs',
    files: bundle.files,
    sha256: createHash('sha256').update(bundle.texts.join('\n')).digest('hex'),
  },
  tvImport,
  tvWrapperSource,
  rawCallCount,
  productRecipeCount,
  recipeCount: recipes.length,
  recipes,
};
mkdirSync(outDir, { recursive: true });
writeFileSync(join(outDir, 'recipes.raw.json'), JSON.stringify(out, null, 2) + '\n');
const nonLit = recipes.filter((r) => r.nonLiteral.length);
console.log(`extract: ${recipes.length} recipes (${rawCallCount} tv$1 calls), ${nonLit.length} with non-literal parts`);
for (const r of nonLit) for (const n of r.nonLiteral) console.log(`  non-literal ${r.name} ${n.path}: ${n.source.slice(0, 80)}`);
