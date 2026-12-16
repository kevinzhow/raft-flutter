import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
import test from 'node:test';
import { raftSourceDir } from '../../raft_source.mjs';
import { extractWeb124Compositions } from '../lib/web124-compositions.mjs';

const web = process.env.RAFT_WEB_CSS
  ? dirname(dirname(process.env.RAFT_WEB_CSS))
  : join(raftSourceDir({needs: ['packages/web/package.json']}), 'packages/web');
const ts = createRequire(import.meta.url)('typescript');

test('the Help composition follows the pinned Web surface without losing recipe names', (t) => {
  const helpPath = join(web, 'src/components/layout/HelpMenu.tsx');
  if (!existsSync(helpPath) && readFileSync(join(web, 'src/components/layout/LeftRail.tsx'), 'utf8')
    .includes('export function HelpMenu(')) {
    return t.skip('This Web release uses the older LeftRail composition adapter.');
  }
  const recipes = extractWeb124Compositions(web, ts);
  assert.deepEqual(recipes.map(recipe => recipe.name), [
    'webSelectionPanel', 'webSelectionRow', 'webMenuAction', 'webHelpMenu',
    'webSidebarSortMenu', 'webDialogCard', 'webMemberPicker',
  ]);
  const help = recipes.find(recipe => recipe.name === 'webHelpMenu');
  const {root, header} = help.options.slots;
  const source = readFileSync(helpPath, 'utf8');
  if (source.includes('<DropdownMenuContent')) {
    assert.deepEqual(root[0], {$recipeSlot: 'dropdownMenu', slot: 'content', props: {}});
    assert.match(root[1], /\bmin-w-80\b/);
    assert.deepEqual(header[0], {$recipeSlot: 'dropdownMenu', slot: 'label', props: {}});
  } else {
    assert.match(root, /\bw-80 overflow-hidden p-0\b/);
    assert.match(header, /\bborder-b border-line-hairline\b/);
  }
});

test('selection title resolves the source label constant', () => {
  const source = readFileSync(join(web, 'src/components/ui/SelectionPopover.tsx'), 'utf8');
  const recipes = extractWeb124Compositions(web, ts);
  const title = recipes.find(r => r.name === 'webSelectionPanel').options.slots.title;
  const declared = /const LIST_LABEL_CLASS = "([^"]+)";/.exec(source);
  if (declared) assert.equal(title, declared[1]);
  else assert.match(title, /text-/);
});
