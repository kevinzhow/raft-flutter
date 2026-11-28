// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Tailwind utility table.
// ignore_for_file: type=lint

import 'dart:ui' show Color;

import 'recipe_runtime.dart';

/// Every class used by a raft-ui recipe, compiled by Tailwind v4 into
/// cascade layers (index = class id used by the recipe tables).
const List<RaftUtility> raftRecipeUtilities = <RaftUtility>[
  RaftUtility(
    '**:data-[slot=\'button-content\']:font-field',
    1939,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot=\'button-content\']', [], 2000, [
        RaftDecl('--tw-font-weight', _v0),
        RaftDecl('font-weight', _v0),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=\'button-content\']:justify-between',
    1938,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot=\'button-content\']', [], 2000, [
        RaftDecl('justify-content', _v1),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=\'button-content\']:w-full',
    1937,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot=\'button-content\']', [], 2000, [
        RaftDecl('width', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=\'combobox-clear\']:shrink-0',
    1941,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot=\'combobox-clear\']', [], 2000, [
        RaftDecl('flex-shrink', CssNum(0)),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=\'combobox-clear\']:size-control-embedded',
    1940,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot=\'combobox-clear\']', [], 2000, [
        RaftDecl('width', _v2),
        RaftDecl('height', _v2),
      ]),
      RaftLayer(
        ':is(& *)[data-slot=\'combobox-clear\']',
        ['pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('width', CssNum(22, 'px')),
          RaftDecl('height', CssNum(22, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=\'select-item-text\']:font-field',
    1944,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot=\'select-item-text\']', [], 2000, [
        RaftDecl('--tw-font-weight', _v0),
        RaftDecl('font-weight', _v0),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=\'select-value\']:font-field',
    1946,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot=\'select-value\']', [], 2000, [
        RaftDecl('--tw-font-weight', _v0),
        RaftDecl('font-weight', _v0),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=button]:after:inset-x-[-1.5px]',
    1966,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="button"]::after', [], 2001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('left', CssNum(-1.5, 'px')),
        RaftDecl('right', CssNum(-1.5, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=button]:duration-150',
    1963,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="button"]', [], 2000, [
        RaftDecl('--tw-duration', CssNum(150, 'ms')),
        RaftDecl('transition-duration', CssNum(150, 'ms')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=button]:transition-[color,background-color,box-shadow]',
    1962,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="button"]', [], 2000, [
        RaftDecl('transition-property', _v5),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=button]:w-auto',
    1960,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="button"]', [], 2000, [
        RaftDecl('width', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=button]:w-full',
    1961,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="button"]', [], 2000, [
        RaftDecl('width', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=composer-attachment]:shrink-0',
    1975,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="composer-attachment"]', [], 2000, [
        RaftDecl('flex-shrink', CssNum(0)),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:col-start-1',
    1976,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('grid-column-start', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:duration-170',
    1982,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('--tw-duration', CssNum(170, 'ms')),
        RaftDecl('transition-duration', CssNum(170, 'ms')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:ease-[cubic-bezier(0.16,1,0.3,1)]',
    1983,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('--tw-ease', _v9),
        RaftDecl('transition-timing-function', _v9),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:origin-center',
    1979,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('transform-origin', CssKeyword('center')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:row-start-1',
    1977,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('grid-row-start', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:size-4',
    1978,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:stroke-2',
    1980,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('stroke-width', CssNum(2)),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:transition-[opacity,filter,scale]',
    1981,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('transition-property', _v10),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=copyable-code-icon]:will-change-[opacity,filter,scale]',
    1984,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="copyable-code-icon"]', [], 2000, [
        RaftDecl('will-change', _v10),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=file-preview-media]:bg-transparent',
    1995,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="file-preview-media"]', [], 2000, [
        RaftDecl('background-color', _v11),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=file-preview-media]:border-0',
    1994,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="file-preview-media"]', [], 2000, [
        RaftDecl('border-top-style', _v12),
        RaftDecl('border-right-style', _v12),
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-left-style', _v12),
        RaftDecl('border-top-width', CssNum(0, 'px')),
        RaftDecl('border-right-width', CssNum(0, 'px')),
        RaftDecl('border-bottom-width', CssNum(0, 'px')),
        RaftDecl('border-left-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=file-preview-media]:ring-0',
    1997,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="file-preview-media"]', [], 2000, [
        RaftDecl('--tw-ring-shadow', _v18),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=file-preview-media]:shadow-none',
    1996,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="file-preview-media"]', [], 2000, [
        RaftDecl('--tw-shadow', _v24),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=file-preview-media]:size-full',
    1993,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="file-preview-media"]', [], 2000, [
        RaftDecl('width', CssNum(100, '%')),
        RaftDecl('height', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=file-preview]:size-full',
    1992,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="file-preview"]', [], 2000, [
        RaftDecl('width', CssNum(100, '%')),
        RaftDecl('height', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=kbd-group]:ml-1.5',
    2014,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="kbd-group"]', [], 2000, [
        RaftDecl('margin-left', CssNum(6, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=kbd]:font-normal',
    2010,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
        RaftDecl('--tw-font-weight', CssNum(400)),
        RaftDecl('font-weight', CssNum(400)),
      ]),
    ],
  ),
  RaftUtility('**:data-[slot=kbd]:h-4', 2005, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
      RaftDecl('height', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility(
    '**:data-[slot=kbd]:min-w-4',
    2006,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
        RaftDecl('min-width', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility('**:data-[slot=kbd]:ml-1.5', 2004, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
      RaftDecl('margin-left', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('**:data-[slot=kbd]:px-1', 2007, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
      RaftDecl('padding-left', CssNum(4, 'px')),
      RaftDecl('padding-right', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('**:data-[slot=kbd]:py-0', 2008, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
      RaftDecl('padding-top', CssNum(0, 'px')),
      RaftDecl('padding-bottom', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility(
    '**:data-[slot=kbd]:relative',
    2002,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
        RaftDecl('position', CssKeyword('relative')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=kbd]:text-[12px]/4',
    2009,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
        RaftDecl('font-size', CssNum(12, 'px')),
        RaftDecl('line-height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=kbd]:z-raised',
    2003,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="kbd"]', [], 2000, [
        RaftDecl('z-index', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:active:bg-transparent',
    2037,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]:active',
        [],
        3000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:active:overlay-frame-medium',
    2038,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]:active',
        [],
        3000,
        [RaftDecl('background-image', _v26)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:data-checked:active:bg-layer-frame-active',
    2044,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"][data-checked]:active',
        [],
        4000,
        [RaftDecl('background-color', _v27)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:data-checked:bg-layer-frame-active',
    2040,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"][data-checked]',
        [],
        3000,
        [RaftDecl('background-color', _v27)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:data-checked:border-line-frame-active',
    2039,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"][data-checked]',
        [],
        3000,
        [
          RaftDecl('border-top-color', _v28),
          RaftDecl('border-right-color', _v28),
          RaftDecl('border-bottom-color', _v28),
          RaftDecl('border-left-color', _v28),
        ],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:data-checked:hover:bg-layer-frame-active',
    2042,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"][data-checked]:hover',
        [],
        4000,
        [RaftDecl('background-color', _v27)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:data-checked:hover:bg-none',
    2043,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"][data-checked]:hover',
        [],
        4000,
        [RaftDecl('background-image', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:data-checked:text-foreground-on-frame-active',
    2041,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"][data-checked]',
        [],
        3000,
        [RaftDecl('color', _v29)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:hover:bg-transparent',
    2034,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]:hover',
        [],
        3000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:hover:overlay-frame-medium',
    2035,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]:hover',
        [],
        3000,
        [RaftDecl('background-image', _v26)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:hover:text-foreground-on-frame',
    2036,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]:hover',
        [],
        3000,
        [RaftDecl('color', _v30)],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=segmented-control-item]:text-foreground-on-frame-muted',
    2033,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="segmented-control-item"]', [], 2000, [
        RaftDecl('color', _v31),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-group-label]:flex',
    2053,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-group-label"]', [], 2000, [
        RaftDecl('display', CssKeyword('flex')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-group-label]:font-sans',
    2055,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-group-label"]', [], 2000, [
        RaftDecl('font-family', _v34),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-group-label]:items-center',
    2054,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-group-label"]', [], 2000, [
        RaftDecl('align-items', CssKeyword('center')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-group-label]:normal-case',
    2058,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-group-label"]', [], 2000, [
        RaftDecl('text-transform', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-group-label]:text-footnote',
    2056,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-group-label"]', [], 2000, [
        RaftDecl('font-size', CssNum(13, 'px')),
        RaftDecl('line-height', _v35),
      ]),
      RaftLayer(
        ':is(& *)[data-slot="sidebar-group-label"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('font-size', CssNum(12, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-group-label]:text-foreground-hint',
    2057,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-group-label"]', [], 2000, [
        RaftDecl('color', _v36),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-item-channel-icon]:h-lh',
    2059,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-item-channel-icon"]', [], 2000, [
        RaftDecl('height', CssNum(1, 'lh')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-item-icon]:h-lh',
    2061,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-item-icon"]', [], 2000, [
        RaftDecl('height', CssNum(1, 'lh')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-item-meta-icon]:h-lh',
    2062,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-item-meta-icon"]', [], 2000, [
        RaftDecl('height', CssNum(1, 'lh')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-section-chevron]:size-3.5',
    2063,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-section-chevron"]', [], 2000, [
        RaftDecl('width', CssNum(14, 'px')),
        RaftDecl('height', CssNum(14, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-section-chevron]:stroke-2',
    2064,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-section-chevron"]', [], 2000, [
        RaftDecl('stroke-width', CssNum(2)),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=sidebar-section-chevron]:transition-transform',
    2065,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="sidebar-section-chevron"]', [], 2000, [
        RaftDecl('transition-property', _v37),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=task-card-status-label]:inline-flex',
    2083,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="task-card-status-label"]', [], 2000, [
        RaftDecl('display', _v38),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=task-card-status-label]:items-center',
    2084,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="task-card-status-label"]', [], 2000, [
        RaftDecl('align-items', CssKeyword('center')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-[slot=toast-content]:opacity-100',
    2086,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-slot="toast-content"]', [], 2000, [
        RaftDecl('opacity', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-activity-inbox-show-all:whitespace-nowrap',
    1638,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-activity-inbox-show-all]', [], 2000, [
        RaftDecl('white-space', CssKeyword('nowrap')),
      ]),
    ],
  ),
  RaftUtility('**:data-icon:size-[1em]', 1714, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& *)[data-icon]', [], 2000, [
      RaftDecl('width', CssNum(1, 'em')),
      RaftDecl('height', CssNum(1, 'em')),
    ]),
  ]),
  RaftUtility(
    '**:data-lightbox-close:inset-auto',
    1737,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-lightbox-close]', [], 2000, [
        RaftDecl('top', CssKeyword('auto')),
        RaftDecl('right', CssKeyword('auto')),
        RaftDecl('bottom', CssKeyword('auto')),
        RaftDecl('left', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-lightbox-close:right-auto',
    1739,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-lightbox-close]', [], 2000, [
        RaftDecl('right', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-lightbox-close:static',
    1736,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-lightbox-close]', [], 2000, [
        RaftDecl('position', CssKeyword('static')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-lightbox-close:top-auto',
    1738,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-lightbox-close]', [], 2000, [
        RaftDecl('top', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-message-item:bg-transparent',
    1741,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-message-item]', [], 2000, [
        RaftDecl('background-color', _v11),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-picker-trigger-indicator:opacity-100',
    1753,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-picker-trigger-indicator]', [], 2000, [
        RaftDecl('opacity', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '**:data-picker-trigger-indicator:text-foreground-hint',
    1752,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& *)[data-picker-trigger-indicator]', [], 2000, [
        RaftDecl('color', _v36),
      ]),
    ],
  ),
  RaftUtility('**:select-none!', 1107, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& *)', [], 1000, [
      RaftDecl('-webkit-user-select', CssKeyword('none'), true),
      RaftDecl('user-select', CssKeyword('none'), true),
    ]),
  ]),
  RaftUtility('**:select-text', 1108, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& *)', [], 1000, [
      RaftDecl('-webkit-user-select', CssKeyword('text')),
      RaftDecl('user-select', CssKeyword('text')),
    ]),
  ]),
  RaftUtility(
    '*:[[role=menuitem]]:justify-center',
    2536,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *):is([role=menuitem])', [], 2000, [
        RaftDecl('justify-content', CssKeyword('center')),
      ]),
    ],
  ),
  RaftUtility('*:col-start-1', 1103, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)', [], 1000, [
      RaftDecl('grid-column-start', CssNum(1)),
    ]),
  ]),
  RaftUtility(
    '*:data-[slot=avatar]:me-0.5',
    1947,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="avatar"]', [], 2000, [
        RaftDecl('margin-right', CssNum(2, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=avatar]:mt-[calc((1lh-19px)/2)]',
    1948,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="avatar"]', [], 2000, [
        RaftDecl('margin-top', CssCalc(_v40)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=avatar]:shrink-0',
    1951,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="avatar"]', [], 2000, [
        RaftDecl('flex-shrink', CssNum(0)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=avatar]:size-5',
    1949,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="avatar"]', [], 2000, [
        RaftDecl('width', CssNum(20, 'px')),
        RaftDecl('height', CssNum(20, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=avatar]:size-[22px]',
    1950,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="avatar"]', [], 2000, [
        RaftDecl('width', CssNum(22, 'px')),
        RaftDecl('height', CssNum(22, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:after:inset-x-[-3px]',
    1965,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]::after', [], 2001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('left', CssNum(-3, 'px')),
        RaftDecl('right', CssNum(-3, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:first:after:-left-[(var(--header-air)+1.5px)]',
    1967,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]:first-child::after', [], 3001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('left', CssCalc(_v43)),
      ]),
      RaftLayer(
        ':is(& > *)[data-slot="button"]:first-child::after',
        ['pointer-fine', 'width>=768'],
        3001,
        [RaftDecl('left', CssNum(-6.5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:first:after:left-[-9.5px]',
    1968,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]:first-child::after', [], 3001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('left', CssNum(-9.5, 'px')),
      ]),
    ],
  ),
  RaftUtility('*:data-[slot=button]:h-7', 1956, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)[data-slot="button"]', [], 2000, [
      RaftDecl('height', CssNum(28, 'px')),
    ]),
  ]),
  RaftUtility(
    '*:data-[slot=button]:last:after:-right-[(var(--header-air)+1.5px)]',
    1969,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]:last-child::after', [], 3001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('right', CssCalc(_v43)),
      ]),
      RaftLayer(
        ':is(& > *)[data-slot="button"]:last-child::after',
        ['pointer-fine', 'width>=768'],
        3001,
        [RaftDecl('right', CssNum(-6.5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:last:after:right-[-9.5px]',
    1970,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]:last-child::after', [], 3001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('right', CssNum(-9.5, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:min-w-7',
    1958,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]', [], 2000, [
        RaftDecl('min-width', CssNum(28, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:ml-[-5px]',
    1954,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]', [], 2000, [
        RaftDecl('margin-left', CssNum(-5, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:rounded-chip',
    1959,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]', [], 2000, [
        RaftDecl('border-top-left-radius', CssNum(6, 'px')),
        RaftDecl('border-top-right-radius', CssNum(6, 'px')),
        RaftDecl('border-bottom-right-radius', CssNum(6, 'px')),
        RaftDecl('border-bottom-left-radius', CssNum(6, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:size-control-embedded',
    1955,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]', [], 2000, [
        RaftDecl('width', _v2),
        RaftDecl('height', _v2),
      ]),
      RaftLayer(
        ':is(& > *)[data-slot="button"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('width', CssNum(22, 'px')),
          RaftDecl('height', CssNum(22, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[slot=button]:w-auto',
    1957,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="button"]', [], 2000, [
        RaftDecl('width', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=checkbox]:mt-[calc((1lh-1.25rem)/2)]',
    1972,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="checkbox"]', [], 2000, [
        RaftDecl('margin-top', CssCalc(_v45)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=combobox-input]:h-control-embedded',
    1974,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="combobox-input"]', [], 2000, [
        RaftDecl('height', _v2),
      ]),
      RaftLayer(
        ':is(& > *)[data-slot="combobox-input"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('height', CssNum(22, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[slot=description-item]:contents',
    1985,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="description-item"]', [], 2000, [
        RaftDecl('display', CssKeyword('contents')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=description-item]:flex',
    1986,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="description-item"]', [], 2000, [
        RaftDecl('display', CssKeyword('flex')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=description-item]:gap-3',
    1990,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="description-item"]', [], 2000, [
        RaftDecl('row-gap', CssNum(12, 'px')),
        RaftDecl('column-gap', CssNum(12, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=description-item]:items-baseline',
    1989,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="description-item"]', [], 2000, [
        RaftDecl('align-items', CssKeyword('baseline')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=description-item]:max-w-[min(100%,24rem)]',
    1987,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="description-item"]', [], 2000, [
        RaftDecl('max-width', _v46),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=description-item]:min-w-0',
    1988,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="description-item"]', [], 2000, [
        RaftDecl('min-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=dialog-close]:my-0',
    1991,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="dialog-close"]', [], 2000, [
        RaftDecl('margin-top', CssNum(0, 'px')),
        RaftDecl('margin-bottom', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=inbox-item-marks]:empty:hidden',
    1998,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="inbox-item-marks"]:empty', [], 3000, [
        RaftDecl('display', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=input-group-control]:-my-(--ig-hit)',
    2000,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="input-group-control"]', [], 2000, [
        RaftDecl('margin-top', CssCalc(_v47)),
        RaftDecl('margin-bottom', CssCalc(_v47)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=input-group-control]:h-[calc(100%+2*var(--ig-hit))]',
    2001,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="input-group-control"]', [], 2000, [
        RaftDecl('height', CssCalc(_v49)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=input-group]:flex-1',
    1999,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="input-group"]', [], 2000, [
        RaftDecl('flex', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=message-item-meta]:-ms-1.5',
    2019,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="message-item-meta"]', [], 2000, [
        RaftDecl('margin-left', CssNum(-6, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=message-item-meta]:basis-0',
    2021,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="message-item-meta"]', [], 2000, [
        RaftDecl('flex-basis', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=message-item-meta]:before:content-[\'\']',
    2024,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="message-item-meta"]::before', [], 2001, [
        RaftDecl('--tw-content', CssString('')),
        RaftDecl('content', CssVar('--tw-content')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=message-item-meta]:before:inline-block',
    2022,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="message-item-meta"]::before', [], 2001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('display', _v50),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=message-item-meta]:before:w-1.5',
    2023,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="message-item-meta"]::before', [], 2001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('width', CssNum(6, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=message-item-meta]:grow',
    2020,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="message-item-meta"]', [], 2000, [
        RaftDecl('flex-grow', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=message-list-jump-pill]:rounded-e-none',
    2025,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="message-list-jump-pill"]', [], 2000, [
        RaftDecl('border-top-right-radius', CssNum(0)),
        RaftDecl('border-bottom-right-radius', CssNum(0)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=panel-action]:h-8',
    2026,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="panel-action"]', [], 2000, [
        RaftDecl('height', CssNum(32, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=panel-action]:min-w-8',
    2027,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="panel-action"]', [], 2000, [
        RaftDecl('min-width', CssNum(32, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=panel-toggle-action]:h-8',
    2028,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="panel-toggle-action"]', [], 2000, [
        RaftDecl('height', CssNum(32, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=panel-toggle-action]:min-w-8',
    2029,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="panel-toggle-action"]', [], 2000, [
        RaftDecl('min-width', CssNum(32, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=radio-group-item]:mt-[calc((1lh-1.25rem)/2)]',
    2030,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="radio-group-item"]', [], 2000, [
        RaftDecl('margin-top', CssCalc(_v45)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:col-start-1',
    2066,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('grid-column-start', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:h-lh',
    2068,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('height', CssNum(1, 'lh')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:justify-self-center',
    2073,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('justify-self', CssKeyword('center')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:lead-icon',
    2070,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('flex-shrink', CssNum(0)),
        RaftDecl('align-self', CssKeyword('start')),
        RaftDecl('translate', _v52),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:leading-[inherit]',
    2074,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('--tw-leading', CssKeyword('inherit')),
        RaftDecl('line-height', CssKeyword('inherit')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:row-start-1',
    2067,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('grid-row-start', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:self-center',
    2071,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('align-self', CssKeyword('center')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=spinner]:self-start',
    2072,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
        RaftDecl('align-self', _v53),
      ]),
    ],
  ),
  RaftUtility('*:data-[slot=spinner]:w-4', 2069, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)[data-slot="spinner"]', [], 2000, [
      RaftDecl('width', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility(
    '*:data-[slot=status]:absolute',
    2075,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="status"]', [], 2000, [
        RaftDecl('position', CssKeyword('absolute')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=status]:lead-dot',
    2078,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="status"]', [], 2000, [
        RaftDecl('--lead-dot', CssNum(10, 'px')),
        RaftDecl('flex-shrink', CssNum(0)),
        RaftDecl('width', CssVar('--lead-dot')),
        RaftDecl('height', CssVar('--lead-dot')),
        RaftDecl('border-top-width', CssNum(1.5, 'px')),
        RaftDecl('border-right-width', CssNum(1.5, 'px')),
        RaftDecl('border-bottom-width', CssNum(1.5, 'px')),
        RaftDecl('border-left-width', CssNum(1.5, 'px')),
        RaftDecl('margin-top', CssCalc(_v55)),
        RaftDecl('margin-bottom', CssCalc(_v55)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=status]:left-[calc(50%+6px)]',
    2077,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="status"]', [], 2000, [
        RaftDecl('left', CssCalc(_v56)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=status]:size-full',
    2079,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="status"]', [], 2000, [
        RaftDecl('width', CssNum(100, '%')),
        RaftDecl('height', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=status]:top-1',
    2076,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="status"]', [], 2000, [
        RaftDecl('top', CssNum(4, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=switch]:mt-[calc((1lh-var(--switch-height))/2)]',
    2080,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="switch"]', [], 2000, [
        RaftDecl('margin-top', CssCalc(_v59)),
      ]),
      RaftLayer(
        ':is(& > *)[data-slot="switch"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('margin-top', CssCalc(_v61))],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[slot=tabs-list]:data-[variant=default]:py-2',
    2117,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="tabs-list"][data-variant="default"]',
        [],
        3000,
        [
          RaftDecl('padding-top', CssNum(8, 'px')),
          RaftDecl('padding-bottom', CssNum(8, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[slot=tabs-list]:px-5',
    2082,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="tabs-list"]', [], 2000, [
        RaftDecl('padding-left', CssNum(20, 'px')),
        RaftDecl('padding-right', CssNum(20, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=tabs-list]:w-full',
    2081,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="tabs-list"]', [], 2000, [
        RaftDecl('width', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-[slot=text-link]:text-footnote',
    2085,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-slot="text-link"]', [], 2000, [
        RaftDecl('font-size', CssNum(13, 'px')),
        RaftDecl('line-height', _v35),
      ]),
      RaftLayer(
        ':is(& > *)[data-slot="text-link"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('font-size', CssNum(12, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[variant=container]:data-[align=inline-end]:rounded-e-[calc(var(--radius-control)-1.5px)]',
    2115,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-variant="container"][data-align="inline-end"]',
        [],
        3000,
        [
          RaftDecl('border-top-right-radius', CssNum(6.5, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '*:data-[variant=container]:data-[align=inline-start]:rounded-s-[calc(var(--radius-control)-1.5px)]',
    2116,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-variant="container"][data-align="inline-start"]',
        [],
        3000,
        [
          RaftDecl('border-top-left-radius', CssNum(6.5, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '*:data-inbox-item-time:cursor-default',
    1716,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-inbox-item-time]', [], 2000, [
        RaftDecl('cursor', CssKeyword('default')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-inbox-item-time:pointer-events-auto',
    1715,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-inbox-item-time]', [], 2000, [
        RaftDecl('pointer-events', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-lightbox-close:absolute',
    1732,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-lightbox-close]', [], 2000, [
        RaftDecl('position', CssKeyword('absolute')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-lightbox-close:pointer-events-auto',
    1731,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-lightbox-close]', [], 2000, [
        RaftDecl('pointer-events', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-lightbox-close:right-[calc(16px+env(safe-area-inset-right,0px))]',
    1734,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-lightbox-close]', [], 2000, [
        RaftDecl('right', CssCalc(_v64)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-lightbox-close:top-[calc(16px+env(safe-area-inset-top,0px))]',
    1733,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-lightbox-close]', [], 2000, [
        RaftDecl('top', CssCalc(_v67)),
      ]),
    ],
  ),
  RaftUtility(
    '*:data-lightbox-close:z-raised',
    1735,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *)[data-lightbox-close]', [], 2000, [
        RaftDecl('z-index', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility('*:min-w-0', 1105, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)', [], 1000, [RaftDecl('min-width', CssNum(0, 'px'))]),
  ]),
  RaftUtility(
    '*:not-data-[reveal=hover]:mr-(--inbox-item-aside-room,0px)',
    1111,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *):not([data-reveal="hover"])', [], 2000, [
        RaftDecl('margin-right', _v68),
      ]),
    ],
  ),
  RaftUtility(
    '*:not-data-[reveal=hover]:opacity-[calc(1-var(--inbox-item-reveal-aside,0)*var(--inbox-item-revealed,0))]',
    1112,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *):not([data-reveal="hover"])', [], 2000, [
        RaftDecl('opacity', CssCalc(_v71)),
      ]),
    ],
  ),
  RaftUtility(
    '*:not-data-[reveal=hover]:transition-opacity',
    1113,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *):not([data-reveal="hover"])', [], 2000, [
        RaftDecl('transition-property', CssKeyword('opacity')),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    '*:not-data-[slot=inbox-item-marks]:flex-1',
    1115,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *):not([data-slot="inbox-item-marks"])', [], 2000, [
        RaftDecl('flex', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '*:not-data-[slot=inbox-item-marks]:min-w-0',
    1114,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(':is(& > *):not([data-slot="inbox-item-marks"])', [], 2000, [
        RaftDecl('min-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility('*:pointer-events-auto', 1100, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)', [], 1000, [
      RaftDecl('pointer-events', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('*:relative', 1101, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)', [], 1000, [
      RaftDecl('position', CssKeyword('relative')),
    ]),
  ]),
  RaftUtility('*:shrink-0', 1106, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)', [], 1000, [RaftDecl('flex-shrink', CssNum(0))]),
  ]),
  RaftUtility('*:size-full', 1104, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)', [], 1000, [
      RaftDecl('width', CssNum(100, '%')),
      RaftDecl('height', CssNum(100, '%')),
    ]),
  ]),
  RaftUtility('*:z-raised', 1102, RaftUtilityStatus.descendant, [
    RaftLayer(':is(& > *)', [], 1000, [RaftDecl('z-index', CssNum(1))]),
  ]),
  RaftUtility('-bottom-0.5', 49, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(-2, 'px'))]),
  ]),
  RaftUtility('-bottom-1', 50, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(-4, 'px'))]),
  ]),
  RaftUtility('-col-start-3', 89, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-column-start', CssNum(-3))]),
  ]),
  RaftUtility('-inset-px', 15, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('top', CssNum(-1, 'px')),
      RaftDecl('right', CssNum(-1, 'px')),
      RaftDecl('bottom', CssNum(-1, 'px')),
      RaftDecl('left', CssNum(-1, 'px')),
    ]),
  ]),
  RaftUtility('-m-1', 104, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(-4, 'px')),
      RaftDecl('margin-right', CssNum(-4, 'px')),
      RaftDecl('margin-bottom', CssNum(-4, 'px')),
      RaftDecl('margin-left', CssNum(-4, 'px')),
    ]),
  ]),
  RaftUtility('-me-icon-inset', 123, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-right', CssCalc(_v72))]),
  ]),
  RaftUtility('-ml-1', 155, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-left', CssNum(-4, 'px'))]),
  ]),
  RaftUtility('-mr-1', 142, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-right', CssNum(-4, 'px'))]),
  ]),
  RaftUtility('-mr-3', 143, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-right', CssNum(-12, 'px'))]),
  ]),
  RaftUtility('-mr-[calc((32px-18px)/2)]', 144, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-right', CssNum(-7, 'px'))]),
  ]),
  RaftUtility('-ms-(--title-trigger-inset)', 119, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-left', CssCalc(_v74))]),
  ]),
  RaftUtility('-mt-1', 130, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(-4, 'px'))]),
  ]),
  RaftUtility('-mx-1', 106, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-left', CssNum(-4, 'px')),
      RaftDecl('margin-right', CssNum(-4, 'px')),
    ]),
  ]),
  RaftUtility('-my-1', 110, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(-4, 'px')),
      RaftDecl('margin-bottom', CssNum(-4, 'px')),
    ]),
  ]),
  RaftUtility('-my-1.5', 111, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(-6, 'px')),
      RaftDecl('margin-bottom', CssNum(-6, 'px')),
    ]),
  ]),
  RaftUtility(
    '-my-[calc((--spacing(8)-1lh)/2)]',
    112,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('margin-top', CssCalc(_v77)),
        RaftDecl('margin-bottom', CssCalc(_v77)),
      ]),
    ],
  ),
  RaftUtility('-order-1', 81, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('order', CssNum(-1))]),
  ]),
  RaftUtility('-right-0.5', 37, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(-2, 'px'))]),
  ]),
  RaftUtility('-right-1', 38, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(-4, 'px'))]),
  ]),
  RaftUtility('-right-1.5', 39, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(-6, 'px'))]),
  ]),
  RaftUtility('-right-2.5', 40, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(-10, 'px'))]),
  ]),
  RaftUtility('-right-3', 41, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(-12, 'px'))]),
  ]),
  RaftUtility('-rotate-90', 419, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('rotate', CssNum(-90, 'deg'))]),
  ]),
  RaftUtility('-top-1', 24, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(-4, 'px'))]),
  ]),
  RaftUtility('-top-1.5', 25, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(-6, 'px'))]),
  ]),
  RaftUtility('-translate-1/2', 413, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-translate-x', CssNum(-50, '%')),
      RaftDecl('--tw-translate-y', CssNum(-50, '%')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility('-translate-x-1/2', 414, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-translate-x', CssNum(-50, '%')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility('-translate-y-0.5', 415, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-translate-y', CssNum(-2, 'px')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility('-translate-y-1/2', 416, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-translate-y', CssNum(-50, '%')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility('@3xl/message:pe-[20%]', 2246, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['container:message (width >= 48rem)'],
      1000,
      [RaftDecl('padding-right', CssNum(20, '%'))],
    ),
  ]),
  RaftUtility('@container', 5, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('container-type', _v80)]),
  ]),
  RaftUtility('@container/announcement', 0, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('container-type', _v80),
      RaftDecl('container-name', _v81),
    ]),
  ]),
  RaftUtility('@container/bundle', 1, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('container-type', _v80),
      RaftDecl('container-name', CssKeyword('bundle')),
    ]),
  ]),
  RaftUtility('@container/gallery', 2, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('container-type', _v80),
      RaftDecl('container-name', CssKeyword('gallery')),
    ]),
  ]),
  RaftUtility('@container/message', 3, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('container-type', _v80),
      RaftDecl('container-name', CssKeyword('message')),
    ]),
  ]),
  RaftUtility('@container/tasks', 4, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('container-type', _v80),
      RaftDecl('container-name', CssKeyword('tasks')),
    ]),
  ]),
  RaftUtility(
    '@max-2xl:**:data-[slot=segmented-control-count]:sr-only',
    2195,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['container-width<672'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-2xl:**:data-[slot=segmented-control-item]:px-0',
    2198,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<672'],
        2000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-2xl:**:data-[slot=segmented-control-item]:relative',
    2196,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<672'],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-2xl:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2197,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<672'],
        2000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    '@max-2xl:**:data-[slot=segmented-control-label]:sr-only',
    2199,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['container-width<672'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-[28rem]/announcement:flex-col',
    2212,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:announcement (width < 28rem)'],
        1000,
        [RaftDecl('flex-direction', CssKeyword('column'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-[28rem]/announcement:ml-0',
    2210,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:announcement (width < 28rem)'],
        1000,
        [RaftDecl('margin-left', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-[28rem]/announcement:w-full',
    2211,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:announcement (width < 28rem)'],
        1000,
        [RaftDecl('width', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-[320px]/inbox-item-row:hidden',
    2193,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:inbox-item-row (width < 320px)'],
        1000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-[320px]/inbox-item-row:inline-flex',
    2194,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:inbox-item-row (width < 320px)'],
        1000,
        [RaftDecl('display', _v38)],
      ),
    ],
  ),
  RaftUtility(
    '@max-lg:**:data-[slot=segmented-control-count]:sr-only',
    2205,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['container-width<512'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-lg:**:data-[slot=segmented-control-item]:px-0',
    2208,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<512'],
        2000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-lg:**:data-[slot=segmented-control-item]:relative',
    2206,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<512'],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-lg:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2207,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<512'],
        2000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    '@max-lg:**:data-[slot=segmented-control-label]:sr-only',
    2209,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['container-width<512'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility('@max-md/tasks:px-4', 2213, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['container:tasks (width < 28rem)'],
      1000,
      [
        RaftDecl('padding-left', CssNum(16, 'px')),
        RaftDecl('padding-right', CssNum(16, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    '@max-md:**:data-[slot=segmented-control-count]:sr-only',
    2214,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['container-width<448'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-md:**:data-[slot=segmented-control-item]:px-0',
    2217,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<448'],
        2000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-md:**:data-[slot=segmented-control-item]:relative',
    2215,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<448'],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-md:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2216,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<448'],
        2000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    '@max-md:**:data-[slot=segmented-control-label]:sr-only',
    2218,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['container-width<448'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-sm:**:data-[slot=segmented-control-count]:sr-only',
    2219,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['container-width<384'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-sm:**:data-[slot=segmented-control-item]:px-0',
    2222,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<384'],
        2000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-sm:**:data-[slot=segmented-control-item]:relative',
    2220,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<384'],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-sm:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2221,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<384'],
        2000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    '@max-sm:**:data-[slot=segmented-control-label]:sr-only',
    2223,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['container-width<384'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-xl:**:data-[slot=segmented-control-count]:sr-only',
    2200,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['container-width<576'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-xl:**:data-[slot=segmented-control-item]:px-0',
    2203,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<576'],
        2000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-xl:**:data-[slot=segmented-control-item]:relative',
    2201,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<576'],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-xl:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2202,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<576'],
        2000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    '@max-xl:**:data-[slot=segmented-control-label]:sr-only',
    2204,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['container-width<576'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-xs:**:data-[slot=segmented-control-count]:sr-only',
    2224,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['container-width<320'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-xs:**:data-[slot=segmented-control-item]:px-0',
    2227,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<320'],
        2000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@max-xs:**:data-[slot=segmented-control-item]:relative',
    2225,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<320'],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    '@max-xs:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2226,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['container-width<320'],
        2000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    '@max-xs:**:data-[slot=segmented-control-label]:sr-only',
    2228,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['container-width<320'],
        2000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '@min-[360px]/bundle:auto-rows-32',
    2229,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:bundle (width >= 360px)'],
        1000,
        [RaftDecl('grid-auto-rows', CssNum(128, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[360px]/bundle:auto-rows-36',
    2230,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:bundle (width >= 360px)'],
        1000,
        [RaftDecl('grid-auto-rows', CssNum(144, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[360px]/gallery:auto-rows-[8rem]',
    2231,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:gallery (width >= 360px)'],
        1000,
        [RaftDecl('grid-auto-rows', CssNum(128, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[360px]/gallery:auto-rows-[9rem]',
    2232,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:gallery (width >= 360px)'],
        1000,
        [RaftDecl('grid-auto-rows', CssNum(144, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:has-[~[data-slot=banner-description]~[data-slot=banner-action]:not([data-wrap])]:col-end-[span_2]',
    2240,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'container-width>=452',
          'has:~data-slot=banner-description~data-slot=banner-action+not:data-wrap',
        ],
        4000,
        [RaftDecl('grid-column-end', _v84)],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:not-data-wrap:col-end-auto',
    2234,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container-width>=452', 'not:data-wrap'],
        2000,
        [RaftDecl('grid-column-end', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:not-data-wrap:col-start-[calc(var(--banner-text-col,1)+1)]',
    2233,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container-width>=452', 'not:data-wrap'],
        2000,
        [RaftDecl('grid-column-start', CssCalc(_v86))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:not-data-wrap:flex-nowrap',
    2238,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container-width>=452', 'not:data-wrap'],
        2000,
        [RaftDecl('flex-wrap', CssKeyword('nowrap'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:not-data-wrap:h-lh',
    2237,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container-width>=452', 'not:data-wrap'],
        2000,
        [RaftDecl('height', CssNum(1, 'lh'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:not-data-wrap:mt-0',
    2236,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container-width>=452', 'not:data-wrap'],
        2000,
        [RaftDecl('margin-top', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:not-data-wrap:row-start-(--banner-last-row,1)',
    2235,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container-width>=452', 'not:data-wrap'],
        2000,
        [RaftDecl('grid-row-start', _v87)],
      ),
    ],
  ),
  RaftUtility(
    '@min-[452px]:not-data-wrap:self-end',
    2239,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container-width>=452', 'not:data-wrap'],
        2000,
        [RaftDecl('align-self', CssKeyword('flex-end'))],
      ),
    ],
  ),
  RaftUtility('@min-md/tasks:flex', 2242, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['container:tasks (width >= 28rem)'],
      1000,
      [RaftDecl('display', CssKeyword('flex'))],
    ),
  ]),
  RaftUtility('@min-md/tasks:flex-wrap', 2243, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['container:tasks (width >= 28rem)'],
      1000,
      [RaftDecl('flex-wrap', CssKeyword('wrap'))],
    ),
  ]),
  RaftUtility('@min-md/tasks:items-center', 2244, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['container:tasks (width >= 28rem)'],
      1000,
      [RaftDecl('align-items', CssKeyword('center'))],
    ),
  ]),
  RaftUtility(
    '@min-md/tasks:justify-between',
    2245,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:tasks (width >= 28rem)'],
        1000,
        [RaftDecl('justify-content', _v1)],
      ),
    ],
  ),
  RaftUtility('@min-md/tasks:mr-auto', 2241, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['container:tasks (width >= 28rem)'],
      1000,
      [RaftDecl('margin-right', CssKeyword('auto'))],
    ),
  ]),
  RaftUtility('[&+&]:pt-2', 2532, RaftUtilityStatus.descendant, [
    RaftLayer('& + .\\[\\&\\+\\&\\]\\:pt-2', [], 2000, [
      RaftDecl('padding-top', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility(
    '[&::-webkit-scrollbar]:hidden',
    2533,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::-webkit-scrollbar', [], 1001, [
        RaftDecl('display', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility(
    '[&::-webkit-search-cancel-button]:appearance-none',
    2534,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::-webkit-search-cancel-button', [], 1001, [
        RaftDecl('appearance', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility(
    '[&:not(:has([data-slot=task-card-status-label]))]:hidden',
    2540,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['not:has:data-slot=task-card-status-label'],
        2000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    '[&:not([data-has-description])>[data-slot=toast-body]:only-child]:justify-self-center',
    2541,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=toast-body]:only-child',
        ['not:data-has-description'],
        4000,
        [RaftDecl('justify-self', CssKeyword('center'))],
      ),
    ],
  ),
  RaftUtility(
    '[&:not([data-has-description])>[data-slot=toast-body]:only-child]:text-center',
    2542,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=toast-body]:only-child',
        ['not:data-has-description'],
        4000,
        [RaftDecl('text-align', CssKeyword('center'))],
      ),
    ],
  ),
  RaftUtility(
    '[&:not([data-has-icon]):not([data-has-actions]):not([data-has-description])]:min-h-(--toast-title-only-min-h,2.25rem)',
    2543,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'not:data-has-actions',
          'not:data-has-description',
          'not:data-has-icon',
        ],
        4000,
        [RaftDecl('min-height', _v88)],
      ),
    ],
  ),
  RaftUtility(
    '[&:not([data-has-icon]):not([data-has-actions]):not([data-has-description])]:min-w-(--toast-title-only-min-w,7rem)',
    2544,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'not:data-has-actions',
          'not:data-has-description',
          'not:data-has-icon',
        ],
        4000,
        [RaftDecl('min-width', _v89)],
      ),
    ],
  ),
  RaftUtility(
    '[&:not([data-has-icon]):not([data-has-actions]):not([data-has-description])]:px-(--toast-title-only-px,0.75rem)',
    2545,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'not:data-has-actions',
          'not:data-has-description',
          'not:data-has-icon',
        ],
        4000,
        [RaftDecl('padding-left', _v90), RaftDecl('padding-right', _v90)],
      ),
    ],
  ),
  RaftUtility(
    '[&:not([data-has-icon]):not([data-has-actions]):not([data-has-description])]:py-(--toast-title-only-py,0.5rem)',
    2546,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'not:data-has-actions',
          'not:data-has-description',
          'not:data-has-icon',
        ],
        4000,
        [RaftDecl('padding-top', _v91), RaftDecl('padding-bottom', _v91)],
      ),
    ],
  ),
  RaftUtility(
    '[&>:not([data-slot=combobox-chip-remove])]:min-w-0',
    2548,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > :not([data-slot=combobox-chip-remove])', [], 2000, [
        RaftDecl('min-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>:not([data-slot=combobox-chip-remove])]:truncate',
    2549,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > :not([data-slot=combobox-chip-remove])', [], 2000, [
        RaftDecl('overflow-x', CssKeyword('hidden')),
        RaftDecl('overflow-y', CssKeyword('hidden')),
        RaftDecl('text-overflow', CssKeyword('ellipsis')),
        RaftDecl('white-space', CssKeyword('nowrap')),
      ]),
    ],
  ),
  RaftUtility('[&>:not(svg)]:min-w-0', 2550, RaftUtilityStatus.descendant, [
    RaftLayer('& > :not(svg)', [], 1001, [
      RaftDecl('min-width', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility(
    '[&>[data-icon-inset]:nth-child(1_of_:not([data-base-ui-focus-guard],[aria-owns]))]:-ml-icon-inset',
    2551,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-icon-inset]:nth-child(1 of :not([data-base-ui-focus-guard], [aria-owns]))',
        [],
        4000,
        [RaftDecl('margin-left', CssCalc(_v72))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-icon-inset]:nth-last-child(1_of_:not([data-base-ui-focus-guard],[aria-owns]))]:-me-icon-inset',
    2552,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-icon-inset]:nth-last-child(1 of :not([data-base-ui-focus-guard], [aria-owns]))',
        [],
        4000,
        [RaftDecl('margin-right', CssCalc(_v72))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-icon-inset]:nth-last-child(1_of_:not([data-base-ui-focus-guard],[aria-owns]))]:-mr-icon-inset',
    2553,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-icon-inset]:nth-last-child(1 of :not([data-base-ui-focus-guard], [aria-owns]))',
        [],
        4000,
        [RaftDecl('margin-right', CssCalc(_v72))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=button]:first-child]:ms-[calc(var(--control-embedded-inset)-0.75rem-1px)]',
    2555,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=button]:first-child', [], 3000, [
        RaftDecl('margin-left', CssCalc(_v94)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=button]:last-child]:me-[calc(var(--control-embedded-inset)-0.75rem-1px)]',
    2556,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=button]:last-child', [], 3000, [
        RaftDecl('margin-right', CssCalc(_v94)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=button]_svg:not([class*=\'size-\'])]:size-4',
    2554,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=button] svg:not([class*=\'size-\'])',
        [],
        3001,
        [
          RaftDecl('width', CssNum(16, 'px')),
          RaftDecl('height', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=combobox-clear]:last-child]:me-[calc(var(--control-embedded-inset)-0.75rem-1px)]',
    2557,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=combobox-clear]:last-child', [], 3000, [
        RaftDecl('margin-right', CssCalc(_v94)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]+[data-slot=description-item]]:pt-0',
    2558,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] + [data-slot=description-item]',
        [],
        3000,
        [RaftDecl('padding-top', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]>:is([data-slot=task-chip],[data-slot=task-status-badge]):first-child]:max-w-[calc(100%+7px)]',
    2563,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details] > :is([data-slot=task-chip], [data-slot=task-status-badge]):first-child',
        [],
        5000,
        [RaftDecl('max-width', CssCalc(_v95))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]>:is([data-slot=task-chip],[data-slot=task-status-badge]):first-child]:ml-[-7px]',
    2562,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details] > :is([data-slot=task-chip], [data-slot=task-status-badge]):first-child',
        [],
        5000,
        [RaftDecl('margin-left', CssNum(-7, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]>[data-slot=badge]:first-child]:-ml-1.5',
    2564,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details] > [data-slot=badge]:first-child',
        [],
        5000,
        [RaftDecl('margin-left', CssNum(-6, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]>[data-slot=badge]:first-child]:max-w-[calc(100%+6px)]',
    2565,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details] > [data-slot=badge]:first-child',
        [],
        5000,
        [RaftDecl('max-width', CssCalc(_v96))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]>[data-slot=button]:first-child]:ml-[-7.5px]',
    2566,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details] > [data-slot=button]:first-child',
        [],
        5000,
        [RaftDecl('margin-left', CssNum(-7.5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]>[data-slot=button]:first-child]:px-1.5',
    2567,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details] > [data-slot=button]:first-child',
        [],
        5000,
        [
          RaftDecl('padding-left', CssNum(6, 'px')),
          RaftDecl('padding-right', CssNum(6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]]:min-h-8',
    2559,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details]',
        [],
        3000,
        [RaftDecl('min-height', CssNum(32, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]]:min-w-0',
    2560,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details]',
        [],
        3000,
        [RaftDecl('min-width', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-details]]:wrap-break-word',
    2561,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details]',
        [],
        3000,
        [RaftDecl('overflow-wrap', _v97)],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-term]]:max-w-40',
    2569,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-term]',
        [],
        3000,
        [RaftDecl('max-width', CssNum(160, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-term]]:mb-0',
    2568,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-term]',
        [],
        3000,
        [RaftDecl('margin-bottom', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-term]]:min-w-0',
    2570,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-term]',
        [],
        3000,
        [RaftDecl('min-width', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-term]]:shrink-0',
    2571,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-term]',
        [],
        3000,
        [RaftDecl('flex-shrink', CssNum(0))],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=description-item]>[data-slot=description-term]]:wrap-break-word',
    2572,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-term]',
        [],
        3000,
        [RaftDecl('overflow-wrap', _v97)],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:flex-1',
    2577,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('flex', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:max-h-none',
    2573,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('max-height', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:max-w-none',
    2576,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('max-width', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:min-h-0',
    2574,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('min-height', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:ring-0',
    2580,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('--tw-ring-shadow', _v18),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:rounded-none',
    2578,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('border-top-left-radius', CssNum(0)),
        RaftDecl('border-top-right-radius', CssNum(0)),
        RaftDecl('border-bottom-right-radius', CssNum(0)),
        RaftDecl('border-bottom-left-radius', CssNum(0)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:shadow-none',
    2579,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('--tw-shadow', _v24),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=dialog-surface]]:w-full',
    2575,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=dialog-surface]', [], 2000, [
        RaftDecl('width', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=empty-state-icon]]:mb-0',
    2581,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=empty-state-icon]', [], 2000, [
        RaftDecl('margin-bottom', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=empty-state-title]]:mb-0',
    2582,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=empty-state-title]', [], 2000, [
        RaftDecl('margin-bottom', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=input-group]]:min-w-0',
    2583,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=input-group]', [], 2000, [
        RaftDecl('min-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=panel-action]>svg]:size-[18px]',
    2584,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=panel-action] > svg', [], 2001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=panel-toggle-action]>svg]:size-[18px]',
    2585,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=panel-toggle-action] > svg', [], 2001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=panel-toggle-action][data-pressed]]:active:bg-fill-medium',
    2590,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=panel-toggle-action][data-pressed]:active',
        [],
        4000,
        [RaftDecl('background-color', _v98)],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=panel-toggle-action][data-pressed]]:bg-transparent',
    2587,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=panel-toggle-action][data-pressed]', [], 3000, [
        RaftDecl('background-color', _v11),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=panel-toggle-action][data-pressed]]:border-transparent',
    2586,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=panel-toggle-action][data-pressed]', [], 3000, [
        RaftDecl('border-top-color', _v11),
        RaftDecl('border-right-color', _v11),
        RaftDecl('border-bottom-color', _v11),
        RaftDecl('border-left-color', _v11),
      ]),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=panel-toggle-action][data-pressed]]:hover:bg-fill-medium',
    2589,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=panel-toggle-action][data-pressed]:hover',
        [],
        4000,
        [RaftDecl('background-color', _v98)],
      ),
    ],
  ),
  RaftUtility(
    '[&>[data-slot=panel-toggle-action][data-pressed]]:text-foreground',
    2588,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [data-slot=panel-toggle-action][data-pressed]', [], 3000, [
        RaftDecl('color', _v99),
      ]),
    ],
  ),
  RaftUtility('[&>[role=menuitem]]:p-0', 2592, RaftUtilityStatus.descendant, [
    RaftLayer('& > [role=menuitem]', [], 2000, [
      RaftDecl('padding-top', CssNum(0, 'px')),
      RaftDecl('padding-right', CssNum(0, 'px')),
      RaftDecl('padding-bottom', CssNum(0, 'px')),
      RaftDecl('padding-left', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility(
    '[&>[role=menuitem]]:size-9',
    2591,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > [role=menuitem]', [], 2000, [
        RaftDecl('width', CssNum(36, 'px')),
        RaftDecl('height', CssNum(36, 'px')),
      ]),
    ],
  ),
  RaftUtility('[&>a]:decoration-[1.5px]', 2595, RaftUtilityStatus.descendant, [
    RaftLayer('& > a', [], 1001, [
      RaftDecl('text-decoration-thickness', CssNum(1.5, 'px')),
    ]),
  ]),
  RaftUtility('[&>a]:font-semibold', 2594, RaftUtilityStatus.descendant, [
    RaftLayer('& > a', [], 1001, [
      RaftDecl('--tw-font-weight', CssNum(600)),
      RaftDecl('font-weight', CssNum(600)),
    ]),
  ]),
  RaftUtility(
    '[&>a]:hover:text-foreground',
    2597,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > a:hover', [], 2001, [RaftDecl('color', _v99)]),
    ],
  ),
  RaftUtility('[&>a]:hover:underline', 2598, RaftUtilityStatus.descendant, [
    RaftLayer('& > a:hover', [], 2001, [
      RaftDecl('text-decoration-line', CssKeyword('underline')),
    ]),
  ]),
  RaftUtility(
    '[&>a]:underline-offset-[3px]',
    2596,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > a', [], 1001, [
        RaftDecl('text-underline-offset', CssNum(3, 'px')),
      ]),
    ],
  ),
  RaftUtility('[&>img]:object-cover', 2600, RaftUtilityStatus.descendant, [
    RaftLayer('& > img', [], 1001, [
      RaftDecl('object-fit', CssKeyword('cover')),
    ]),
  ]),
  RaftUtility('[&>img]:rounded-[2px]', 2599, RaftUtilityStatus.descendant, [
    RaftLayer('& > img', [], 1001, [
      RaftDecl('border-top-left-radius', CssNum(2, 'px')),
      RaftDecl('border-top-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('[&>label]:font-semibold', 2601, RaftUtilityStatus.descendant, [
    RaftLayer('& > label', [], 1001, [
      RaftDecl('--tw-font-weight', CssNum(600)),
      RaftDecl('font-weight', CssNum(600)),
    ]),
  ]),
  RaftUtility(
    '[&>span[data-slot=\'combobox-trigger-content\']>svg:not([class*=\'size-\'])]:size-3.5',
    2610,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > span[data-slot=\'combobox-trigger-content\'] > svg:not([class*=\'size-\'])',
        [],
        3002,
        [
          RaftDecl('width', CssNum(14, 'px')),
          RaftDecl('height', CssNum(14, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&>span[data-slot=\'combobox-trigger-content\']>svg:not([class*=\'stroke-\'])]:stroke-2',
    2611,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > span[data-slot=\'combobox-trigger-content\'] > svg:not([class*=\'stroke-\'])',
        [],
        3002,
        [RaftDecl('stroke-width', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    '[&>span[data-slot=\'combobox-trigger-content\']>svg]:shrink-0',
    2609,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > span[data-slot=\'combobox-trigger-content\'] > svg',
        [],
        2002,
        [RaftDecl('flex-shrink', CssNum(0))],
      ),
    ],
  ),
  RaftUtility(
    '[&>span[data-slot=\'combobox-trigger-content\']]:flex-1',
    2608,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > span[data-slot=\'combobox-trigger-content\']', [], 2001, [
        RaftDecl('flex', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>span[data-slot=\'combobox-trigger-content\']]:min-w-0',
    2607,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > span[data-slot=\'combobox-trigger-content\']', [], 2001, [
        RaftDecl('min-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>span[data-slot=\'select-trigger-content\']]:flex-1',
    2613,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > span[data-slot=\'select-trigger-content\']', [], 2001, [
        RaftDecl('flex', CssNum(1)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>span[data-slot=\'select-trigger-content\']]:min-w-0',
    2612,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > span[data-slot=\'select-trigger-content\']', [], 2001, [
        RaftDecl('min-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility('[&>span]:max-w-full', 2605, RaftUtilityStatus.descendant, [
    RaftLayer('& > span', [], 1001, [RaftDecl('max-width', CssNum(100, '%'))]),
  ]),
  RaftUtility('[&>span]:truncate', 2606, RaftUtilityStatus.descendant, [
    RaftLayer('& > span', [], 1001, [
      RaftDecl('overflow-x', CssKeyword('hidden')),
      RaftDecl('overflow-y', CssKeyword('hidden')),
      RaftDecl('text-overflow', CssKeyword('ellipsis')),
      RaftDecl('white-space', CssKeyword('nowrap')),
    ]),
  ]),
  RaftUtility(
    '[&>svg:first-child]:size-4',
    2659,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:first-child', [], 2001, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg:first-child]:text-foreground-muted',
    2660,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:first-child', [], 2001, [RaftDecl('color', _v100)]),
    ],
  ),
  RaftUtility('[&>svg:last-child]:size-3', 2662, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg:last-child', [], 2001, [
      RaftDecl('width', CssNum(12, 'px')),
      RaftDecl('height', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility(
    '[&>svg:not([class*=\'size-\'])]:size-3.5',
    2663,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(14, 'px')),
        RaftDecl('height', CssNum(14, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg:not([class*=\'size-\'])]:size-4',
    2664,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg:not([class*=\'size-\'])]:size-4.5',
    2665,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg:not([class*=\'size-\'])]:size-[18px]',
    2666,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg:not([class*=\'stroke-\'])]:stroke-2',
    2667,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:not([class*=\'stroke-\'])', [], 2001, [
        RaftDecl('stroke-width', CssNum(2)),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg:not([data-slot=task-status-icon])]:-mx-0.5',
    2668,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:not([data-slot=task-status-icon])', [], 2001, [
        RaftDecl('margin-left', CssNum(-2, 'px')),
        RaftDecl('margin-right', CssNum(-2, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg:not([data-slot=task-status-icon])]:mx-0',
    2669,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg:not([data-slot=task-status-icon])', [], 2001, [
        RaftDecl('margin-left', CssNum(0, 'px')),
        RaftDecl('margin-right', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>svg[data-slot=task-status-icon]]:size-2.5',
    2670,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg[data-slot=task-status-icon]', [], 2001, [
        RaftDecl('width', CssNum(10, 'px')),
        RaftDecl('height', CssNum(10, 'px')),
      ]),
    ],
  ),
  RaftUtility('[&>svg]:absolute', 2615, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('position', CssKeyword('absolute')),
    ]),
  ]),
  RaftUtility('[&>svg]:block', 2625, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('display', CssKeyword('block'))]),
  ]),
  RaftUtility('[&>svg]:col-start-1', 2620, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('grid-column-start', CssNum(1))]),
  ]),
  RaftUtility('[&>svg]:duration-200', 2645, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('--tw-duration', CssNum(200, 'ms')),
      RaftDecl('transition-duration', CssNum(200, 'ms')),
    ]),
  ]),
  RaftUtility('[&>svg]:hidden', 2626, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('display', CssKeyword('none'))]),
  ]),
  RaftUtility('[&>svg]:lead-icon', 2635, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('flex-shrink', CssNum(0)),
      RaftDecl('align-self', CssKeyword('start')),
      RaftDecl('translate', _v52),
    ]),
  ]),
  RaftUtility('[&>svg]:left-0', 2618, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('left', CssNum(0, 'px'))]),
  ]),
  RaftUtility(
    '[&>svg]:mt-[calc((1lh-14px)/2)]',
    2622,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [RaftDecl('margin-top', CssCalc(_v102))]),
    ],
  ),
  RaftUtility(
    '[&>svg]:mt-[calc((1lh-16px)/2)]',
    2623,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [RaftDecl('margin-top', CssCalc(_v104))]),
    ],
  ),
  RaftUtility(
    '[&>svg]:mt-[calc((1lh-20px)/2)]',
    2624,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [RaftDecl('margin-top', CssCalc(_v45))]),
    ],
  ),
  RaftUtility(
    '[&>svg]:pointer-events-none',
    2614,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [
        RaftDecl('pointer-events', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility('[&>svg]:relative', 2616, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('position', CssKeyword('relative')),
    ]),
  ]),
  RaftUtility('[&>svg]:row-start-1', 2621, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('grid-row-start', CssNum(1))]),
  ]),
  RaftUtility('[&>svg]:self-center', 2638, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('align-self', CssKeyword('center')),
    ]),
  ]),
  RaftUtility('[&>svg]:shrink-0', 2636, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('flex-shrink', CssNum(0))]),
  ]),
  RaftUtility('[&>svg]:size-2.5!', 2627, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', CssNum(10, 'px'), true),
      RaftDecl('height', CssNum(10, 'px'), true),
    ]),
  ]),
  RaftUtility('[&>svg]:size-3', 2628, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', CssNum(12, 'px')),
      RaftDecl('height', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('[&>svg]:size-3.5', 2629, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', CssNum(14, 'px')),
      RaftDecl('height', CssNum(14, 'px')),
    ]),
  ]),
  RaftUtility('[&>svg]:size-4', 2630, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', CssNum(16, 'px')),
      RaftDecl('height', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('[&>svg]:size-5', 2631, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', CssNum(20, 'px')),
      RaftDecl('height', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('[&>svg]:size-9', 2632, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', CssNum(36, 'px')),
      RaftDecl('height', CssNum(36, 'px')),
    ]),
  ]),
  RaftUtility('[&>svg]:size-[13px]', 2633, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', CssNum(13, 'px')),
      RaftDecl('height', CssNum(13, 'px')),
    ]),
  ]),
  RaftUtility('[&>svg]:size-control-icon', 2634, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('width', _v105),
      RaftDecl('height', _v105),
    ]),
    RaftLayer(
      '& > svg',
      ['pointer-fine', 'width>=768'],
      1001,
      [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ],
    ),
  ]),
  RaftUtility('[&>svg]:stroke-2', 2639, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('stroke-width', CssNum(2))]),
  ]),
  RaftUtility('[&>svg]:text-foreground', 2640, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('color', _v99)]),
  ]),
  RaftUtility(
    '[&>svg]:text-foreground-hint',
    2641,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [RaftDecl('color', _v36)]),
    ],
  ),
  RaftUtility(
    '[&>svg]:text-foreground-muted',
    2642,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [RaftDecl('color', _v100)]),
    ],
  ),
  RaftUtility('[&>svg]:text-read-mark', 2643, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('color', _v106)]),
  ]),
  RaftUtility(
    '[&>svg]:top-[calc((1lh-14px)/2)]',
    2617,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [RaftDecl('top', CssCalc(_v102))]),
    ],
  ),
  RaftUtility(
    '[&>svg]:transition-transform',
    2644,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 1001, [
        RaftDecl('transition-property', _v37),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility('[&>svg]:translate-y-0', 2637, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [
      RaftDecl('--tw-translate-y', CssNum(0, 'px')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility('[&>svg]:z-raised', 2619, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg', [], 1001, [RaftDecl('z-index', CssNum(1))]),
  ]),
  RaftUtility('[&>svg_*]:stroke-2', 2658, RaftUtilityStatus.descendant, [
    RaftLayer('& > svg *', [], 1001, [RaftDecl('stroke-width', CssNum(2))]),
  ]),
  RaftUtility(
    '[&>tr:last-child>td]:border-b-0',
    2674,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > tr:last-child > td', [], 2002, [
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-bottom-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>tr:last-child>th]:border-b-0',
    2675,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > tr:last-child > th', [], 2002, [
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-bottom-width', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&>tr]:active:bg-fill-medium',
    2673,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > tr:active', [], 2001, [
        RaftDecl('background-color', _v98),
      ]),
    ],
  ),
  RaftUtility(
    '[&>tr]:hover:bg-fill-subtle',
    2672,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > tr:hover', [], 2001, [
        RaftDecl('background-color', _v107),
      ]),
    ],
  ),
  RaftUtility(
    '[&[data-ending-style]:not([data-swipe-direction])]:transform-[translateY(120%)_scale(0.98)]',
    2676,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style', 'not:data-swipe-direction'],
        3000,
        [
          RaftDecl('transform', CssSeq([_v108, _v109])),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-has-description]_[data-slot=toast-body]]:self-start',
    2677,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=toast-body]',
        ['data-has-description'],
        3000,
        [RaftDecl('align-self', _v53)],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-has-description]_[data-slot=toast-icon]]:self-start',
    2678,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=toast-icon]',
        ['data-has-description'],
        3000,
        [RaftDecl('align-self', _v53)],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-has-icon][data-has-actions]]:grid-cols-[auto_minmax(0,1fr)_auto]',
    2679,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-has-actions', 'data-has-icon'],
        3000,
        [RaftDecl('grid-template-columns', _v111)],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-panel-open]_[data-slot=sidebar-section-chevron]]:rotate-90',
    2680,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=sidebar-section-chevron]',
        ['data-panel-open'],
        3000,
        [RaftDecl('rotate', CssNum(90, 'deg'))],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-panel-open]_[data-slot=system-message-group-chevron]]:-rotate-90',
    2681,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=system-message-group-chevron]',
        ['data-panel-open'],
        3000,
        [RaftDecl('rotate', CssNum(-90, 'deg'))],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-stacked]>[data-slot=description-item]+[data-slot=description-item]>[data-slot=description-term]]:mt-2',
    2682,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] + [data-slot=description-item] > [data-slot=description-term]',
        ['data-stacked'],
        5000,
        [RaftDecl('margin-top', CssNum(8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-stacked]>[data-slot=description-item]>*]:col-span-full',
    2683,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > *',
        ['data-stacked'],
        3000,
        [RaftDecl('grid-column', _v112)],
      ),
    ],
  ),
  RaftUtility(
    '[&[data-stacked]>[data-slot=description-item]>[data-slot=description-details]]:min-h-0',
    2684,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [data-slot=description-item] > [data-slot=description-details]',
        ['data-stacked'],
        4000,
        [RaftDecl('min-height', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&_[data-icon]:not(svg):not([class*=\'size-\'])]:size-4',
    2406,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-icon]:not(svg):not([class*=\'size-\'])', [], 3001, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-icon]:not(svg):not([class*=\'size-\'])]:size-[18px]',
    2407,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-icon]:not(svg):not([class*=\'size-\'])', [], 3001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-picker-trigger-indicator]>svg]:size-3.5',
    2408,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-picker-trigger-indicator] > svg', [], 2001, [
        RaftDecl('width', CssNum(14, 'px')),
        RaftDecl('height', CssNum(14, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-picker-trigger-indicator]>svg]:stroke-2',
    2409,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-picker-trigger-indicator] > svg', [], 2001, [
        RaftDecl('stroke-width', CssNum(2)),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-picker-trigger-indicator]>svg_*]:stroke-2',
    2410,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-picker-trigger-indicator] > svg *', [], 2001, [
        RaftDecl('stroke-width', CssNum(2)),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'combobox-clear\']]:px-0',
    2411,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=\'combobox-clear\']', [], 2000, [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'combobox-trigger-indicator\']>svg]:shrink-0',
    2414,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=\'combobox-trigger-indicator\'] > svg',
        [],
        2001,
        [RaftDecl('flex-shrink', CssNum(0))],
      ),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'combobox-trigger-indicator\']>svg]:size-4',
    2413,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=\'combobox-trigger-indicator\'] > svg',
        [],
        2001,
        [
          RaftDecl('width', CssNum(16, 'px')),
          RaftDecl('height', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'combobox-trigger-indicator\']]:size-4',
    2412,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=\'combobox-trigger-indicator\']', [], 2000, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'select-trigger-content\']_svg:not([class*=\'size-\'])]:size-4',
    2416,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=\'select-trigger-content\'] svg:not([class*=\'size-\'])',
        [],
        3001,
        [
          RaftDecl('width', CssNum(16, 'px')),
          RaftDecl('height', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'select-trigger-content\']_svg:not([class*=\'stroke-\'])]:stroke-2',
    2417,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=\'select-trigger-content\'] svg:not([class*=\'stroke-\'])',
        [],
        3001,
        [RaftDecl('stroke-width', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'select-trigger-content\']_svg]:shrink-0',
    2415,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=\'select-trigger-content\'] svg', [], 2001, [
        RaftDecl('flex-shrink', CssNum(0)),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'spinner\']]:size-3',
    2418,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=\'spinner\']', [], 2000, [
        RaftDecl('width', CssNum(12, 'px')),
        RaftDecl('height', CssNum(12, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=\'spinner\']]:text-xs',
    2419,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=\'spinner\']', [], 2000, [
        RaftDecl('font-size', CssNum(12, 'px')),
        RaftDecl('line-height', _v114),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=announcement-picture]+[data-slot=announcement-text]]:mt-5',
    2420,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=announcement-picture] + [data-slot=announcement-text]',
        [],
        3000,
        [RaftDecl('margin-top', CssNum(20, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=avatar][data-size=md]]:size-(--mi-avatar,35px)',
    2421,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=avatar][data-size=md]', [], 3000, [
        RaftDecl('width', _v115),
        RaftDecl('height', _v115),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=button]]:ease-out',
    2422,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=button]', [], 2000, [
        RaftDecl('--tw-ease', _v116),
        RaftDecl('transition-timing-function', _v116),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=dialog-body]]:content-start',
    2423,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=dialog-body]', [], 2000, [
        RaftDecl('align-content', _v53),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=dialog-body]]:pb-[max(16px,env(safe-area-inset-bottom,0px))]',
    2426,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=dialog-body]', [], 2000, [
        RaftDecl('padding-bottom', _v119),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=dialog-body]]:pt-4',
    2425,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=dialog-body]', [], 2000, [
        RaftDecl('padding-top', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=dialog-body]]:px-4',
    2424,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=dialog-body]', [], 2000, [
        RaftDecl('padding-left', CssNum(16, 'px')),
        RaftDecl('padding-right', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=kbd-group]_[data-slot=kbd]]:ml-0',
    2427,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=kbd-group] [data-slot=kbd]', [], 3000, [
        RaftDecl('margin-left', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=kbd][data-glyph=icon]]:px-0',
    2428,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=kbd][data-glyph=icon]', [], 3000, [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=message-attachment-action]_svg]:size-4',
    2429,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=message-attachment-action] svg', [], 2001, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=message-reaction-glyph]>svg]:size-4',
    2430,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=message-reaction-glyph] > svg', [], 2001, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=sidebar-group-label]]:font-bold',
    2436,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=sidebar-group-label]', [], 2000, [
        RaftDecl('--tw-font-weight', CssNum(700)),
        RaftDecl('font-weight', CssNum(700)),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=sidebar-group-label]]:gap-2',
    2433,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=sidebar-group-label]', [], 2000, [
        RaftDecl('row-gap', CssNum(8, 'px')),
        RaftDecl('column-gap', CssNum(8, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=sidebar-group-label]]:mb-0',
    2432,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=sidebar-group-label]', [], 2000, [
        RaftDecl('margin-bottom', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=sidebar-group-label]]:mt-3',
    2431,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=sidebar-group-label]', [], 2000, [
        RaftDecl('margin-top', CssNum(12, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=sidebar-group-label]]:px-5',
    2434,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=sidebar-group-label]', [], 2000, [
        RaftDecl('padding-left', CssNum(20, 'px')),
        RaftDecl('padding-right', CssNum(20, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=sidebar-group-label]]:py-0',
    2435,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=sidebar-group-label]', [], 2000, [
        RaftDecl('padding-top', CssNum(0, 'px')),
        RaftDecl('padding-bottom', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=sidebar-group-label]]:tracking-normal',
    2437,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=sidebar-group-label]', [], 2000, [
        RaftDecl('--tw-tracking', CssNum(0, 'em')),
        RaftDecl('letter-spacing', CssNum(0, 'em')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=task-card-status-label]]:gap-1.5',
    2439,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=task-card-status-label]', [], 2000, [
        RaftDecl('row-gap', CssNum(6, 'px')),
        RaftDecl('column-gap', CssNum(6, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=toast-content][data-behind]]:opacity-0',
    2440,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=toast-content][data-behind]', [], 3000, [
        RaftDecl('opacity', CssNum(0, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_[data-slot=toast-content][data-expanded]]:opacity-100',
    2441,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& [data-slot=toast-content][data-expanded]', [], 3000, [
        RaftDecl('opacity', CssNum(100, '%')),
      ]),
    ],
  ),
  RaftUtility('[&_a]:decoration-[1.5px]', 2443, RaftUtilityStatus.descendant, [
    RaftLayer('& a', [], 1001, [
      RaftDecl('text-decoration-thickness', CssNum(1.5, 'px')),
    ]),
  ]),
  RaftUtility(
    '[&_a]:focus-visible:shadow-focus',
    2447,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& a:focus-visible', [], 2001, [
        RaftDecl('--tw-shadow', _v120),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility('[&_a]:hover:underline', 2446, RaftUtilityStatus.descendant, [
    RaftLayer('& a:hover', [], 2001, [
      RaftDecl('text-decoration-line', CssKeyword('underline')),
    ]),
  ]),
  RaftUtility('[&_a]:outline-none', 2445, RaftUtilityStatus.descendant, [
    RaftLayer('& a', [], 1001, [
      RaftDecl('--tw-outline-style', CssKeyword('none')),
      RaftDecl('outline-style', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('[&_a]:rounded-[2px]', 2442, RaftUtilityStatus.descendant, [
    RaftLayer('& a', [], 1001, [
      RaftDecl('border-top-left-radius', CssNum(2, 'px')),
      RaftDecl('border-top-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility(
    '[&_a]:underline-offset-[3px]',
    2444,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& a', [], 1001, [
        RaftDecl('text-underline-offset', CssNum(3, 'px')),
      ]),
    ],
  ),
  RaftUtility('[&_h1]:font-bold', 2449, RaftUtilityStatus.descendant, [
    RaftLayer('& h1', [], 1001, [
      RaftDecl('--tw-font-weight', CssNum(700)),
      RaftDecl('font-weight', CssNum(700)),
    ]),
  ]),
  RaftUtility('[&_h1]:text-xl', 2448, RaftUtilityStatus.descendant, [
    RaftLayer('& h1', [], 1001, [
      RaftDecl('font-size', CssNum(20, 'px')),
      RaftDecl('line-height', _v121),
    ]),
  ]),
  RaftUtility('[&_h2]:font-bold', 2451, RaftUtilityStatus.descendant, [
    RaftLayer('& h2', [], 1001, [
      RaftDecl('--tw-font-weight', CssNum(700)),
      RaftDecl('font-weight', CssNum(700)),
    ]),
  ]),
  RaftUtility('[&_h2]:text-lg', 2450, RaftUtilityStatus.descendant, [
    RaftLayer('& h2', [], 1001, [
      RaftDecl('font-size', CssNum(18, 'px')),
      RaftDecl('line-height', _v123),
    ]),
  ]),
  RaftUtility('[&_h3]:font-bold', 2453, RaftUtilityStatus.descendant, [
    RaftLayer('& h3', [], 1001, [
      RaftDecl('--tw-font-weight', CssNum(700)),
      RaftDecl('font-weight', CssNum(700)),
    ]),
  ]),
  RaftUtility('[&_h3]:text-base', 2452, RaftUtilityStatus.descendant, [
    RaftLayer('& h3', [], 1001, [
      RaftDecl('font-size', CssNum(16, 'px')),
      RaftDecl('line-height', _v124),
    ]),
  ]),
  RaftUtility('[&_img]:bg-transparent', 2457, RaftUtilityStatus.descendant, [
    RaftLayer('& img', [], 1001, [RaftDecl('background-color', _v11)]),
  ]),
  RaftUtility('[&_img]:block', 2455, RaftUtilityStatus.descendant, [
    RaftLayer('& img', [], 1001, [RaftDecl('display', CssKeyword('block'))]),
  ]),
  RaftUtility('[&_img]:object-contain', 2458, RaftUtilityStatus.descendant, [
    RaftLayer('& img', [], 1001, [
      RaftDecl('object-fit', CssKeyword('contain')),
    ]),
  ]),
  RaftUtility('[&_img]:object-cover', 2459, RaftUtilityStatus.descendant, [
    RaftLayer('& img', [], 1001, [RaftDecl('object-fit', CssKeyword('cover'))]),
  ]),
  RaftUtility(
    '[&_img]:pointer-events-none',
    2454,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& img', [], 1001, [
        RaftDecl('pointer-events', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility('[&_img]:size-full', 2456, RaftUtilityStatus.descendant, [
    RaftLayer('& img', [], 1001, [
      RaftDecl('width', CssNum(100, '%')),
      RaftDecl('height', CssNum(100, '%')),
    ]),
  ]),
  RaftUtility('[&_ol]:list-decimal', 2460, RaftUtilityStatus.descendant, [
    RaftLayer('& ol', [], 1001, [
      RaftDecl('list-style-type', CssKeyword('decimal')),
    ]),
  ]),
  RaftUtility('[&_ol]:pl-5', 2461, RaftUtilityStatus.descendant, [
    RaftLayer('& ol', [], 1001, [RaftDecl('padding-left', CssNum(20, 'px'))]),
  ]),
  RaftUtility('[&_p+p]:mt-3', 2462, RaftUtilityStatus.descendant, [
    RaftLayer('& p + p', [], 1002, [RaftDecl('margin-top', CssNum(12, 'px'))]),
  ]),
  RaftUtility(
    '[&_pre]:focus-visible:keyboard:inset-ring-2',
    2466,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& pre:focus-visible:not(:where(:root[data-input-modality="pointer"] *))',
        [],
        2001,
        [
          RaftDecl('--tw-inset-ring-shadow', _v126),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&_pre]:focus-visible:keyboard:inset-ring-foreground',
    2467,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& pre:focus-visible:not(:where(:root[data-input-modality="pointer"] *))',
        [],
        2001,
        [RaftDecl('--tw-inset-ring-color', _v99)],
      ),
    ],
  ),
  RaftUtility('[&_pre]:max-w-full', 2463, RaftUtilityStatus.descendant, [
    RaftLayer('& pre', [], 1001, [RaftDecl('max-width', CssNum(100, '%'))]),
  ]),
  RaftUtility('[&_pre]:outline-none', 2465, RaftUtilityStatus.descendant, [
    RaftLayer('& pre', [], 1001, [
      RaftDecl('--tw-outline-style', CssKeyword('none')),
      RaftDecl('outline-style', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('[&_pre]:overflow-x-auto', 2464, RaftUtilityStatus.descendant, [
    RaftLayer('& pre', [], 1001, [RaftDecl('overflow-x', CssKeyword('auto'))]),
  ]),
  RaftUtility(
    '[&_pre_span]:text-(--shiki-light,currentColor)',
    2468,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& pre span', [], 1002, [RaftDecl('color', _v127)]),
    ],
  ),
  RaftUtility('[&_strong]:bg-attention', 2476, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [RaftDecl('background-color', _v128)]),
  ]),
  RaftUtility('[&_strong]:font-bold', 2480, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [
      RaftDecl('--tw-font-weight', CssNum(700)),
      RaftDecl('font-weight', CssNum(700)),
    ]),
  ]),
  RaftUtility('[&_strong]:font-mono', 2478, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [RaftDecl('font-family', _v131)]),
  ]),
  RaftUtility('[&_strong]:h-5', 2471, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [RaftDecl('height', CssNum(20, 'px'))]),
  ]),
  RaftUtility('[&_strong]:inline-flex', 2470, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [RaftDecl('display', _v38)]),
  ]),
  RaftUtility(
    '[&_strong]:inset-ring-[1.5px]',
    2483,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& strong', [], 1001, [
        RaftDecl('--tw-inset-ring-shadow', _v132),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    '[&_strong]:inset-ring-sticker-ink',
    2485,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& strong', [], 1001, [
        RaftDecl('--tw-inset-ring-color', _v133),
      ]),
    ],
  ),
  RaftUtility('[&_strong]:items-center', 2473, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [
      RaftDecl('align-items', CssKeyword('center')),
    ]),
  ]),
  RaftUtility('[&_strong]:justify-center', 2474, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [
      RaftDecl('justify-content', CssKeyword('center')),
    ]),
  ]),
  RaftUtility('[&_strong]:min-w-5', 2472, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [RaftDecl('min-width', CssNum(20, 'px'))]),
  ]),
  RaftUtility('[&_strong]:px-1.5', 2477, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [
      RaftDecl('padding-left', CssNum(6, 'px')),
      RaftDecl('padding-right', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('[&_strong]:ring-[1.5px]', 2482, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [
      RaftDecl('--tw-ring-shadow', _v135),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility(
    '[&_strong]:ring-sticker-edge',
    2484,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& strong', [], 1001, [RaftDecl('--tw-ring-color', _v136)]),
    ],
  ),
  RaftUtility(
    '[&_strong]:rounded-sticker',
    2475,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& strong', [], 1001, [
        RaftDecl('border-top-left-radius', CssNum(4, 'px')),
        RaftDecl('border-top-right-radius', CssNum(4, 'px')),
        RaftDecl('border-bottom-right-radius', CssNum(4, 'px')),
        RaftDecl('border-bottom-left-radius', CssNum(4, 'px')),
      ]),
    ],
  ),
  RaftUtility('[&_strong]:text-mono-meta', 2479, RaftUtilityStatus.descendant, [
    RaftLayer('& strong', [], 1001, [
      RaftDecl('font-size', CssNum(12, 'px')),
      RaftDecl('line-height', _v137),
    ]),
    RaftLayer(
      '& strong',
      ['pointer-fine', 'width>=768'],
      1001,
      [RaftDecl('line-height', _v35)],
    ),
  ]),
  RaftUtility(
    '[&_strong]:text-sticker-ink',
    2481,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& strong', [], 1001, [RaftDecl('color', _v133)]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-3',
    2517,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(12, 'px')),
        RaftDecl('height', CssNum(12, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-3.5',
    2518,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(14, 'px')),
        RaftDecl('height', CssNum(14, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-4',
    2519,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-4.5',
    2520,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-5',
    2521,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(20, 'px')),
        RaftDecl('height', CssNum(20, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-[11px]',
    2522,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(11, 'px')),
        RaftDecl('height', CssNum(11, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-[18px]',
    2523,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-[22px]',
    2524,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', CssNum(22, 'px')),
        RaftDecl('height', CssNum(22, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'size-\'])]:size-control-icon',
    2525,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'size-\'])', [], 2001, [
        RaftDecl('width', _v105),
        RaftDecl('height', _v105),
      ]),
      RaftLayer(
        '& svg:not([class*=\'size-\'])',
        ['pointer-fine', 'width>=768'],
        2001,
        [
          RaftDecl('width', CssNum(18, 'px')),
          RaftDecl('height', CssNum(18, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[&_svg:not([class*=\'stroke-\'])]:stroke-2',
    2527,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([class*=\'stroke-\'])', [], 2001, [
        RaftDecl('stroke-width', CssNum(2)),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg:not([data-slot=task-status-icon])]:-mx-0.5',
    2528,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg:not([data-slot=task-status-icon])', [], 2001, [
        RaftDecl('margin-left', CssNum(-2, 'px')),
        RaftDecl('margin-right', CssNum(-2, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg[data-slot=task-status-icon]]:size-2.5',
    2529,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg[data-slot=task-status-icon]', [], 2001, [
        RaftDecl('width', CssNum(10, 'px')),
        RaftDecl('height', CssNum(10, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[&_svg]:[vector-effect:non-scaling-stroke]',
    2510,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg', [], 1001, [RaftDecl('vector-effect', _v138)]),
    ],
  ),
  RaftUtility('[&_svg]:lead-icon', 2502, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('flex-shrink', CssNum(0)),
      RaftDecl('align-self', CssKeyword('start')),
      RaftDecl('translate', _v52),
    ]),
  ]),
  RaftUtility(
    '[&_svg]:pointer-events-none',
    2486,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg', [], 1001, [
        RaftDecl('pointer-events', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility('[&_svg]:self-center', 2505, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('align-self', CssKeyword('center')),
    ]),
  ]),
  RaftUtility('[&_svg]:shrink-0', 2503, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [RaftDecl('flex-shrink', CssNum(0))]),
  ]),
  RaftUtility('[&_svg]:size-2.5', 2487, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(10, 'px')),
      RaftDecl('height', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-3', 2488, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(12, 'px')),
      RaftDecl('height', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-3.5', 2489, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(14, 'px')),
      RaftDecl('height', CssNum(14, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-4', 2490, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(16, 'px')),
      RaftDecl('height', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-4.5', 2491, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(18, 'px')),
      RaftDecl('height', CssNum(18, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-5', 2492, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(20, 'px')),
      RaftDecl('height', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-5.5', 2493, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(22, 'px')),
      RaftDecl('height', CssNum(22, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-6', 2494, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(24, 'px')),
      RaftDecl('height', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-9', 2495, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(36, 'px')),
      RaftDecl('height', CssNum(36, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-[0.857em]', 2496, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(0.857, 'em')),
      RaftDecl('height', CssNum(0.857, 'em')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-[10px]', 2497, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(10, 'px')),
      RaftDecl('height', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-[11px]', 2498, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(11, 'px')),
      RaftDecl('height', CssNum(11, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-[13px]', 2499, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(13, 'px')),
      RaftDecl('height', CssNum(13, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-[18px]', 2500, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(18, 'px')),
      RaftDecl('height', CssNum(18, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:size-[22px]', 2501, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('width', CssNum(22, 'px')),
      RaftDecl('height', CssNum(22, 'px')),
    ]),
  ]),
  RaftUtility('[&_svg]:stroke-2', 2506, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [RaftDecl('stroke-width', CssNum(2))]),
  ]),
  RaftUtility('[&_svg]:text-foreground', 2507, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [RaftDecl('color', _v99)]),
  ]),
  RaftUtility(
    '[&_svg]:text-foreground-muted',
    2508,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg', [], 1001, [RaftDecl('color', _v100)]),
    ],
  ),
  RaftUtility(
    '[&_svg]:transition-transform',
    2509,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg', [], 1001, [
        RaftDecl('transition-property', _v37),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility('[&_svg]:translate-y-0', 2504, RaftUtilityStatus.descendant, [
    RaftLayer('& svg', [], 1001, [
      RaftDecl('--tw-translate-y', CssNum(0, 'px')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility(
    '[&_svg_*]:[vector-effect:non-scaling-stroke]',
    2516,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& svg *', [], 1001, [RaftDecl('vector-effect', _v138)]),
    ],
  ),
  RaftUtility('[&_svg_*]:stroke-2', 2515, RaftUtilityStatus.descendant, [
    RaftLayer('& svg *', [], 1001, [RaftDecl('stroke-width', CssNum(2))]),
  ]),
  RaftUtility('[&_ul]:list-disc', 2530, RaftUtilityStatus.descendant, [
    RaftLayer('& ul', [], 1001, [
      RaftDecl('list-style-type', CssKeyword('disc')),
    ]),
  ]),
  RaftUtility('[&_ul]:pl-5', 2531, RaftUtilityStatus.descendant, [
    RaftLayer('& ul', [], 1001, [RaftDecl('padding-left', CssNum(20, 'px'))]),
  ]),
  RaftUtility(
    '[&~[data-slot=input-group-control]]:pl-0',
    2685,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& ~ [data-slot=input-group-control]', [], 2000, [
        RaftDecl('padding-left', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--badge-ring:var(--badge-ring-light)]',
    984,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--badge-ring', _v139)]),
    ],
  ),
  RaftUtility(
    '[--banner-button:--spacing(8)]',
    985,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--banner-button', CssNum(32, 'px')),
      ]),
    ],
  ),
  RaftUtility('[--ca-overlay-border:1px]', 986, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--ca-overlay-border', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility(
    '[--cell-inset-end:max(0px,calc(var(--cell-inset-x)-var(--scrollbar-size,0px)))]',
    987,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--cell-inset-end', _v143)]),
    ],
  ),
  RaftUtility('[--cell-inset-x:8px]', 988, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--cell-inset-x', CssNum(8, 'px'))]),
  ]),
  RaftUtility('[--cell-pad-x:12px]', 989, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--cell-pad-x', CssNum(12, 'px'))]),
  ]),
  RaftUtility(
    '[--cell-radius:var(--radius-control)]',
    990,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--cell-radius', CssNum(8, 'px'))]),
    ],
  ),
  RaftUtility(
    '[--closed-transform:translate3d(var(--drawer-exit-x,0px),var(--drawer-exit-y,0px),0)]',
    991,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--closed-transform', _v146)]),
    ],
  ),
  RaftUtility(
    '[--code-block-header-height:--spacing(10)]',
    992,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--code-block-header-height', CssNum(40, 'px')),
      ]),
    ],
  ),
  RaftUtility('[--column-margin:20px]', 993, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--column-margin', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility(
    '[--control-embedded-size:calc(2rem-2*var(--control-embedded-inset))]',
    994,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--control-embedded-size', CssCalc(_v148)),
      ]),
    ],
  ),
  RaftUtility(
    '[--dialog-body-top:--spacing(1.5)]',
    995,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--dialog-body-top', CssNum(6, 'px')),
      ]),
    ],
  ),
  RaftUtility('[--drawer-blur:2px]', 996, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--drawer-blur', CssNum(2, 'px'))]),
  ]),
  RaftUtility(
    '[--drawer-content-height:100dvh]',
    997,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-content-height', CssNum(100, 'dvh')),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-content-height:var(--drawer-height,auto)]',
    998,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--drawer-content-height', _v149)]),
    ],
  ),
  RaftUtility(
    '[--drawer-ease:var(--ease-slide)]',
    999,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--drawer-ease', _v150)]),
    ],
  ),
  RaftUtility(
    '[--drawer-exit-x:calc(-100%-var(--drawer-inset)-2px)]',
    1000,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-exit-x', CssCalc(_v153)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-exit-x:calc(100%+var(--drawer-inset)+2px)]',
    1001,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-exit-x', CssCalc(_v155)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-exit-y:calc(-100%-var(--drawer-inset)-2px)]',
    1002,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-exit-y', CssCalc(_v153)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-exit-y:calc(100%+var(--drawer-inset)+2px)]',
    1003,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-exit-y', CssCalc(_v155)),
      ]),
    ],
  ),
  RaftUtility('[--drawer-inset:0px]', 1004, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--drawer-inset', CssNum(0, 'px'))]),
  ]),
  RaftUtility('[--drawer-inset:12px]', 1005, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--drawer-inset', CssNum(12, 'px'))]),
  ]),
  RaftUtility(
    '[--drawer-overlay-min-opacity:0.5]',
    1006,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-overlay-min-opacity', CssNum(0.5)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-offset:max(0px,calc((var(--nested-drawers)-var(--drawer-stack-progress))*var(--drawer-stack-peek)))]',
    1007,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--drawer-stack-offset', _v161)]),
    ],
  ),
  RaftUtility('[--drawer-stack-peek:16px]', 1008, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--drawer-stack-peek', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility(
    '[--drawer-stack-progress:clamp(0,var(--drawer-swipe-progress),1)]',
    1009,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--drawer-stack-progress', _v163)]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-scale-base:calc(max(0,1-(var(--nested-drawers)*var(--drawer-stack-step))))]',
    1010,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-stack-scale-base', CssCalc(_v167)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-scale:clamp(0,calc(var(--drawer-stack-scale-base)+(var(--drawer-stack-step)*var(--drawer-stack-progress))),1)]',
    1011,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--drawer-stack-scale', _v171)]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-shrink-offset:calc(var(--drawer-stack-shrink)*var(--drawer-stack-size))]',
    1012,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-stack-shrink-offset', CssCalc(_v174)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-shrink:calc(1-var(--drawer-stack-scale))]',
    1013,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-stack-shrink', CssCalc(_v176)),
      ]),
    ],
  ),
  RaftUtility('[--drawer-stack-size:100%]', 1014, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--drawer-stack-size', CssNum(100, '%')),
    ]),
  ]),
  RaftUtility(
    '[--drawer-stack-size:max(0px,var(--drawer-frontmost-height,var(--drawer-height)))]',
    1015,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--drawer-stack-size', _v179)]),
    ],
  ),
  RaftUtility('[--drawer-stack-step:0.05]', 1016, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--drawer-stack-step', CssNum(0.05)),
    ]),
  ]),
  RaftUtility(
    '[--drawer-stack-x:calc(0px-var(--drawer-stack-offset)-var(--drawer-stack-shrink-offset))]',
    1017,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-stack-x', CssCalc(_v183)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-x:calc(var(--drawer-stack-offset)+var(--drawer-stack-shrink-offset))]',
    1018,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-stack-x', CssCalc(_v184)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-y:calc(0px-var(--drawer-stack-offset)-var(--drawer-stack-shrink-offset))]',
    1019,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-stack-y', CssCalc(_v183)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-stack-y:calc(var(--drawer-stack-offset)+var(--drawer-stack-shrink-offset))]',
    1020,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-stack-y', CssCalc(_v184)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-swipe-x:var(--drawer-swipe-movement-x)]',
    1021,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--drawer-swipe-x', _v185)]),
    ],
  ),
  RaftUtility(
    '[--drawer-swipe-y:calc(var(--drawer-snap-point-offset,0px)+var(--drawer-swipe-movement-y))]',
    1022,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-swipe-y', CssCalc(_v188)),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-transform-origin:0%_50%]',
    1023,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-transform-origin', _v189),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-transform-origin:100%_50%]',
    1026,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-transform-origin', _v190),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-transform-origin:50%_0%]',
    1024,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-transform-origin', _v191),
      ]),
    ],
  ),
  RaftUtility(
    '[--drawer-transform-origin:50%_100%]',
    1025,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--drawer-transform-origin', _v192),
      ]),
    ],
  ),
  RaftUtility(
    '[--icon-inset:calc((--spacing(6)-14px)/2)]',
    1027,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--icon-inset', CssNum(5, 'px'))]),
    ],
  ),
  RaftUtility(
    '[--icon-inset:calc((--spacing(8)-18px)/2)]',
    1028,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--icon-inset', CssNum(7, 'px'))]),
    ],
  ),
  RaftUtility(
    '[--icon-inset:calc((var(--bar-button-size)-var(--control-icon-size))/2)]',
    1029,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--icon-inset', CssCalc(_v195))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--icon-inset', CssNum(5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[--icon-inset:calc((var(--control-height)-var(--control-icon-size))/2)]',
    1030,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--icon-inset', CssCalc(_v198))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--icon-inset', CssNum(8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[--icon-inset:calc((var(--frame-item-height)-20px)/2)]',
    1031,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--icon-inset', CssCalc(_v201))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--icon-inset', CssNum(7, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[--ig-addon-fg-default:var(--foreground-hint)]',
    1032,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--ig-addon-fg-default', _v36)]),
    ],
  ),
  RaftUtility(
    '[--ig-hit:calc(--spacing(1.5)+1.5px)]',
    1033,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--ig-hit', CssNum(7.5, 'px'))]),
    ],
  ),
  RaftUtility(
    '[--ig-text-fg-default:var(--foreground-hint)]',
    1034,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--ig-text-fg-default', _v36)]),
    ],
  ),
  RaftUtility(
    '[--inbox-item-skeleton-body:80%]',
    1035,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--inbox-item-skeleton-body', CssNum(80, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '[--inbox-item-skeleton-context:5rem]',
    1036,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--inbox-item-skeleton-context', CssNum(80, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--inbox-item-skeleton-title:60%]',
    1037,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--inbox-item-skeleton-title', CssNum(60, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '[--list-row-ink-2:var(--foreground-muted)]',
    1038,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--list-row-ink-2', _v100)]),
    ],
  ),
  RaftUtility(
    '[--list-row-ink-3:var(--foreground-hint)]',
    1039,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--list-row-ink-3', _v36)]),
    ],
  ),
  RaftUtility(
    '[--list-row-ink:var(--foreground)]',
    1040,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--list-row-ink', _v99)]),
    ],
  ),
  RaftUtility(
    '[--list-row-risk-ink:initial]',
    1041,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--list-row-risk-ink', CssKeyword('initial')),
      ]),
    ],
  ),
  RaftUtility(
    '[--list-row-rule-start:16px]',
    1042,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--list-row-rule-start', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--list-row-rule-start:63px]',
    1043,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--list-row-rule-start', CssNum(63, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--list-row-skeleton-description:75%]',
    1044,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--list-row-skeleton-description', CssNum(75, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '[--list-row-skeleton-title:45%]',
    1045,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--list-row-skeleton-title', CssNum(45, '%')),
      ]),
    ],
  ),
  RaftUtility(
    '[--message-reference-em:1em]',
    1046,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--message-reference-em', CssNum(1, 'em')),
      ]),
    ],
  ),
  RaftUtility(
    '[--meter-indicator:var(--info)]',
    1047,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--meter-indicator', _v202)]),
    ],
  ),
  RaftUtility(
    '[--meter-indicator:var(--warning)]',
    1048,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--meter-indicator', _v203)]),
    ],
  ),
  RaftUtility(
    '[--meter-value:var(--foreground-muted)]',
    1049,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--meter-value', _v100)]),
    ],
  ),
  RaftUtility(
    '[--meter-value:var(--warning-strong)]',
    1050,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--meter-value', _v204)]),
    ],
  ),
  RaftUtility(
    '[--mi-row-fill:var(--located-fill)]',
    1051,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--mi-row-fill', _v205)]),
    ],
  ),
  RaftUtility(
    '[--panel-footer-clearance:0rem]',
    1052,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--panel-footer-clearance', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--panel-footer-clearance:10rem]',
    1053,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--panel-footer-clearance', CssNum(160, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--progress-color:var(--danger)]',
    1054,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--progress-color', _v206)]),
    ],
  ),
  RaftUtility(
    '[--progress-color:var(--foreground)]',
    1055,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--progress-color', _v99)]),
    ],
  ),
  RaftUtility(
    '[--progress-color:var(--info)]',
    1056,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--progress-color', _v202)]),
    ],
  ),
  RaftUtility(
    '[--progress-color:var(--success)]',
    1057,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--progress-color', _v207)]),
    ],
  ),
  RaftUtility(
    '[--progress-color:var(--warning)]',
    1058,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--progress-color', _v203)]),
    ],
  ),
  RaftUtility(
    '[--progress-indicator:var(--progress-color)]',
    1059,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--progress-indicator', _v208)]),
    ],
  ),
  RaftUtility(
    '[--progress-track:var(--fill-muted)]',
    1060,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--progress-track', _v209)]),
    ],
  ),
  RaftUtility(
    '[--r-scroll-area-resize-grip-size:0px]',
    1061,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--r-scroll-area-resize-grip-size', CssNum(0, 'px')),
      ]),
    ],
  ),
  RaftUtility('[--segment-size:2rem]', 1062, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--segment-size', CssNum(32, 'px'))]),
  ]),
  RaftUtility(
    '[--shell-header-height:var(--header-height)]',
    1063,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--shell-header-height', _v210)]),
    ],
  ),
  RaftUtility('[--spinner-gap:1.5px]', 1064, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--spinner-gap', CssNum(1.5, 'px'))]),
  ]),
  RaftUtility('[--spinner-gap:2px]', 1065, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--spinner-gap', CssNum(2, 'px'))]),
  ]),
  RaftUtility('[--spinner-gap:3px]', 1066, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--spinner-gap', CssNum(3, 'px'))]),
  ]),
  RaftUtility('[--spinner-pixel:4px]', 1067, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--spinner-pixel', CssNum(4, 'px'))]),
  ]),
  RaftUtility('[--spinner-pixel:5px]', 1068, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--spinner-pixel', CssNum(5, 'px'))]),
  ]),
  RaftUtility('[--spinner-pixel:6px]', 1069, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--spinner-pixel', CssNum(6, 'px'))]),
  ]),
  RaftUtility('[--spinner-pixel:8px]', 1070, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--spinner-pixel', CssNum(8, 'px'))]),
  ]),
  RaftUtility(
    '[--status-color:var(--attention-400)]',
    1071,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v128)]),
    ],
  ),
  RaftUtility(
    '[--status-color:var(--danger)]',
    1072,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v206)]),
    ],
  ),
  RaftUtility(
    '[--status-color:var(--info)]',
    1073,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v202)]),
    ],
  ),
  RaftUtility(
    '[--status-color:var(--palette-stone-400)]',
    1074,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v211)]),
    ],
  ),
  RaftUtility(
    '[--status-color:var(--presence-busy)]',
    1075,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v212)]),
    ],
  ),
  RaftUtility(
    '[--status-color:var(--presence-offline)]',
    1076,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v213)]),
    ],
  ),
  RaftUtility(
    '[--status-color:var(--success)]',
    1077,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v207)]),
    ],
  ),
  RaftUtility(
    '[--status-color:var(--warning)]',
    1078,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--status-color', _v203)]),
    ],
  ),
  RaftUtility(
    '[--title-trigger-inset:calc(--spacing(2)+1.5px)]',
    1079,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--title-trigger-inset', CssNum(9.5, 'px')),
      ]),
    ],
  ),
  RaftUtility('[--toast-gap:0.5rem]', 1080, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--toast-gap', CssNum(8, 'px'))]),
  ]),
  RaftUtility('[--toast-peek-dir:-1]', 1081, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--toast-peek-dir', CssNum(-1))]),
  ]),
  RaftUtility('[--toast-peek:0.5rem]', 1082, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--toast-peek', CssNum(8, 'px'))]),
  ]),
  RaftUtility(
    '[--toast-scale:calc(max(0.84,1-(var(--toast-index)*0.04)))]',
    1083,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--toast-scale', CssCalc(_v216))]),
    ],
  ),
  RaftUtility(
    '[--toast-stack-height:var(--toast-frontmost-height,var(--toast-height))]',
    1084,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--toast-stack-height', _v218)]),
    ],
  ),
  RaftUtility(
    '[--toast-title-only-min-h:2.75rem]',
    1085,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--toast-title-only-min-h', CssNum(44, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--toast-title-only-px:1rem]',
    1086,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--toast-title-only-px', CssNum(16, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--toast-title-only-py:0.75rem]',
    1087,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--toast-title-only-py', CssNum(12, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[--toast-y:calc((var(--toast-offset-y)*-1)-(var(--toast-index)*var(--toast-gap))+var(--toast-swipe-movement-y))]',
    1088,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('--toast-y', CssCalc(_v224))]),
    ],
  ),
  RaftUtility(
    '[-webkit-overflow-scrolling:touch]',
    1089,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('-webkit-overflow-scrolling', CssKeyword('touch')),
      ]),
    ],
  ),
  RaftUtility(
    '[-webkit-touch-callout:none]',
    1090,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('-webkit-touch-callout', CssKeyword('none')),
      ]),
    ],
  ),
  RaftUtility('[:where(&)>*]:shrink-0', 2686, RaftUtilityStatus.descendant, [
    RaftLayer(':where(&) > *', [], 0, [RaftDecl('flex-shrink', CssNum(0))]),
  ]),
  RaftUtility(
    '[@media(hover:hover)]:has-[[data-slot=file-row-open]:hover]:overlay-subtle',
    2687,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=file-row-open+hover'],
        3000,
        [RaftDecl('background-image', _v225)],
      ),
    ],
  ),
  RaftUtility(
    '[@media(hover:none)]:opacity-100',
    2689,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover-none'],
        1000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility('[@media(hover:none)]:size-5', 2688, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['hover-none'],
      1000,
      [
        RaftDecl('width', CssNum(20, 'px')),
        RaftDecl('height', CssNum(20, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    '[@media(max-height:600px)]:[--shell-header-height:var(--header-height-short)]',
    2698,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600'],
        1000,
        [RaftDecl('--shell-header-height', _v226)],
      ),
      RaftLayer(
        'self',
        ['height<=600', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--shell-header-height', CssCalc(_v229))],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:first:pt-1.5',
    2699,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['first-child', 'height<=600'],
        2000,
        [RaftDecl('padding-top', CssNum(6, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:h-(--header-height-short)',
    2691,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['height<=600'], 1000, [RaftDecl('height', _v226)]),
      RaftLayer(
        'self',
        ['height<=600', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('height', CssCalc(_v229))],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:min-h-8',
    2692,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600'],
        1000,
        [RaftDecl('min-height', CssNum(32, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:pb-1.5',
    2697,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600'],
        1000,
        [RaftDecl('padding-bottom', CssNum(6, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:ps-[calc(var(--raft-frame-inset-start,0px)+(var(--rail-width-short)-1px-var(--rail-item-short))/2)]',
    2695,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600'],
        1000,
        [RaftDecl('padding-left', CssCalc(_v236))],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:pt-1.5',
    2696,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600'],
        1000,
        [RaftDecl('padding-top', CssNum(6, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:py-1',
    2694,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600'],
        1000,
        [
          RaftDecl('padding-top', CssNum(4, 'px')),
          RaftDecl('padding-bottom', CssNum(4, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:size-(--rail-item-short)',
    2690,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600'],
        1000,
        [RaftDecl('width', _v233), RaftDecl('height', _v233)],
      ),
    ],
  ),
  RaftUtility(
    '[@media(max-height:600px)]:w-(--rail-width-short)',
    2693,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['height<=600'], 1000, [RaftDecl('width', _v231)]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'2xs\']>&]:[&>svg]:size-3',
    2703,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 2001, [
        RaftDecl('width', CssNum(12, 'px')),
        RaftDecl('height', CssNum(12, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'2xs\']>&]:text-[11px]',
    2702,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-size=2xs'],
        2000,
        [RaftDecl('font-size', CssNum(11, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-size=\'3xs\']>&]:[&>svg]:size-2',
    2705,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 2001, [
        RaftDecl('width', CssNum(8, 'px')),
        RaftDecl('height', CssNum(8, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'3xs\']>&]:text-[8px]',
    2704,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-size=3xs'],
        2000,
        [RaftDecl('font-size', CssNum(8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-size=\'lg\']>&]:[&>svg]:size-6',
    2707,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 2001, [
        RaftDecl('width', CssNum(24, 'px')),
        RaftDecl('height', CssNum(24, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'lg\']>&]:text-[22px]',
    2706,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-size=lg'],
        2000,
        [RaftDecl('font-size', CssNum(22, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-size=\'md\']>&]:[&>svg]:size-4.5',
    2708,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 2001, [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'sm\']>&]:[&>svg]:size-3.5',
    2710,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 2001, [
        RaftDecl('width', CssNum(14, 'px')),
        RaftDecl('height', CssNum(14, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'sm\']>&]:text-[13px]',
    2709,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-size=sm'],
        2000,
        [RaftDecl('font-size', CssNum(13, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-size=\'xl\']>&]:[&>svg]:size-12',
    2712,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 2001, [
        RaftDecl('width', CssNum(48, 'px')),
        RaftDecl('height', CssNum(48, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'xl\']>&]:text-[40px]',
    2711,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-size=xl'],
        2000,
        [RaftDecl('font-size', CssNum(40, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-size=\'xs\']>&]:[&>svg]:size-3',
    2714,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', [], 2001, [
        RaftDecl('width', CssNum(12, 'px')),
        RaftDecl('height', CssNum(12, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    '[[data-size=\'xs\']>&]:text-[11px]',
    2713,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-size=xs'],
        2000,
        [RaftDecl('font-size', CssNum(11, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=alert-dialog-header]+&]:pt-(--surface-inset)',
    2715,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=alert-dialog-header'],
        2000,
        [RaftDecl('padding-top', CssNum(20, 'px'))],
      ),
      RaftLayer(
        'self',
        [
          'ancestor:data-slot=alert-dialog-header',
          'pointer-fine',
          'width>=768',
        ],
        2000,
        [RaftDecl('padding-top', CssNum(16, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=code-block-body]>&]:col-start-2',
    2717,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=code-block-body'],
        2000,
        [RaftDecl('grid-column-start', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=code-block-body]>&]:ml-3',
    2721,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=code-block-body'],
        2000,
        [RaftDecl('margin-left', CssNum(12, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=code-block-body]>&]:mr-[calc(var(--control-embedded-inset)-0.75rem-1px)]',
    2720,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=code-block-body'],
        2000,
        [RaftDecl('margin-right', CssCalc(_v94))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=code-block-body]>&]:my-[calc(var(--control-embedded-inset)-0.5rem-1px)]',
    2719,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=code-block-body'],
        2000,
        [
          RaftDecl('margin-top', CssCalc(_v238)),
          RaftDecl('margin-bottom', CssCalc(_v238)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=code-block-body]>&]:row-start-1',
    2718,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=code-block-body'],
        2000,
        [RaftDecl('grid-row-start', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=code-block-body]>&]:z-raised',
    2716,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=code-block-body'],
        2000,
        [RaftDecl('z-index', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=comment-entry]+&]:mt-1',
    2722,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=comment-entry'],
        2000,
        [RaftDecl('margin-top', CssNum(4, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=dialog-header]+&]:pt-(--surface-inset)',
    2723,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=dialog-header'],
        2000,
        [RaftDecl('padding-top', CssNum(20, 'px'))],
      ),
      RaftLayer(
        'self',
        ['ancestor:data-slot=dialog-header', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('padding-top', CssNum(16, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=dialog-header]+&]:pt-3',
    2724,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=dialog-header'],
        2000,
        [RaftDecl('padding-top', CssNum(12, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=field]>&]:-mt-0.5',
    2725,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=field'],
        2000,
        [RaftDecl('margin-top', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=form-section]+&]:border-line-hairline',
    2727,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=form-section'],
        2000,
        [
          RaftDecl('border-top-color', _v239),
          RaftDecl('border-right-color', _v239),
          RaftDecl('border-bottom-color', _v239),
          RaftDecl('border-left-color', _v239),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=form-section]+&]:border-t',
    2726,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=form-section'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-top-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=list-row-body]>&]:mt-0.5',
    2728,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=list-row-body'],
        2000,
        [RaftDecl('margin-top', CssNum(2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=list-row]+&]:before:block',
    2729,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['ancestor:data-slot=list-row'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('display', CssKeyword('block')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=list-row][data-interactive]:not([data-attached])+&]:before:block',
    2731,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['ancestor:data-slot=list-row+data-interactive+not:data-attached'],
        4001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('display', CssKeyword('block')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=list-row][data-interactive]:not([data-attached])+&]:pt-(--settings-row-inset)',
    2730,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=list-row+data-interactive+not:data-attached'],
        4000,
        [RaftDecl('padding-top', _v240)],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=message-action-card-hint-label]+&]:-mt-1',
    2732,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=message-action-card-hint-label'],
        2000,
        [RaftDecl('margin-top', CssNum(-4, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-slot=select-item-leading]~&]:ps-[calc(--spacing(4)+(--spacing(2.5)))]',
    2733,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=select-item-leading'],
        2000,
        [RaftDecl('padding-left', CssNum(26, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-split-action-main][aria-pressed=true]~&]:[--split-action-menu-tint:var(--fill-subtle)]',
    2734,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-split-action-main+aria-pressed=true'],
        3000,
        [RaftDecl('--split-action-menu-tint', _v107)],
      ),
    ],
  ),
  RaftUtility(
    '[[data-split-action-main][data-pressed]~&]:[--split-action-menu-tint:var(--fill-subtle)]',
    2735,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-split-action-main+data-pressed'],
        3000,
        [RaftDecl('--split-action-menu-tint', _v107)],
      ),
    ],
  ),
  RaftUtility(
    '[[data-stacked]>[data-slot=message-action-card-property]+[data-slot=message-action-card-property]>&]:mt-2',
    2736,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'ancestor:data-slot=message-action-card-property',
          'ancestor:data-stacked',
        ],
        4000,
        [RaftDecl('margin-top', CssNum(8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-stacked]>[data-slot=message-action-card-property]>&]:min-h-0',
    2737,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'ancestor:data-slot=message-action-card-property',
          'ancestor:data-stacked',
        ],
        3000,
        [RaftDecl('min-height', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[[data-stacked]>[data-slot=message-action-card-property]>&]:py-0',
    2738,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'ancestor:data-slot=message-action-card-property',
          'ancestor:data-stacked',
        ],
        3000,
        [
          RaftDecl('padding-top', CssNum(0, 'px')),
          RaftDecl('padding-bottom', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-toast-placement^=top]_&[data-ending-style]:not([data-swipe-direction])]:transform-[translateY(-120%)_scale(0.98)]',
    2739,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'ancestor:data-toast-placement^=top',
          'data-ending-style',
          'not:data-swipe-direction',
        ],
        4000,
        [
          RaftDecl('transform', CssSeq([_v241, _v109])),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-toast-placement^=top]_&[data-starting-style]]:transform-[translateY(-120%)_scale(0.98)]',
    2740,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement^=top', 'data-starting-style'],
        3000,
        [
          RaftDecl('transform', CssSeq([_v241, _v109])),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[[data-type=\'server\']>&]:text-brand',
    2741,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-type=server'],
        2000,
        [RaftDecl('color', _v242)],
      ),
    ],
  ),
  RaftUtility(
    '[a,button]:active:overlay-medium',
    2539,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'is(a, button)'],
        2001,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility('[a,button]:cursor-pointer', 2537, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['is(a, button)'],
      1001,
      [RaftDecl('cursor', CssKeyword('pointer'))],
    ),
  ]),
  RaftUtility(
    '[a,button]:hover:overlay-medium',
    2538,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'is(a, button)'],
        2001,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    '[border-width:var(--ca-overlay-border,2px)]',
    548,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('border-top-width', _v244),
        RaftDecl('border-right-width', _v244),
        RaftDecl('border-bottom-width', _v244),
        RaftDecl('border-left-width', _v244),
      ]),
    ],
  ),
  RaftUtility('[button&]:bg-transparent', 2745, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['button'], 1001, [RaftDecl('background-color', _v11)]),
  ]),
  RaftUtility('[button&]:border-0', 2744, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['button'],
      1001,
      [
        RaftDecl('border-top-style', _v12),
        RaftDecl('border-right-style', _v12),
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-left-style', _v12),
        RaftDecl('border-top-width', CssNum(0, 'px')),
        RaftDecl('border-right-width', CssNum(0, 'px')),
        RaftDecl('border-bottom-width', CssNum(0, 'px')),
        RaftDecl('border-left-width', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('[button&]:cursor-pointer', 2742, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['button'],
      1001,
      [RaftDecl('cursor', CssKeyword('pointer'))],
    ),
  ]),
  RaftUtility(
    '[button&]:decoration-[1.5px]',
    2748,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['button'],
        1001,
        [RaftDecl('text-decoration-thickness', CssNum(1.5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[button&]:enabled:active:overlay-medium',
    2755,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'button', 'enabled'],
        3001,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    '[button&]:enabled:cursor-pointer',
    2752,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['button', 'enabled'],
        2001,
        [RaftDecl('cursor', CssKeyword('pointer'))],
      ),
    ],
  ),
  RaftUtility(
    '[button&]:enabled:hover:overlay-medium',
    2753,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['button', 'enabled', 'hover'],
        3001,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    '[button&]:enabled:hover:underline',
    2754,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['button', 'enabled', 'hover'],
        3001,
        [RaftDecl('text-decoration-line', CssKeyword('underline'))],
      ),
    ],
  ),
  RaftUtility(
    '[button&]:focus-visible:shadow-focus',
    2751,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['button', 'focus-visible'],
        2001,
        [RaftDecl('--tw-shadow', _v120), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('[button&]:outline-none', 2750, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['button'],
      1001,
      [
        RaftDecl('--tw-outline-style', CssKeyword('none')),
        RaftDecl('outline-style', CssKeyword('none')),
      ],
    ),
  ]),
  RaftUtility('[button&]:p-0', 2746, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['button'],
      1001,
      [
        RaftDecl('padding-top', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
        RaftDecl('padding-bottom', CssNum(0, 'px')),
        RaftDecl('padding-left', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('[button&]:rounded-chip', 2743, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['button'],
      1001,
      [
        RaftDecl('border-top-left-radius', CssNum(6, 'px')),
        RaftDecl('border-top-right-radius', CssNum(6, 'px')),
        RaftDecl('border-bottom-right-radius', CssNum(6, 'px')),
        RaftDecl('border-bottom-left-radius', CssNum(6, 'px')),
      ],
    ),
  ]),
  RaftUtility('[button&]:text-start', 2747, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['button'],
      1001,
      [RaftDecl('text-align', CssKeyword('start'))],
    ),
  ]),
  RaftUtility(
    '[button&]:underline-offset-[3px]',
    2749,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['button'],
        1001,
        [RaftDecl('text-underline-offset', CssNum(3, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    '[contain-intrinsic-block-size:auto_1lh]',
    1091,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('contain-intrinsic-block-size', _v245),
      ]),
    ],
  ),
  RaftUtility(
    '[display:var(--inbox-item-content-display,block)]',
    164,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('display', _v246)]),
    ],
  ),
  RaftUtility(
    '[display:var(--inbox-item-time-display,none)]',
    165,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('display', _v247)]),
    ],
  ),
  RaftUtility('[font-size:0.875em]', 810, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(0.875, 'em'))]),
  ]),
  RaftUtility('[font-size:inherit]', 811, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssKeyword('inherit'))]),
  ]),
  RaftUtility('[font:inherit]', 1092, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font', CssKeyword('inherit'))]),
  ]),
  RaftUtility(
    '[label>&]:after:-inset-y-[calc(max(0px,(1lh-1.25rem)/2)+4px)]',
    2757,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['ancestor:label'],
        1002,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v250)),
          RaftDecl('bottom', CssCalc(_v250)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[label>&]:after:-inset-y-[calc(max(0px,(1lh-1.25rem)/2)+5.5px)]',
    2758,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['ancestor:label'],
        1002,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v252)),
          RaftDecl('bottom', CssCalc(_v252)),
        ],
      ),
    ],
  ),
  RaftUtility(
    '[label>&]:my-[max(0px,calc((1lh-1.25rem)/2))]',
    2756,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:label'],
        1001,
        [RaftDecl('margin-top', _v248), RaftDecl('margin-bottom', _v248)],
      ),
    ],
  ),
  RaftUtility('[li+li>&]:before:block', 2759, RaftUtilityStatus.resolved, [
    RaftLayer(
      '::before',
      ['ancestor:li'],
      1003,
      [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('display', CssKeyword('block')),
      ],
    ),
  ]),
  RaftUtility('[overflow-anchor:auto]', 1093, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-anchor', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('[overflow-clip-margin:2px]', 1094, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-clip-margin', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility(
    '[pointer-events:var(--mi-toolbar-pe,none)]',
    6,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('pointer-events', _v253)]),
    ],
  ),
  RaftUtility('[stroke-linecap:butt]', 1095, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('stroke-linecap', CssKeyword('butt')),
    ]),
  ]),
  RaftUtility('[stroke-linecap:round]', 1096, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('stroke-linecap', CssKeyword('round')),
    ]),
  ]),
  RaftUtility(
    '[text-box:trim-both_cap_alphabetic]',
    1097,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('text-box', _v255)]),
    ],
  ),
  RaftUtility('absolute', 11, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('position', CssKeyword('absolute'))]),
  ]),
  RaftUtility(
    'active:after:bg-foreground-on-hud/15',
    1416,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v256),
        ],
      ),
      RaftLayer(
        '::after',
        ['active'],
        2001,
        [RaftDecl('background-color', _v259)],
      ),
    ],
  ),
  RaftUtility(
    'active:before:bg-fill-medium',
    1413,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v98),
        ],
      ),
    ],
  ),
  RaftUtility(
    'active:before:transition-none',
    1414,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('transition-property', CssKeyword('none')),
        ],
      ),
    ],
  ),
  RaftUtility('active:bg-brand-soft', 1405, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['active'], 2000, [RaftDecl('background-color', _v260)]),
  ]),
  RaftUtility('active:bg-fill-frame-medium', 1406, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['active'], 2000, [RaftDecl('background-color', _v25)]),
  ]),
  RaftUtility('active:bg-fill-medium', 1407, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['active'], 2000, [RaftDecl('background-color', _v98)]),
  ]),
  RaftUtility('active:cursor-grabbing', 1404, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['active'],
      2000,
      [RaftDecl('cursor', CssKeyword('grabbing'))],
    ),
  ]),
  RaftUtility('active:overlay-medium', 1408, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['active'], 2000, [RaftDecl('background-image', _v243)]),
  ]),
  RaftUtility(
    'active:overlay-sticker-medium',
    1409,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active'],
        2000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility('active:text-foreground', 1410, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['active'], 2000, [RaftDecl('color', _v99)]),
  ]),
  RaftUtility('after:-inset-2', 1275, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-8, 'px')),
      RaftDecl('right', CssNum(-8, 'px')),
      RaftDecl('bottom', CssNum(-8, 'px')),
      RaftDecl('left', CssNum(-8, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-3', 1276, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-12, 'px')),
      RaftDecl('right', CssNum(-12, 'px')),
      RaftDecl('bottom', CssNum(-12, 'px')),
      RaftDecl('left', CssNum(-12, 'px')),
    ]),
  ]),
  RaftUtility(
    'after:-inset-[calc((44px-var(--frame-item-height))/2+1.5px)]',
    1277,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssCalc(_v266)),
        RaftDecl('right', CssCalc(_v266)),
        RaftDecl('bottom', CssCalc(_v266)),
        RaftDecl('left', CssCalc(_v266)),
      ]),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-6.5, 'px')),
          RaftDecl('right', CssNum(-6.5, 'px')),
          RaftDecl('bottom', CssNum(-6.5, 'px')),
          RaftDecl('left', CssNum(-6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'after:-inset-[calc((var(--control-height)+2*var(--control-hit-inset)-var(--bar-button-size))/2+1.5px)]',
    1278,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssCalc(_v273)),
        RaftDecl('right', CssCalc(_v273)),
        RaftDecl('bottom', CssCalc(_v273)),
        RaftDecl('left', CssCalc(_v273)),
      ]),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-9.5, 'px')),
          RaftDecl('right', CssNum(-9.5, 'px')),
          RaftDecl('bottom', CssNum(-9.5, 'px')),
          RaftDecl('left', CssNum(-9.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'after:-inset-[calc(--spacing(1.5)+1.5px)]',
    1279,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssNum(-7.5, 'px')),
        RaftDecl('right', CssNum(-7.5, 'px')),
        RaftDecl('bottom', CssNum(-7.5, 'px')),
        RaftDecl('left', CssNum(-7.5, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    'after:-inset-[calc(var(--spacing-control-hit)+1.5px)]',
    1280,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssCalc(_v275)),
        RaftDecl('right', CssCalc(_v275)),
        RaftDecl('bottom', CssCalc(_v275)),
        RaftDecl('left', CssCalc(_v275)),
      ]),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-6.5, 'px')),
          RaftDecl('right', CssNum(-6.5, 'px')),
          RaftDecl('bottom', CssNum(-6.5, 'px')),
          RaftDecl('left', CssNum(-6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'after:-inset-e-[calc(--spacing(2)+1.5px)]',
    1299,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('right', CssNum(-9.5, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    'after:-inset-e-[calc(--spacing(4)+1.5px)]',
    1300,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('right', CssNum(-17.5, 'px')),
      ]),
    ],
  ),
  RaftUtility('after:-inset-x-1', 1282, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(-4, 'px')),
      RaftDecl('right', CssNum(-4, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-x-2', 1283, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(-8, 'px')),
      RaftDecl('right', CssNum(-8, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-x-2.5', 1284, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(-10, 'px')),
      RaftDecl('right', CssNum(-10, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-x-3', 1285, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(-12, 'px')),
      RaftDecl('right', CssNum(-12, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-y-1.5', 1287, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-6, 'px')),
      RaftDecl('bottom', CssNum(-6, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-y-2', 1288, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-8, 'px')),
      RaftDecl('bottom', CssNum(-8, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-y-2.5', 1289, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-10, 'px')),
      RaftDecl('bottom', CssNum(-10, 'px')),
    ]),
  ]),
  RaftUtility('after:-inset-y-3', 1290, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-12, 'px')),
      RaftDecl('bottom', CssNum(-12, 'px')),
    ]),
  ]),
  RaftUtility(
    'after:-inset-y-[calc((44px-var(--frame-item-height))/2+1.5px)]',
    1291,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssCalc(_v266)),
        RaftDecl('bottom', CssCalc(_v266)),
      ]),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-6.5, 'px')),
          RaftDecl('bottom', CssNum(-6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'after:-inset-y-[calc((44px-var(--switch-height))/2+1.5px)]',
    1292,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssCalc(_v279)),
        RaftDecl('bottom', CssCalc(_v279)),
      ]),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-12.5, 'px')),
          RaftDecl('bottom', CssNum(-12.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'after:-inset-y-[calc(--spacing(1.5)+1.5px)]',
    1293,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssNum(-7.5, 'px')),
        RaftDecl('bottom', CssNum(-7.5, 'px')),
      ]),
    ],
  ),
  RaftUtility(
    'after:-inset-y-[calc(var(--spacing-control-hit)+1.5px)]',
    1294,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssCalc(_v275)),
        RaftDecl('bottom', CssCalc(_v275)),
      ]),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-6.5, 'px')),
          RaftDecl('bottom', CssNum(-6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('after:-mb-px', 1309, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('margin-bottom', CssNum(-1, 'px')),
    ]),
  ]),
  RaftUtility('after:absolute', 1274, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('position', CssKeyword('absolute')),
    ]),
  ]),
  RaftUtility('after:bg-attention-400', 1325, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v128),
    ]),
  ]),
  RaftUtility('after:border-[1.5px]', 1321, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-bottom-style', _v12),
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-top-width', CssNum(1.5, 'px')),
      RaftDecl('border-right-width', CssNum(1.5, 'px')),
      RaftDecl('border-bottom-width', CssNum(1.5, 'px')),
      RaftDecl('border-left-width', CssNum(1.5, 'px')),
    ]),
  ]),
  RaftUtility('after:border-line-hairline', 1323, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-color', _v239),
      RaftDecl('border-right-color', _v239),
      RaftDecl('border-bottom-color', _v239),
      RaftDecl('border-left-color', _v239),
    ]),
  ]),
  RaftUtility('after:border-sticker-ink', 1324, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-color', _v133),
      RaftDecl('border-right-color', _v133),
      RaftDecl('border-bottom-color', _v133),
      RaftDecl('border-left-color', _v133),
    ]),
  ]),
  RaftUtility('after:border-t', 1322, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-top-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('after:content-[\'\']', 1329, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('--tw-content', CssString('')),
      RaftDecl('content', CssVar('--tw-content')),
    ]),
  ]),
  RaftUtility('after:end-0', 1301, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('right', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('after:flex-1', 1316, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('flex', CssNum(1)),
    ]),
  ]),
  RaftUtility('after:frame-decor-rail', 1326, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-image', _v280),
      RaftDecl('background-repeat', CssKeyword('no-repeat')),
      RaftDecl('background-position', _v281),
    ]),
  ]),
  RaftUtility('after:h-28', 1312, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('height', CssNum(112, 'px')),
    ]),
  ]),
  RaftUtility('after:hidden', 1310, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('display', CssKeyword('none')),
    ]),
  ]),
  RaftUtility(
    'after:inset-[min(0px,calc((100%-44px)/2))]',
    1281,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', _v284),
        RaftDecl('right', _v284),
        RaftDecl('bottom', _v284),
        RaftDecl('left', _v284),
      ]),
    ],
  ),
  RaftUtility('after:inset-e-[-21.5px]', 1302, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('right', CssNum(-21.5, 'px')),
    ]),
  ]),
  RaftUtility('after:inset-s-0', 1297, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('after:inset-x-0', 1286, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(0, 'px')),
      RaftDecl('right', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('after:inset-y-0', 1295, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(0, 'px')),
      RaftDecl('bottom', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('after:inset-y-[-1.5px]', 1296, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-1.5, 'px')),
      RaftDecl('bottom', CssNum(-1.5, 'px')),
    ]),
  ]),
  RaftUtility('after:left-0', 1306, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('after:min-h-0', 1313, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('min-height', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('after:min-w-3', 1315, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('min-width', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility(
    'after:mr-(--inbox-item-aside-room,0px)',
    1308,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('margin-right', _v68),
      ]),
    ],
  ),
  RaftUtility('after:mt-auto', 1307, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('margin-top', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility(
    'after:opacity-[calc(1-var(--inbox-item-reveal-aside,0)*var(--inbox-item-revealed,0))]',
    1327,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('opacity', CssCalc(_v71)),
      ]),
    ],
  ),
  RaftUtility('after:pointer-events-none', 1273, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('pointer-events', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('after:right-4', 1304, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('right', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility(
    'after:right-[calc(-0.75rem-1.5px)]',
    1305,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('right', CssNum(-13.5, 'px')),
      ]),
    ],
  ),
  RaftUtility('after:rounded-[2px]', 1319, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-left-radius', CssNum(2, 'px')),
      RaftDecl('border-top-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('after:rounded-control', 1320, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-left-radius', CssNum(8, 'px')),
      RaftDecl('border-top-right-radius', CssNum(8, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(8, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('after:shrink', 1317, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('flex-shrink', CssNum(1)),
    ]),
  ]),
  RaftUtility('after:shrink-0', 1318, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('flex-shrink', CssNum(0)),
    ]),
  ]),
  RaftUtility('after:size-2.5', 1311, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('width', CssNum(10, 'px')),
      RaftDecl('height', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('after:start-0', 1298, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility(
    'after:top-[calc(--spacing(3)+(var(--text-subhead--line-height)-10px)/2)]',
    1303,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::after', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('top', CssNum(17, 'px')),
      ]),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [RaftDecl('top', CssNum(18, 'px'))],
      ),
    ],
  ),
  RaftUtility('after:transition-opacity', 1328, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('transition-property', CssKeyword('opacity')),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('after:w-12', 1314, RaftUtilityStatus.resolved, [
    RaftLayer('::after', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('width', CssNum(48, 'px')),
    ]),
  ]),
  RaftUtility('align-baseline', 782, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('vertical-align', CssKeyword('baseline')),
    ]),
  ]),
  RaftUtility('align-bottom', 783, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('vertical-align', CssKeyword('bottom')),
    ]),
  ]),
  RaftUtility('align-middle', 784, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('vertical-align', CssKeyword('middle')),
    ]),
  ]),
  RaftUtility('align-top', 785, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('vertical-align', CssKeyword('top')),
    ]),
  ]),
  RaftUtility(
    'animate-[raft-toast-timeout-progress_var(--toast-progress-duration)_linear_forwards]',
    425,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('animation', _v287)]),
    ],
  ),
  RaftUtility('animate-pulse', 426, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('animation', _v289)]),
  ]),
  RaftUtility(
    'aria-[current=page]:text-foreground',
    1610,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['aria-current=page'], 2000, [RaftDecl('color', _v99)]),
    ],
  ),
  RaftUtility('aria-current:font-bold', 1579, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-current=true'],
      2000,
      [
        RaftDecl('--tw-font-weight', CssNum(700)),
        RaftDecl('font-weight', CssNum(700)),
      ],
    ),
  ]),
  RaftUtility(
    'aria-disabled:[--list-row-ink-2:var(--foreground-disabled)]',
    1592,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [RaftDecl('--list-row-ink-2', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:[--list-row-ink-3:var(--foreground-disabled)]',
    1593,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [RaftDecl('--list-row-ink-3', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:[--list-row-ink:var(--foreground-disabled)]',
    1594,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [RaftDecl('--list-row-ink', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:active:scale-none',
    1598,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'aria-disabled=true'],
        3000,
        [RaftDecl('scale', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:active:translate-none',
    1597,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'aria-disabled=true'],
        3000,
        [RaftDecl('translate', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility('aria-disabled:bg-fill-muted', 1584, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-disabled=true'],
      2000,
      [RaftDecl('background-color', _v209)],
    ),
  ]),
  RaftUtility('aria-disabled:bg-none', 1586, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-disabled=true'],
      2000,
      [RaftDecl('background-image', CssKeyword('none'))],
    ),
  ]),
  RaftUtility(
    'aria-disabled:bg-transparent',
    1585,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:border-line-hairline',
    1582,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [
          RaftDecl('border-top-color', _v239),
          RaftDecl('border-right-color', _v239),
          RaftDecl('border-bottom-color', _v239),
          RaftDecl('border-left-color', _v239),
        ],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:border-transparent',
    1583,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [
          RaftDecl('border-top-color', _v11),
          RaftDecl('border-right-color', _v11),
          RaftDecl('border-bottom-color', _v11),
          RaftDecl('border-left-color', _v11),
        ],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:cursor-not-allowed',
    1581,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [RaftDecl('cursor', _v291)],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:hover:no-underline',
    1596,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true', 'hover'],
        3000,
        [RaftDecl('text-decoration-line', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:hover:translate-none',
    1595,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true', 'hover'],
        3000,
        [RaftDecl('translate', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility('aria-disabled:inset-ring-0', 1591, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-disabled=true'],
      2000,
      [RaftDecl('--tw-inset-ring-shadow', _v292), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility('aria-disabled:opacity-100', 1589, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-disabled=true'],
      2000,
      [RaftDecl('opacity', CssNum(100, '%'))],
    ),
  ]),
  RaftUtility('aria-disabled:opacity-40', 1588, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-disabled=true'],
      2000,
      [RaftDecl('opacity', CssNum(40, '%'))],
    ),
  ]),
  RaftUtility('aria-disabled:ring-0', 1590, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-disabled=true'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v18), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'aria-disabled:text-foreground-disabled',
    1587,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'aria-disabled:transform-none',
    1580,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-disabled=true'],
        2000,
        [RaftDecl('transform', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'aria-expanded:bg-fill-frame-medium',
    1599,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-expanded=true'],
        2000,
        [RaftDecl('background-color', _v25)],
      ),
    ],
  ),
  RaftUtility(
    'aria-pressed:active:overlay-sticker-medium',
    1606,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'aria-pressed=true'],
        3000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility('aria-pressed:bg-selected', 1602, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-pressed=true'],
      2000,
      [RaftDecl('background-color', _v293)],
    ),
  ]),
  RaftUtility(
    'aria-pressed:border-sticker-ink',
    1601,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-pressed=true'],
        2000,
        [
          RaftDecl('border-top-color', _v133),
          RaftDecl('border-right-color', _v133),
          RaftDecl('border-bottom-color', _v133),
          RaftDecl('border-left-color', _v133),
        ],
      ),
    ],
  ),
  RaftUtility('aria-pressed:ring-[1.5px]', 1604, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-pressed=true'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v135), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'aria-pressed:ring-sticker-edge',
    1605,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-pressed=true'],
        2000,
        [RaftDecl('--tw-ring-color', _v136)],
      ),
    ],
  ),
  RaftUtility(
    'aria-pressed:text-sticker-ink',
    1603,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-pressed=true'],
        2000,
        [RaftDecl('color', _v133)],
      ),
    ],
  ),
  RaftUtility('aria-pressed:z-raised', 1600, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-pressed=true'],
      2000,
      [RaftDecl('z-index', CssNum(1))],
    ),
  ]),
  RaftUtility(
    'aria-selected:active:bg-info-soft',
    1609,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'aria-selected=true'],
        3000,
        [RaftDecl('background-color', _v294)],
      ),
    ],
  ),
  RaftUtility('aria-selected:bg-info-soft', 1607, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['aria-selected=true'],
      2000,
      [RaftDecl('background-color', _v294)],
    ),
  ]),
  RaftUtility(
    'aria-selected:hover:bg-info-soft',
    1608,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['aria-selected=true', 'hover'],
        3000,
        [RaftDecl('background-color', _v294)],
      ),
    ],
  ),
  RaftUtility('aspect-video', 176, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('aspect-ratio', _v295)]),
  ]),
  RaftUtility('auto-cols-fr', 444, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-auto-columns', _v110)]),
  ]),
  RaftUtility('auto-rows-28', 446, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('grid-auto-rows', CssNum(112, 'px')),
    ]),
  ]),
  RaftUtility('auto-rows-32', 447, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('grid-auto-rows', CssNum(128, 'px')),
    ]),
  ]),
  RaftUtility('auto-rows-[7rem]', 448, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('grid-auto-rows', CssNum(112, 'px')),
    ]),
  ]),
  RaftUtility('auto-rows-[8rem]', 449, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('grid-auto-rows', CssNum(128, 'px')),
    ]),
  ]),
  RaftUtility('auto-rows-min', 450, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-auto-rows', _v296)]),
  ]),
  RaftUtility(
    'basis-(--fit-scroll-basis,0px)',
    403,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('flex-basis', _v297)]),
    ],
  ),
  RaftUtility('basis-0', 404, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-basis', CssNum(0, 'px'))]),
  ]),
  RaftUtility('basis-full', 405, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-basis', CssNum(100, '%'))]),
  ]),
  RaftUtility('before:-inset-1', 1208, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(-4, 'px')),
      RaftDecl('right', CssNum(-4, 'px')),
      RaftDecl('bottom', CssNum(-4, 'px')),
      RaftDecl('left', CssNum(-4, 'px')),
    ]),
  ]),
  RaftUtility('before:-left-px', 1220, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(-1, 'px')),
    ]),
  ]),
  RaftUtility('before:-translate-x-1/2', 1243, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('--tw-translate-x', CssNum(-50, '%')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility('before:-translate-y-1/2', 1244, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('--tw-translate-y', CssNum(-50, '%')),
      RaftDecl('translate', CssSeq([_v78, _v79])),
    ]),
  ]),
  RaftUtility('before:absolute', 1207, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('position', CssKeyword('absolute')),
    ]),
  ]),
  RaftUtility('before:bg-attention', 1257, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v128),
    ]),
  ]),
  RaftUtility('before:bg-danger', 1258, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v206),
    ]),
  ]),
  RaftUtility('before:bg-inactive', 1259, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v298),
    ]),
  ]),
  RaftUtility('before:bg-info', 1260, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v202),
    ]),
  ]),
  RaftUtility('before:bg-line-seam', 1261, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v299),
    ]),
  ]),
  RaftUtility('before:bg-presence-busy', 1262, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v212),
    ]),
  ]),
  RaftUtility('before:bg-success', 1263, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v207),
    ]),
  ]),
  RaftUtility('before:bg-transparent', 1264, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v11),
    ]),
  ]),
  RaftUtility('before:bg-warning', 1265, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('background-color', _v203),
    ]),
  ]),
  RaftUtility('before:block', 1228, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('display', CssKeyword('block')),
    ]),
  ]),
  RaftUtility('before:border-0', 1251, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-bottom-style', _v12),
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-top-width', CssNum(0, 'px')),
      RaftDecl('border-right-width', CssNum(0, 'px')),
      RaftDecl('border-bottom-width', CssNum(0, 'px')),
      RaftDecl('border-left-width', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('before:border-[1.5px]', 1252, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-bottom-style', _v12),
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-top-width', CssNum(1.5, 'px')),
      RaftDecl('border-right-width', CssNum(1.5, 'px')),
      RaftDecl('border-bottom-width', CssNum(1.5, 'px')),
      RaftDecl('border-left-width', CssNum(1.5, 'px')),
    ]),
  ]),
  RaftUtility('before:border-line-hairline', 1254, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-color', _v239),
      RaftDecl('border-right-color', _v239),
      RaftDecl('border-bottom-color', _v239),
      RaftDecl('border-left-color', _v239),
    ]),
  ]),
  RaftUtility('before:border-sticker-ink', 1255, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-color', _v133),
      RaftDecl('border-right-color', _v133),
      RaftDecl('border-bottom-color', _v133),
      RaftDecl('border-left-color', _v133),
    ]),
  ]),
  RaftUtility('before:border-t', 1253, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-top-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('before:border-transparent', 1256, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-color', _v11),
      RaftDecl('border-right-color', _v11),
      RaftDecl('border-bottom-color', _v11),
      RaftDecl('border-left-color', _v11),
    ]),
  ]),
  RaftUtility('before:bottom-3', 1219, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('bottom', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('before:content-[\'\']', 1270, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('--tw-content', CssString('')),
      RaftDecl('content', CssVar('--tw-content')),
    ]),
  ]),
  RaftUtility('before:content-[\'·\']', 1271, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('--tw-content', CssString('·')),
      RaftDecl('content', CssVar('--tw-content')),
    ]),
  ]),
  RaftUtility('before:duration-150', 1268, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('--tw-duration', CssNum(150, 'ms')),
      RaftDecl('transition-duration', CssNum(150, 'ms')),
    ]),
  ]),
  RaftUtility('before:ease-out', 1269, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('--tw-ease', _v116),
      RaftDecl('transition-timing-function', _v116),
    ]),
  ]),
  RaftUtility('before:flex-1', 1241, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('flex', CssNum(1)),
    ]),
  ]),
  RaftUtility('before:h-1', 1231, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('height', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('before:h-9', 1232, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('height', CssNum(36, 'px')),
    ]),
  ]),
  RaftUtility('before:h-[30px]', 1233, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('height', CssNum(30, 'px')),
    ]),
  ]),
  RaftUtility(
    'before:h-[calc(var(--toast-gap)+3px)]',
    1234,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::before', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('height', CssCalc(_v300)),
      ]),
    ],
  ),
  RaftUtility('before:h-full', 1235, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('height', CssNum(100, '%')),
    ]),
  ]),
  RaftUtility('before:hidden', 1229, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('display', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('before:inset-x-0', 1209, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(0, 'px')),
      RaftDecl('right', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('before:inset-y-0', 1210, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(0, 'px')),
      RaftDecl('bottom', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility(
    'before:left-(--cell-inset-x)',
    1221,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::before', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('left', _v140),
      ]),
    ],
  ),
  RaftUtility(
    'before:left-(--list-row-rule-start)',
    1222,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::before', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('left', _v301),
      ]),
    ],
  ),
  RaftUtility('before:left-1/2', 1223, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(50, '%')),
    ]),
  ]),
  RaftUtility('before:left-3', 1224, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('before:left-4', 1225, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('left', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('before:min-w-3', 1240, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('min-width', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('before:pe-1.5', 1266, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('padding-right', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('before:pointer-events-auto', 1205, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('pointer-events', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('before:pointer-events-none', 1206, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('pointer-events', CssKeyword('none')),
    ]),
  ]),
  RaftUtility(
    'before:right-(--cell-inset-end)',
    1216,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::before', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('right', _v302),
      ]),
    ],
  ),
  RaftUtility('before:right-0', 1217, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('right', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('before:right-3', 1218, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('right', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility(
    'before:rounded-(--cell-radius)',
    1246,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::before', [], 1001, [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('border-top-left-radius', CssVar('--cell-radius')),
        RaftDecl('border-top-right-radius', CssVar('--cell-radius')),
        RaftDecl('border-bottom-right-radius', CssVar('--cell-radius')),
        RaftDecl('border-bottom-left-radius', CssVar('--cell-radius')),
      ]),
    ],
  ),
  RaftUtility('before:rounded-[2px]', 1247, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-left-radius', CssNum(2, 'px')),
      RaftDecl('border-top-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('before:rounded-control', 1248, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-left-radius', CssNum(8, 'px')),
      RaftDecl('border-top-right-radius', CssNum(8, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(8, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('before:rounded-full', 1249, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-left-radius', _v303),
      RaftDecl('border-top-right-radius', _v303),
      RaftDecl('border-bottom-right-radius', _v303),
      RaftDecl('border-bottom-left-radius', _v303),
    ]),
  ]),
  RaftUtility('before:rounded-none', 1250, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('border-top-left-radius', CssNum(0)),
      RaftDecl('border-top-right-radius', CssNum(0)),
      RaftDecl('border-bottom-right-radius', CssNum(0)),
      RaftDecl('border-bottom-left-radius', CssNum(0)),
    ]),
  ]),
  RaftUtility('before:shrink-0', 1242, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('flex-shrink', CssNum(0)),
    ]),
  ]),
  RaftUtility('before:size-2.5', 1230, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('width', CssNum(10, 'px')),
      RaftDecl('height', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('before:top-0', 1211, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('before:top-1.5', 1212, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('before:top-1/2', 1213, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(50, '%')),
    ]),
  ]),
  RaftUtility('before:top-3', 1214, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('before:top-full', 1215, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('top', CssNum(100, '%')),
    ]),
  ]),
  RaftUtility('before:transition-colors', 1267, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('transition-property', _v310),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('before:translate-none', 1245, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('translate', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('before:w-1', 1236, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('width', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('before:w-14', 1238, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('width', CssNum(56, 'px')),
    ]),
  ]),
  RaftUtility('before:w-9', 1237, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('width', CssNum(36, 'px')),
    ]),
  ]),
  RaftUtility('before:w-px', 1239, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('before:z-base', 1226, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('z-index', CssNum(0)),
    ]),
  ]),
  RaftUtility('before:z-below', 1227, RaftUtilityStatus.resolved, [
    RaftLayer('::before', [], 1001, [
      RaftDecl('content', CssVar('--tw-content')),
      RaftDecl('z-index', CssNum(-1)),
    ]),
  ]),
  RaftUtility('bg-(--fill-muted)', 571, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v209)]),
  ]),
  RaftUtility('bg-(--meter-indicator)', 572, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v311)]),
  ]),
  RaftUtility('bg-(--mi-row-fill)', 573, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('background-color', CssVar('--mi-row-fill')),
    ]),
  ]),
  RaftUtility('bg-(--progress-indicator)', 574, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v312)]),
  ]),
  RaftUtility('bg-(--progress-track)', 575, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v313)]),
  ]),
  RaftUtility(
    'bg-(--split-action-main-tint,transparent)',
    576,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('background-color', _v314)]),
    ],
  ),
  RaftUtility(
    'bg-(--split-action-menu-tint,transparent)',
    577,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('background-color', _v315)]),
    ],
  ),
  RaftUtility('bg-(--status-color)', 578, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v316)]),
  ]),
  RaftUtility(
    'bg-[linear-gradient(var(--fill-subtle),var(--fill-subtle))]',
    632,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('background-image', _v225)]),
    ],
  ),
  RaftUtility(
    'bg-[linear-gradient(var(--info-soft),var(--info-soft))]',
    633,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('background-image', _v317)]),
    ],
  ),
  RaftUtility(
    'bg-[linear-gradient(var(--mi-row-fill,transparent),var(--mi-row-fill,transparent))]',
    634,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('background-image', _v319)]),
    ],
  ),
  RaftUtility('bg-attention', 579, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v128)]),
  ]),
  RaftUtility('bg-attention-400', 580, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v128)]),
  ]),
  RaftUtility('bg-attention-soft', 581, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v320)]),
  ]),
  RaftUtility('bg-black', 582, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v321)]),
  ]),
  RaftUtility('bg-brand', 583, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v242)]),
  ]),
  RaftUtility('bg-brand-soft', 584, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v260)]),
  ]),
  RaftUtility('bg-clip-padding', 641, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-clip', _v322)]),
  ]),
  RaftUtility('bg-current', 585, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v16)]),
  ]),
  RaftUtility('bg-danger', 586, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v206)]),
  ]),
  RaftUtility('bg-danger-soft', 587, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v323)]),
  ]),
  RaftUtility('bg-fill-frame-medium', 588, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v25)]),
  ]),
  RaftUtility('bg-fill-muted', 589, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v209)]),
  ]),
  RaftUtility('bg-fill-subtle', 590, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v107)]),
  ]),
  RaftUtility('bg-foreground', 591, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v99)]),
  ]),
  RaftUtility('bg-foreground-disabled', 592, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v290)]),
  ]),
  RaftUtility('bg-foreground-on-hud/40', 593, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v256)]),
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v325)]),
  ]),
  RaftUtility('bg-foreground/10', 594, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v99)]),
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v327)]),
  ]),
  RaftUtility('bg-foreground/15', 595, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v99)]),
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v329)]),
  ]),
  RaftUtility('bg-foreground/25', 596, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v99)]),
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v331)]),
  ]),
  RaftUtility('bg-foreground/40', 597, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v99)]),
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v333)]),
  ]),
  RaftUtility('bg-inactive', 598, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v298)]),
  ]),
  RaftUtility('bg-inactive-soft', 599, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v334)]),
  ]),
  RaftUtility('bg-info', 600, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v202)]),
  ]),
  RaftUtility('bg-info-soft', 601, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v294)]),
  ]),
  RaftUtility('bg-layer-backdrop', 602, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v335)]),
  ]),
  RaftUtility('bg-layer-backdrop-nested', 603, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v336)]),
  ]),
  RaftUtility('bg-layer-canvas', 604, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v337)]),
  ]),
  RaftUtility('bg-layer-card', 605, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v338)]),
  ]),
  RaftUtility('bg-layer-code', 606, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v339)]),
  ]),
  RaftUtility('bg-layer-frame', 607, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v340)]),
  ]),
  RaftUtility('bg-layer-hud', 608, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v341)]),
  ]),
  RaftUtility('bg-layer-popover', 609, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v342)]),
  ]),
  RaftUtility('bg-layer-sidebar', 610, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v343)]),
  ]),
  RaftUtility('bg-layer-veil', 611, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v344)]),
  ]),
  RaftUtility('bg-line-hairline', 612, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v239)]),
  ]),
  RaftUtility('bg-linear-to-t', 630, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-gradient-position', _v345),
      RaftDecl('background-image', _v347),
    ]),
    RaftLayer('self', [], 1000, [RaftDecl('--tw-gradient-position', _v348)]),
  ]),
  RaftUtility('bg-palette-lavender', 613, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v349)]),
  ]),
  RaftUtility('bg-presence-busy', 614, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v212)]),
  ]),
  RaftUtility('bg-presence-busy-soft', 615, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v350)]),
  ]),
  RaftUtility('bg-presence-online', 616, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v351)]),
  ]),
  RaftUtility('bg-sticker-ink', 617, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v133)]),
  ]),
  RaftUtility('bg-sticker-paper', 618, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v352)]),
  ]),
  RaftUtility('bg-success', 619, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v207)]),
  ]),
  RaftUtility('bg-success-soft', 620, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v353)]),
  ]),
  RaftUtility('bg-task-status-closed-soft', 621, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v354)]),
  ]),
  RaftUtility('bg-task-status-done-soft', 622, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v355)]),
  ]),
  RaftUtility(
    'bg-task-status-in-progress-soft',
    623,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('background-color', _v356)]),
    ],
  ),
  RaftUtility(
    'bg-task-status-in-review-soft',
    624,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('background-color', _v357)]),
    ],
  ),
  RaftUtility('bg-task-status-todo-soft', 625, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v358)]),
  ]),
  RaftUtility('bg-transparent', 626, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v11)]),
  ]),
  RaftUtility('bg-warning', 627, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v203)]),
  ]),
  RaftUtility('bg-warning-soft', 628, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v359)]),
  ]),
  RaftUtility('bg-you', 629, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('background-color', _v360)]),
  ]),
  RaftUtility('block', 166, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', CssKeyword('block'))]),
  ]),
  RaftUtility('blur-0', -1, RaftUtilityStatus.noCss, []),
  RaftUtility('border', 545, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-bottom-style', _v12),
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-top-width', CssNum(1, 'px')),
      RaftDecl('border-right-width', CssNum(1, 'px')),
      RaftDecl('border-bottom-width', CssNum(1, 'px')),
      RaftDecl('border-left-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('border-0', 546, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-bottom-style', _v12),
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-top-width', CssNum(0, 'px')),
      RaftDecl('border-right-width', CssNum(0, 'px')),
      RaftDecl('border-bottom-width', CssNum(0, 'px')),
      RaftDecl('border-left-width', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('border-[1.5px]', 547, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-bottom-style', _v12),
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-top-width', CssNum(1.5, 'px')),
      RaftDecl('border-right-width', CssNum(1.5, 'px')),
      RaftDecl('border-bottom-width', CssNum(1.5, 'px')),
      RaftDecl('border-left-width', CssNum(1.5, 'px')),
    ]),
  ]),
  RaftUtility('border-b', 555, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-bottom-style', _v12),
      RaftDecl('border-bottom-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('border-collapse', 407, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-collapse', CssKeyword('collapse')),
    ]),
  ]),
  RaftUtility('border-danger-strong', 559, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v361),
      RaftDecl('border-right-color', _v361),
      RaftDecl('border-bottom-color', _v361),
      RaftDecl('border-left-color', _v361),
    ]),
  ]),
  RaftUtility('border-dashed', 558, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-border-style', CssKeyword('dashed')),
      RaftDecl('border-top-style', CssKeyword('dashed')),
      RaftDecl('border-right-style', CssKeyword('dashed')),
      RaftDecl('border-bottom-style', CssKeyword('dashed')),
      RaftDecl('border-left-style', CssKeyword('dashed')),
    ]),
  ]),
  RaftUtility('border-e-0', 550, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-right-width', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('border-foreground', 560, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v99),
      RaftDecl('border-right-color', _v99),
      RaftDecl('border-bottom-color', _v99),
      RaftDecl('border-left-color', _v99),
    ]),
  ]),
  RaftUtility('border-foreground-disabled', 561, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v290),
      RaftDecl('border-right-color', _v290),
      RaftDecl('border-bottom-color', _v290),
      RaftDecl('border-left-color', _v290),
    ]),
  ]),
  RaftUtility('border-foreground/40', 562, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v99),
      RaftDecl('border-right-color', _v99),
      RaftDecl('border-bottom-color', _v99),
      RaftDecl('border-left-color', _v99),
    ]),
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v333),
      RaftDecl('border-right-color', _v333),
      RaftDecl('border-bottom-color', _v333),
      RaftDecl('border-left-color', _v333),
    ]),
  ]),
  RaftUtility('border-l', 556, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-left-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('border-l-2', 557, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-left-width', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('border-line-field', 563, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v362),
      RaftDecl('border-right-color', _v362),
      RaftDecl('border-bottom-color', _v362),
      RaftDecl('border-left-color', _v362),
    ]),
  ]),
  RaftUtility('border-line-hairline', 564, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v239),
      RaftDecl('border-right-color', _v239),
      RaftDecl('border-bottom-color', _v239),
      RaftDecl('border-left-color', _v239),
    ]),
  ]),
  RaftUtility('border-line-seam', 565, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v299),
      RaftDecl('border-right-color', _v299),
      RaftDecl('border-bottom-color', _v299),
      RaftDecl('border-left-color', _v299),
    ]),
  ]),
  RaftUtility('border-line-strong', 566, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v363),
      RaftDecl('border-right-color', _v363),
      RaftDecl('border-bottom-color', _v363),
      RaftDecl('border-left-color', _v363),
    ]),
  ]),
  RaftUtility('border-r', 554, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-right-style', _v12),
      RaftDecl('border-right-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('border-s-0', 549, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-left-style', _v12),
      RaftDecl('border-left-width', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('border-sticker-ink', 567, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v133),
      RaftDecl('border-right-color', _v133),
      RaftDecl('border-bottom-color', _v133),
      RaftDecl('border-left-color', _v133),
    ]),
  ]),
  RaftUtility('border-sticker-paper/40', 568, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v352),
      RaftDecl('border-right-color', _v352),
      RaftDecl('border-bottom-color', _v352),
      RaftDecl('border-left-color', _v352),
    ]),
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v365),
      RaftDecl('border-right-color', _v365),
      RaftDecl('border-bottom-color', _v365),
      RaftDecl('border-left-color', _v365),
    ]),
  ]),
  RaftUtility('border-t', 551, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-top-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility(
    'border-t-(length:--spacing-timeline-turn)',
    552,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('border-top-style', _v12),
        RaftDecl('border-top-width', CssCalc(_v369)),
      ]),
    ],
  ),
  RaftUtility('border-t-0', 553, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-style', _v12),
      RaftDecl('border-top-width', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('border-transparent', 569, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-color', _v11),
      RaftDecl('border-right-color', _v11),
      RaftDecl('border-bottom-color', _v11),
      RaftDecl('border-left-color', _v11),
    ]),
  ]),
  RaftUtility('bottom-(--drawer-inset)', 51, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', _v151)]),
  ]),
  RaftUtility('bottom-0', 52, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(0, 'px'))]),
  ]),
  RaftUtility('bottom-0.5', 53, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(2, 'px'))]),
  ]),
  RaftUtility('bottom-1.5', 54, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(6, 'px'))]),
  ]),
  RaftUtility('bottom-20', 56, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(80, 'px'))]),
  ]),
  RaftUtility('bottom-4', 55, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(16, 'px'))]),
  ]),
  RaftUtility('bottom-[-3px]', 57, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('bottom', CssNum(-3, 'px'))]),
  ]),
  RaftUtility(
    'bottom-[calc(--spacing(3)+var(--message-list-bottom-inset,0px))]',
    58,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('bottom', CssCalc(_v371))]),
    ],
  ),
  RaftUtility(
    'bottom-[calc(max(var(--toast-viewport-bottom,0px),env(safe-area-inset-bottom))+1rem)]',
    59,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('bottom', CssCalc(_v375))]),
    ],
  ),
  RaftUtility(
    'bottom-[calc(var(--control-embedded-inset)-1px)]',
    60,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('bottom', CssCalc(_v376))]),
    ],
  ),
  RaftUtility('box-border', 158, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('box-sizing', _v377)]),
  ]),
  RaftUtility('box-decoration-clone', 640, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('-webkit-box-decoration-break', CssKeyword('clone')),
      RaftDecl('box-decoration-break', CssKeyword('clone')),
    ]),
  ]),
  RaftUtility('break-all', 853, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('word-break', CssKeyword('break-all')),
    ]),
  ]),
  RaftUtility('caption-bottom', 406, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('caption-side', CssKeyword('bottom')),
    ]),
  ]),
  RaftUtility('clear-end', 103, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('clear', _v378)]),
  ]),
  RaftUtility('col-[-2/-1]', 86, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-column', _v379)]),
  ]),
  RaftUtility(
    'col-end-(--banner-action-end,-1)',
    96,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-column-end', _v380)]),
    ],
  ),
  RaftUtility(
    'col-end-(--inbox-item-content-end)',
    97,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-column-end', _v381)]),
    ],
  ),
  RaftUtility('col-span-2', 87, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-column', _v382)]),
  ]),
  RaftUtility('col-span-full', 88, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-column', _v112)]),
  ]),
  RaftUtility(
    'col-start-(--banner-text-col,1)',
    90,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-column-start', _v85)]),
    ],
  ),
  RaftUtility('col-start-(--card-text-col,1)', 91, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-column-start', _v383)]),
  ]),
  RaftUtility(
    'col-start-(--card-trailing-col,2)',
    92,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-column-start', _v384)]),
    ],
  ),
  RaftUtility('col-start-1', 93, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-column-start', CssNum(1))]),
  ]),
  RaftUtility('col-start-2', 94, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-column-start', CssNum(2))]),
  ]),
  RaftUtility(
    'col-start-[calc(var(--banner-text-col,1)+1)]',
    95,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('grid-column-start', CssCalc(_v86)),
      ]),
    ],
  ),
  RaftUtility('content-start', 469, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('align-content', _v53)]),
  ]),
  RaftUtility('contents', 167, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', CssKeyword('contents'))]),
  ]),
  RaftUtility('cursor-default', 427, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('cursor', CssKeyword('default'))]),
  ]),
  RaftUtility('cursor-ew-resize', 428, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('cursor', CssKeyword('ew-resize'))]),
  ]),
  RaftUtility('cursor-grab', 429, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('cursor', CssKeyword('grab'))]),
  ]),
  RaftUtility('cursor-not-allowed', 430, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('cursor', _v291)]),
  ]),
  RaftUtility('cursor-pointer', 431, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('cursor', CssKeyword('pointer'))]),
  ]),
  RaftUtility('cursor-wait', 432, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('cursor', CssKeyword('wait'))]),
  ]),
  RaftUtility(
    'dark:[&_pre_span]:text-(--shiki-dark,currentColor)',
    2469,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& pre span', ['dark'], 1002, [RaftDecl('color', _v385)]),
    ],
  ),
  RaftUtility(
    'dark:[--badge-ring:var(--badge-ring-dark)]',
    2248,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['dark'], 1000, [RaftDecl('--badge-ring', _v386)]),
    ],
  ),
  RaftUtility(
    'dark:shadow-[0_0_0_3px_var(--mi-row-fill,transparent),0_0_0_3px_var(--layer-canvas)]',
    2247,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['dark'],
        1000,
        [
          RaftDecl('--tw-shadow', CssList([_v388, _v390])),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[active=true]:before:bg-fill-cell-selected',
    1824,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-active=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v391),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[busy=true]:cursor-wait',
    1826,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-busy=true'],
        2000,
        [RaftDecl('cursor', CssKeyword('wait'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[busy=true]:disabled:opacity-100',
    1828,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-busy=true', 'disabled'],
        3000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[busy=true]:opacity-dimmed',
    1827,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-busy=true'], 2000, [RaftDecl('opacity', _v392)]),
    ],
  ),
  RaftUtility(
    'data-[busy=true]:pointer-events-none',
    1825,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-busy=true'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[direction=down]:bottom-0',
    1829,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-direction=down'],
        2000,
        [RaftDecl('bottom', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility('data-[direction=up]:top-0', 1830, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-direction=up'],
      2000,
      [RaftDecl('top', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility(
    'data-[disabled=true]:bg-fill-muted',
    1835,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true'],
        2000,
        [RaftDecl('background-color', _v209)],
      ),
    ],
  ),
  RaftUtility(
    'data-[disabled=true]:cursor-default',
    1833,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true'],
        2000,
        [RaftDecl('cursor', CssKeyword('default'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[disabled=true]:hover:bg-transparent',
    1838,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true', 'hover'],
        3000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    'data-[disabled=true]:opacity-100',
    1837,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[disabled=true]:pointer-events-none',
    1831,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[disabled=true]:text-foreground-disabled',
    1836,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true'],
        2000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'data-[disabled=true]:touch-auto',
    1834,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true'],
        2000,
        [RaftDecl('touch-action', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[disabled=true]:transform-none',
    1832,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled=true'],
        2000,
        [RaftDecl('transform', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[dragging-source=true]:cursor-grabbing',
    1839,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dragging-source=true'],
        2000,
        [RaftDecl('cursor', CssKeyword('grabbing'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[dragging=true]:will-change-transform',
    1841,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dragging=true'],
        2000,
        [RaftDecl('will-change', CssKeyword('transform'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[dragging=true]:z-raised',
    1840,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dragging=true'],
        2000,
        [RaftDecl('z-index', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'data-[drop-collapsed=true]:data-[drop-state=allowed]:[outline:1.5px_dashed_var(--line-strong)]',
    1843,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-drop-collapsed=true', 'data-drop-state=allowed'],
        3000,
        [
          RaftDecl('outline-width', CssNum(1.5, 'px')),
          RaftDecl('outline-style', CssKeyword('dashed')),
          RaftDecl('outline-color', _v363),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[drop-collapsed=true]:data-[drop-state=allowed]:outline-offset-4',
    1844,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-drop-collapsed=true', 'data-drop-state=allowed'],
        3000,
        [RaftDecl('outline-offset', CssNum(4, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[drop-state=allowed]:block',
    1842,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-drop-state=allowed'],
        2000,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[emphasis=strong]:font-bold',
    1845,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-emphasis=strong'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(700)),
          RaftDecl('font-weight', CssNum(700)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[exit=finish]:duration-150',
    1847,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-exit=finish'],
        2000,
        [
          RaftDecl('--tw-duration', CssNum(150, 'ms')),
          RaftDecl('transition-duration', CssNum(150, 'ms')),
        ],
      ),
    ],
  ),
  RaftUtility('data-[exit=finish]:ease-out', 1848, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-exit=finish'],
      2000,
      [
        RaftDecl('--tw-ease', _v116),
        RaftDecl('transition-timing-function', _v116),
      ],
    ),
  ]),
  RaftUtility('data-[exit=finish]:scale-0', 1846, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-exit=finish'],
      2000,
      [
        RaftDecl('--tw-scale-x', CssNum(0, '%')),
        RaftDecl('--tw-scale-y', CssNum(0, '%')),
        RaftDecl('--tw-scale-z', CssNum(0, '%')),
        RaftDecl('scale', _v393),
      ],
    ),
  ]),
  RaftUtility(
    'data-[fit=contain]:object-contain',
    1849,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit=contain'],
        2000,
        [RaftDecl('object-fit', CssKeyword('contain'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[fit=cover]:object-cover',
    1850,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit=cover'],
        2000,
        [RaftDecl('object-fit', CssKeyword('cover'))],
      ),
    ],
  ),
  RaftUtility('data-[glyph=icon]:px-0', 1851, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-glyph=icon'],
      2000,
      [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-[highlighted=true]:bg-brand-soft',
    1852,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-highlighted=true'],
        2000,
        [RaftDecl('background-color', _v260)],
      ),
    ],
  ),
  RaftUtility(
    'data-[icon-kind=avatar]:bg-transparent',
    1855,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-icon-kind=avatar'],
        2000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    'data-[icon-kind=avatar]:border-transparent',
    1854,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-icon-kind=avatar'],
        2000,
        [
          RaftDecl('border-top-color', _v11),
          RaftDecl('border-right-color', _v11),
          RaftDecl('border-bottom-color', _v11),
          RaftDecl('border-left-color', _v11),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[icon-kind=avatar]:size-auto',
    1853,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-icon-kind=avatar'],
        2000,
        [
          RaftDecl('width', CssKeyword('auto')),
          RaftDecl('height', CssKeyword('auto')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[indeterminate]:inset-y-0',
    1856,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-indeterminate'],
        2000,
        [RaftDecl('top', CssNum(0, 'px')), RaftDecl('bottom', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[interactive=true]:active:overlay-medium',
    1859,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-interactive=true'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'data-[interactive=true]:cursor-pointer',
    1857,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-interactive=true'],
        2000,
        [RaftDecl('cursor', CssKeyword('pointer'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[interactive=true]:hover:overlay-subtle',
    1858,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-interactive=true', 'hover'],
        3000,
        [RaftDecl('background-image', _v225)],
      ),
    ],
  ),
  RaftUtility(
    'data-[layout=grid]:grid-cols-3',
    1861,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-layout=grid'],
        2000,
        [RaftDecl('grid-template-columns', _v394)],
      ),
    ],
  ),
  RaftUtility(
    'data-[layout=grid]:grid-flow-row',
    1860,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-layout=grid'],
        2000,
        [RaftDecl('grid-auto-flow', CssKeyword('row'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[loading=true]:cursor-wait',
    1863,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-loading=true'],
        2000,
        [RaftDecl('cursor', CssKeyword('wait'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[loading=true]:invisible',
    1862,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-loading=true'],
        2000,
        [RaftDecl('visibility', CssKeyword('hidden'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[loading=true]:opacity-100',
    1864,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-loading=true'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:-mb-3',
    1866,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal'],
        2000,
        [RaftDecl('margin-bottom', CssNum(-12, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:before:-top-px',
    1872,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-orientation=horizontal'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:before:h-px',
    1874,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-orientation=horizontal'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('height', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:before:left-0',
    1873,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-orientation=horizontal'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:before:w-full',
    1875,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-orientation=horizontal'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('width', CssNum(100, '%')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:cursor-ns-resize',
    1869,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal'],
        2000,
        [RaftDecl('cursor', CssKeyword('ns-resize'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:flex-row',
    1870,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal'],
        2000,
        [RaftDecl('flex-direction', CssKeyword('row'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:flex-wrap',
    1871,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal'],
        2000,
        [RaftDecl('flex-wrap', CssKeyword('wrap'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:focus-visible:keyboard:before:h-0.5',
    2405,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'data-orientation=horizontal',
          'focus-visible',
          'not:in:root+data-input-modality=pointer',
        ],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('height', CssNum(2, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:h-3',
    1867,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal'],
        2000,
        [RaftDecl('height', CssNum(12, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:mr-0',
    1865,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal'],
        2000,
        [RaftDecl('margin-right', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=horizontal]:w-full',
    1868,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal'],
        2000,
        [RaftDecl('width', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=vertical]:flex-col',
    1876,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=vertical'],
        2000,
        [RaftDecl('flex-direction', CssKeyword('column'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[orientation=vertical]:items-stretch',
    1877,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=vertical'],
        2000,
        [RaftDecl('align-items', CssKeyword('stretch'))],
      ),
    ],
  ),
  RaftUtility('data-[panel-open]:mb-2', 1878, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-panel-open'],
      2000,
      [RaftDecl('margin-bottom', CssNum(8, 'px'))],
    ),
  ]),
  RaftUtility(
    'data-[reorderable=true]:cursor-pointer',
    1879,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-reorderable=true'],
        2000,
        [RaftDecl('cursor', CssKeyword('pointer'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:[&_svg]:text-sticker-ink',
    2514,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& svg',
        ['data-selected=true'],
        2001,
        [RaftDecl('color', _v133)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:active:before:overlay-sticker-medium',
    1895,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['active', 'data-selected=true'],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-image', _v262),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:active:bg-info-soft',
    1894,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-selected=true'],
        3000,
        [RaftDecl('background-color', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:before:bg-brand-soft',
    1889,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-selected=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v260),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:before:bg-selected',
    1890,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-selected=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v293),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:before:border-sticker-ink',
    1888,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-selected=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('border-top-color', _v133),
          RaftDecl('border-right-color', _v133),
          RaftDecl('border-bottom-color', _v133),
          RaftDecl('border-left-color', _v133),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:before:ring-[1.5px]',
    1891,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-selected=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-ring-shadow', _v135),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:before:ring-sticker-edge',
    1892,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-selected=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-ring-color', _v136),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:bg-info-soft',
    1881,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [RaftDecl('background-color', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:bg-layer-frame-active',
    1882,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [RaftDecl('background-color', _v27)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:border-line-frame-active',
    1880,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [
          RaftDecl('border-top-color', _v28),
          RaftDecl('border-right-color', _v28),
          RaftDecl('border-bottom-color', _v28),
          RaftDecl('border-left-color', _v28),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:font-bold',
    1883,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(700)),
          RaftDecl('font-weight', CssNum(700)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:hover:bg-info-soft',
    1893,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true', 'hover'],
        3000,
        [RaftDecl('background-color', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:ring-[1.5px]',
    1886,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [RaftDecl('--tw-ring-shadow', _v135), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:ring-sticker-edge',
    1887,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [RaftDecl('--tw-ring-color', _v136)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:text-foreground',
    1884,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [RaftDecl('color', _v99)],
      ),
    ],
  ),
  RaftUtility(
    'data-[selected=true]:text-foreground-on-frame-active',
    1885,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-selected=true'],
        2000,
        [RaftDecl('color', _v29)],
      ),
    ],
  ),
  RaftUtility(
    'data-[separator=active]:before:bg-foreground-muted',
    1896,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-separator=active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v100),
        ],
      ),
    ],
  ),
  RaftUtility('data-[side=bottom]:-top-1', 1897, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=bottom'],
      2000,
      [RaftDecl('top', CssNum(-4, 'px'))],
    ),
  ]),
  RaftUtility('data-[side=bottom]:border-l', 1901, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=bottom'],
      2000,
      [
        RaftDecl('border-left-style', _v12),
        RaftDecl('border-left-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-[side=bottom]:border-t', 1900, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=bottom'],
      2000,
      [
        RaftDecl('border-top-style', _v12),
        RaftDecl('border-top-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-[side=bottom]:rotate-180',
    1899,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=bottom'],
        2000,
        [RaftDecl('rotate', CssNum(180, 'deg'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=bottom]:top-[-5px]',
    1898,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=bottom'],
        2000,
        [RaftDecl('top', CssNum(-5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:data-[dir=ltr]:-left-1',
    1905,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=ltr', 'data-side=inline-end'],
        3000,
        [RaftDecl('left', CssNum(-4, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:data-[dir=ltr]:border-b',
    1906,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=ltr', 'data-side=inline-end'],
        3000,
        [
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-bottom-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:data-[dir=ltr]:border-l',
    1907,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=ltr', 'data-side=inline-end'],
        3000,
        [
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-left-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:data-[dir=rtl]:-right-1',
    1908,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=rtl', 'data-side=inline-end'],
        3000,
        [RaftDecl('right', CssNum(-4, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:data-[dir=rtl]:border-r',
    1910,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=rtl', 'data-side=inline-end'],
        3000,
        [
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-right-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:data-[dir=rtl]:border-t',
    1909,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=rtl', 'data-side=inline-end'],
        3000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-top-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:left-[-7px]',
    1902,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=inline-end'],
        2000,
        [RaftDecl('left', CssNum(-7, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:left-[-8px]',
    1903,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=inline-end'],
        2000,
        [RaftDecl('left', CssNum(-8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-end]:rotate-90',
    1904,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=inline-end'],
        2000,
        [RaftDecl('rotate', CssNum(90, 'deg'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:-rotate-90',
    1913,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=inline-start'],
        2000,
        [RaftDecl('rotate', CssNum(-90, 'deg'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:data-[dir=ltr]:-right-1',
    1914,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=ltr', 'data-side=inline-start'],
        3000,
        [RaftDecl('right', CssNum(-4, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:data-[dir=ltr]:border-r',
    1916,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=ltr', 'data-side=inline-start'],
        3000,
        [
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-right-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:data-[dir=ltr]:border-t',
    1915,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=ltr', 'data-side=inline-start'],
        3000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-top-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:data-[dir=rtl]:-left-1',
    1917,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=rtl', 'data-side=inline-start'],
        3000,
        [RaftDecl('left', CssNum(-4, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:data-[dir=rtl]:border-b',
    1918,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=rtl', 'data-side=inline-start'],
        3000,
        [
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-bottom-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:data-[dir=rtl]:border-l',
    1919,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-dir=rtl', 'data-side=inline-start'],
        3000,
        [
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-left-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:right-[-7px]',
    1911,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=inline-start'],
        2000,
        [RaftDecl('right', CssNum(-7, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=inline-start]:right-[-8px]',
    1912,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=inline-start'],
        2000,
        [RaftDecl('right', CssNum(-8, 'px'))],
      ),
    ],
  ),
  RaftUtility('data-[side=left]:-right-1', 1920, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=left'],
      2000,
      [RaftDecl('right', CssNum(-4, 'px'))],
    ),
  ]),
  RaftUtility('data-[side=left]:-rotate-90', 1923, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=left'],
      2000,
      [RaftDecl('rotate', CssNum(-90, 'deg'))],
    ),
  ]),
  RaftUtility('data-[side=left]:border-r', 1925, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=left'],
      2000,
      [
        RaftDecl('border-right-style', _v12),
        RaftDecl('border-right-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-[side=left]:border-t', 1924, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=left'],
      2000,
      [
        RaftDecl('border-top-style', _v12),
        RaftDecl('border-top-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-[side=left]:right-[-7px]',
    1921,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=left'],
        2000,
        [RaftDecl('right', CssNum(-7, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=left]:right-[-8px]',
    1922,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=left'],
        2000,
        [RaftDecl('right', CssNum(-8, 'px'))],
      ),
    ],
  ),
  RaftUtility('data-[side=right]:-left-1', 1926, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=right'],
      2000,
      [RaftDecl('left', CssNum(-4, 'px'))],
    ),
  ]),
  RaftUtility('data-[side=right]:border-b', 1930, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=right'],
      2000,
      [
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-bottom-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-[side=right]:border-l', 1931, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=right'],
      2000,
      [
        RaftDecl('border-left-style', _v12),
        RaftDecl('border-left-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-[side=right]:left-[-7px]',
    1927,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=right'],
        2000,
        [RaftDecl('left', CssNum(-7, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[side=right]:left-[-8px]',
    1928,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=right'],
        2000,
        [RaftDecl('left', CssNum(-8, 'px'))],
      ),
    ],
  ),
  RaftUtility('data-[side=right]:rotate-90', 1929, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=right'],
      2000,
      [RaftDecl('rotate', CssNum(90, 'deg'))],
    ),
  ]),
  RaftUtility('data-[side=top]:-bottom-1', 1932, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=top'],
      2000,
      [RaftDecl('bottom', CssNum(-4, 'px'))],
    ),
  ]),
  RaftUtility('data-[side=top]:border-b', 1935, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=top'],
      2000,
      [
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-bottom-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-[side=top]:border-r', 1934, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-side=top'],
      2000,
      [
        RaftDecl('border-right-style', _v12),
        RaftDecl('border-right-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-[side=top]:bottom-[-5px]',
    1933,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-side=top'],
        2000,
        [RaftDecl('bottom', CssNum(-5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[size=lg]:rounded-(--control-radius)',
    1936,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-size=lg'],
        2000,
        [
          RaftDecl('border-top-left-radius', _v395),
          RaftDecl('border-top-right-radius', _v395),
          RaftDecl('border-bottom-right-radius', _v395),
          RaftDecl('border-bottom-left-radius', _v395),
        ],
      ),
      RaftLayer(
        'self',
        ['data-size=lg', 'pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('border-top-left-radius', CssNum(8, 'px')),
          RaftDecl('border-top-right-radius', CssNum(8, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(8, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(8, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[slot=sidebar-item-count]:px-1.5',
    2060,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-slot=sidebar-item-count'],
        2000,
        [
          RaftDecl('padding-left', CssNum(6, 'px')),
          RaftDecl('padding-right', CssNum(6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[sorting=true]:overflow-x-hidden',
    2087,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-sorting=true'],
        2000,
        [RaftDecl('overflow-x', CssKeyword('hidden'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[sorting=true]:overflow-y-hidden',
    2088,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-sorting=true'],
        2000,
        [RaftDecl('overflow-y', CssKeyword('hidden'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=copied]:**:data-[icon=check]:opacity-100',
    2090,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="check"]',
        ['data-state=copied'],
        3000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=copied]:**:data-[icon=check]:scale-100',
    2089,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="check"]',
        ['data-state=copied'],
        3000,
        [
          RaftDecl('--tw-scale-x', CssNum(100, '%')),
          RaftDecl('--tw-scale-y', CssNum(100, '%')),
          RaftDecl('--tw-scale-z', CssNum(100, '%')),
          RaftDecl('scale', _v393),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=copied]:**:data-[icon=copy]:blur-[1px]',
    2093,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="copy"]',
        ['data-state=copied'],
        3000,
        [RaftDecl('--tw-blur', _v396), RaftDecl('filter', _v406)],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=copied]:**:data-[icon=copy]:opacity-0',
    2092,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="copy"]',
        ['data-state=copied'],
        3000,
        [RaftDecl('opacity', CssNum(0, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=copied]:**:data-[icon=copy]:scale-[0.72]',
    2091,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="copy"]',
        ['data-state=copied'],
        3000,
        [RaftDecl('scale', CssNum(0.72))],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=copied]:[&_[data-icon=check]]:blur-0',
    -1,
    RaftUtilityStatus.noCss,
    [],
  ),
  RaftUtility(
    'data-[state=idle]:**:data-[icon=check]:blur-[1px]',
    2097,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="check"]',
        ['data-state=idle'],
        3000,
        [RaftDecl('--tw-blur', _v396), RaftDecl('filter', _v406)],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=idle]:**:data-[icon=check]:opacity-0',
    2096,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="check"]',
        ['data-state=idle'],
        3000,
        [RaftDecl('opacity', CssNum(0, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=idle]:**:data-[icon=check]:scale-[0.72]',
    2095,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="check"]',
        ['data-state=idle'],
        3000,
        [RaftDecl('scale', CssNum(0.72))],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=idle]:**:data-[icon=copy]:opacity-100',
    2099,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="copy"]',
        ['data-state=idle'],
        3000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=idle]:**:data-[icon=copy]:scale-100',
    2098,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-icon="copy"]',
        ['data-state=idle'],
        3000,
        [
          RaftDecl('--tw-scale-x', CssNum(100, '%')),
          RaftDecl('--tw-scale-y', CssNum(100, '%')),
          RaftDecl('--tw-scale-z', CssNum(100, '%')),
          RaftDecl('scale', _v393),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[state=idle]:[&_[data-icon=copy]]:blur-0',
    -1,
    RaftUtilityStatus.noCss,
    [],
  ),
  RaftUtility('data-[state=idle]:opacity-0', 2094, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-state=idle'],
      2000,
      [RaftDecl('opacity', CssNum(0, '%'))],
    ),
  ]),
  RaftUtility(
    'data-[state=pulling]:transition-none',
    2100,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-state=pulling'],
        2000,
        [RaftDecl('transition-property', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-[variant=block]:bg-fill-muted',
    2114,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-variant=block'],
        2000,
        [RaftDecl('background-color', _v209)],
      ),
    ],
  ),
  RaftUtility(
    'data-[variant=block]:rounded-sticker',
    2113,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-variant=block'],
        2000,
        [
          RaftDecl('border-top-left-radius', CssNum(4, 'px')),
          RaftDecl('border-top-right-radius', CssNum(4, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(4, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(4, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-[variant=line]:bg-fill-muted',
    2119,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-variant=line'],
        2000,
        [RaftDecl('background-color', _v209)],
      ),
    ],
  ),
  RaftUtility(
    'data-[variant=line]:rounded-sticker',
    2118,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-variant=line'],
        2000,
        [
          RaftDecl('border-top-left-radius', CssNum(4, 'px')),
          RaftDecl('border-top-right-radius', CssNum(4, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(4, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(4, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('data-[x=left]:left-0', 2120, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-x=left'],
      2000,
      [RaftDecl('left', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('data-[x=right]:right-0', 2121, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-x=right'],
      2000,
      [RaftDecl('right', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('data-[y=bottom]:bottom-0', 2122, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-y=bottom'],
      2000,
      [RaftDecl('bottom', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('data-[y=top]:top-0', 2123, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['data-y=top'], 2000, [RaftDecl('top', CssNum(0, 'px'))]),
  ]),
  RaftUtility(
    'data-active:active:before:overlay-sticker-medium',
    1637,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['active', 'data-active'],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-image', _v262),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:active:overlay-sticker-medium',
    1636,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-active'],
        3000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility(
    'data-active:before:bg-selected',
    1631,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v293),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:before:inset-ring-[1.5px]',
    1633,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-shadow', _v132),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:before:inset-ring-sticker-ink',
    1635,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-color', _v133),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:before:ring-[1.5px]',
    1632,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-ring-shadow', _v135),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:before:ring-sticker-edge',
    1634,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-active'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-ring-color', _v136),
        ],
      ),
    ],
  ),
  RaftUtility('data-active:bg-brand-soft', 1616, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [RaftDecl('background-color', _v260)],
    ),
  ]),
  RaftUtility('data-active:bg-selected', 1617, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [RaftDecl('background-color', _v293)],
    ),
  ]),
  RaftUtility('data-active:border-[1.5px]', 1612, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [
        RaftDecl('border-top-style', _v12),
        RaftDecl('border-right-style', _v12),
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-left-style', _v12),
        RaftDecl('border-top-width', CssNum(1.5, 'px')),
        RaftDecl('border-right-width', CssNum(1.5, 'px')),
        RaftDecl('border-bottom-width', CssNum(1.5, 'px')),
        RaftDecl('border-left-width', CssNum(1.5, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-active:border-line-strong',
    1613,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [
          RaftDecl('border-top-color', _v363),
          RaftDecl('border-right-color', _v363),
          RaftDecl('border-bottom-color', _v363),
          RaftDecl('border-left-color', _v363),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:border-sticker-ink',
    1614,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [
          RaftDecl('border-top-color', _v133),
          RaftDecl('border-right-color', _v133),
          RaftDecl('border-bottom-color', _v133),
          RaftDecl('border-left-color', _v133),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:border-sticker-paper',
    1615,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [
          RaftDecl('border-top-color', _v352),
          RaftDecl('border-right-color', _v352),
          RaftDecl('border-bottom-color', _v352),
          RaftDecl('border-left-color', _v352),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-active:focus-visible:keyboard:before:shadow-[inset_0_0_0_3.5px_var(--foreground)]',
    2404,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'data-active',
          'focus-visible',
          'not:in:root+data-input-modality=pointer',
        ],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-shadow', _v408),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility('data-active:font-bold', 1621, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [
        RaftDecl('--tw-font-weight', CssNum(700)),
        RaftDecl('font-weight', CssNum(700)),
      ],
    ),
  ]),
  RaftUtility('data-active:p-[11.5px]', 1618, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [
        RaftDecl('padding-top', CssNum(11.5, 'px')),
        RaftDecl('padding-right', CssNum(11.5, 'px')),
        RaftDecl('padding-bottom', CssNum(11.5, 'px')),
        RaftDecl('padding-left', CssNum(11.5, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-active:pe-[5.5px]', 1620, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [RaftDecl('padding-right', CssNum(5.5, 'px'))],
    ),
  ]),
  RaftUtility('data-active:ps-[2.5px]', 1619, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [RaftDecl('padding-left', CssNum(2.5, 'px'))],
    ),
  ]),
  RaftUtility('data-active:ring-[1.5px]', 1629, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v135), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'data-active:ring-sticker-edge',
    1630,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [RaftDecl('--tw-ring-color', _v136)],
      ),
    ],
  ),
  RaftUtility(
    'data-active:shadow-[inset_-2px_0_0_var(--foreground)]',
    1624,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [RaftDecl('--tw-shadow', _v409), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'data-active:shadow-[inset_0_-2px_0_var(--foreground)]',
    1625,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [RaftDecl('--tw-shadow', _v410), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'data-active:shadow-[inset_0_2px_0_var(--foreground)]',
    1626,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [RaftDecl('--tw-shadow', _v411), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'data-active:shadow-[inset_2px_0_0_var(--foreground)]',
    1627,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-active'],
        2000,
        [RaftDecl('--tw-shadow', _v412), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('data-active:shadow-float', 1628, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-active'],
      2000,
      [RaftDecl('--tw-shadow', _v413), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility('data-active:text-foreground', 1622, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['data-active'], 2000, [RaftDecl('color', _v99)]),
  ]),
  RaftUtility(
    'data-active:text-sticker-ink',
    1623,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-active'], 2000, [RaftDecl('color', _v133)]),
    ],
  ),
  RaftUtility('data-active:z-raised', 1611, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['data-active'], 2000, [RaftDecl('z-index', CssNum(1))]),
  ]),
  RaftUtility(
    'data-anchor-hidden:invisible',
    1640,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-anchor-hidden'],
        2000,
        [RaftDecl('visibility', CssKeyword('hidden'))],
      ),
    ],
  ),
  RaftUtility(
    'data-anchor-hidden:pointer-events-none',
    1639,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-anchor-hidden'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility('data-animate:duration-150', 1642, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-animate'],
      2000,
      [
        RaftDecl('--tw-duration', CssNum(150, 'ms')),
        RaftDecl('transition-duration', CssNum(150, 'ms')),
      ],
    ),
  ]),
  RaftUtility('data-animate:ease-out', 1643, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-animate'],
      2000,
      [
        RaftDecl('--tw-ease', _v116),
        RaftDecl('transition-timing-function', _v116),
      ],
    ),
  ]),
  RaftUtility(
    'data-animate:transition-transform',
    1641,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-animate'],
        2000,
        [
          RaftDecl('transition-property', _v37),
          RaftDecl('transition-timing-function', _v7),
          RaftDecl('transition-duration', _v8),
        ],
      ),
    ],
  ),
  RaftUtility('data-armed:opacity-100', 1644, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-armed'],
      2000,
      [RaftDecl('opacity', CssNum(100, '%'))],
    ),
  ]),
  RaftUtility(
    'data-checked:active:bg-selected',
    1657,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-checked'],
        3000,
        [RaftDecl('background-color', _v293)],
      ),
    ],
  ),
  RaftUtility(
    'data-checked:active:overlay-sticker-medium',
    1658,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-checked'],
        3000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility('data-checked:bg-selected', 1647, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-checked'],
      2000,
      [RaftDecl('background-color', _v293)],
    ),
  ]),
  RaftUtility(
    'data-checked:bg-sticker-paper',
    1648,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked'],
        2000,
        [RaftDecl('background-color', _v352)],
      ),
    ],
  ),
  RaftUtility(
    'data-checked:border-sticker-ink',
    1646,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked'],
        2000,
        [
          RaftDecl('border-top-color', _v133),
          RaftDecl('border-right-color', _v133),
          RaftDecl('border-bottom-color', _v133),
          RaftDecl('border-left-color', _v133),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-checked:data-disabled:bg-fill-muted',
    1672,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked', 'data-disabled'],
        3000,
        [RaftDecl('background-color', _v209)],
      ),
    ],
  ),
  RaftUtility(
    'data-checked:data-disabled:border-foreground-disabled',
    1671,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked', 'data-disabled'],
        3000,
        [
          RaftDecl('border-top-color', _v290),
          RaftDecl('border-right-color', _v290),
          RaftDecl('border-bottom-color', _v290),
          RaftDecl('border-left-color', _v290),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-checked:data-disabled:shadow-[0_0_0_1.5px_var(--foreground-disabled)]',
    1673,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked', 'data-disabled'],
        3000,
        [RaftDecl('--tw-shadow', _v415), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('data-checked:font-bold', 1649, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-checked'],
      2000,
      [
        RaftDecl('--tw-font-weight', CssNum(700)),
        RaftDecl('font-weight', CssNum(700)),
      ],
    ),
  ]),
  RaftUtility(
    'data-checked:hover:bg-selected',
    1655,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked', 'hover'],
        3000,
        [RaftDecl('background-color', _v293)],
      ),
    ],
  ),
  RaftUtility('data-checked:ring-[1.5px]', 1653, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-checked'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v135), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'data-checked:ring-sticker-edge',
    1654,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked'],
        2000,
        [RaftDecl('--tw-ring-color', _v136)],
      ),
    ],
  ),
  RaftUtility(
    'data-checked:shadow-[0_0_0_1.5px_var(--sticker-ink)]',
    1651,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked'],
        2000,
        [RaftDecl('--tw-shadow', _v417), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('data-checked:shadow-none', 1652, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-checked'],
      2000,
      [RaftDecl('--tw-shadow', _v24), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'data-checked:text-sticker-ink',
    1650,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-checked'], 2000, [RaftDecl('color', _v133)]),
    ],
  ),
  RaftUtility(
    'data-checked:translate-x-[calc(var(--switch-width)-var(--switch-height))]',
    1645,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked'],
        2000,
        [
          RaftDecl('--tw-translate-x', _v419),
          RaftDecl('translate', CssSeq([_v78, _v79])),
        ],
      ),
      RaftLayer(
        'self',
        ['data-checked', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('--tw-translate-x', CssNum(16, 'px'))],
      ),
    ],
  ),
  RaftUtility('data-closed:hidden', 1659, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-closed'],
      2000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility(
    'data-complete:[--progress-indicator:var(--success)]',
    1660,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-complete'],
        2000,
        [RaftDecl('--progress-indicator', _v207)],
      ),
    ],
  ),
  RaftUtility(
    'data-deleted:*:data-[slot=avatar]:grayscale',
    1953,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="avatar"]',
        ['data-deleted'],
        3000,
        [RaftDecl('--tw-grayscale', _v420), RaftDecl('filter', _v406)],
      ),
    ],
  ),
  RaftUtility(
    'data-deleted:*:data-[slot=avatar]:opacity-dimmed',
    1952,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="avatar"]',
        ['data-deleted'],
        3000,
        [RaftDecl('opacity', _v392)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:**:data-[slot=\'select-icon\']:text-foreground-disabled',
    1943,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot=\'select-icon\']',
        ['data-disabled'],
        3000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:**:data-picker-trigger-indicator:text-foreground-disabled',
    1755,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-picker-trigger-indicator]',
        ['data-disabled'],
        3000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:[&>label]:cursor-not-allowed',
    2602,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > label',
        ['data-disabled'],
        2001,
        [RaftDecl('cursor', _v291)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:[&>label]:text-foreground-disabled',
    2603,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > label',
        ['data-disabled'],
        2001,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:[&>label_*]:text-foreground-disabled',
    2604,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > label *',
        ['data-disabled'],
        2001,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:[&>svg]:text-foreground-disabled',
    2654,
    RaftUtilityStatus.descendant,
    [
      RaftLayer('& > svg', ['data-disabled'], 2001, [RaftDecl('color', _v290)]),
    ],
  ),
  RaftUtility('data-disabled:bg-fill-muted', 1665, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-disabled'],
      2000,
      [RaftDecl('background-color', _v209)],
    ),
  ]),
  RaftUtility(
    'data-disabled:bg-transparent',
    1666,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled'],
        2000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:border-foreground-disabled',
    1664,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled'],
        2000,
        [
          RaftDecl('border-top-color', _v290),
          RaftDecl('border-right-color', _v290),
          RaftDecl('border-bottom-color', _v290),
          RaftDecl('border-left-color', _v290),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:cursor-not-allowed',
    1663,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-disabled'], 2000, [RaftDecl('cursor', _v291)]),
    ],
  ),
  RaftUtility(
    'data-disabled:data-placeholder:text-foreground-disabled',
    1760,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled', 'data-placeholder'],
        3000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:hover:bg-transparent',
    1670,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled', 'hover'],
        3000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility('data-disabled:opacity-100', 1668, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-disabled'],
      2000,
      [RaftDecl('opacity', CssNum(100, '%'))],
    ),
  ]),
  RaftUtility(
    'data-disabled:pointer-events-none',
    1661,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:shadow-[0_0_0_1.5px_var(--foreground-disabled)]',
    1669,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled'],
        2000,
        [RaftDecl('--tw-shadow', _v415), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'data-disabled:text-foreground-disabled',
    1667,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-disabled'], 2000, [RaftDecl('color', _v290)]),
    ],
  ),
  RaftUtility(
    'data-disabled:transform-none',
    1662,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-disabled'],
        2000,
        [RaftDecl('transform', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:blur-(--drawer-blur)',
    1682,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [RaftDecl('--tw-blur', _v421), RaftDecl('filter', _v406)],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:data-[swipe-direction=down]:transform-[translateY(calc(var(--toast-swipe-movement-y)+120%))]',
    2101,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style', 'data-swipe-direction=down'],
        3000,
        [RaftDecl('transform', _v423)],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:data-[swipe-direction=left]:transform-[translateX(calc(var(--toast-swipe-movement-x)-120%))_translateY(var(--toast-y))]',
    2102,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style', 'data-swipe-direction=left'],
        3000,
        [
          RaftDecl('transform', CssSeq([_v426, _v427])),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:data-[swipe-direction=right]:transform-[translateX(calc(var(--toast-swipe-movement-x)+120%))_translateY(var(--toast-y))]',
    2103,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style', 'data-swipe-direction=right'],
        3000,
        [
          RaftDecl('transform', CssSeq([_v429, _v427])),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:data-[swipe-direction=up]:transform-[translateY(calc(var(--toast-swipe-movement-y)-120%))]',
    2104,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style', 'data-swipe-direction=up'],
        3000,
        [RaftDecl('transform', _v431)],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:duration-150',
    1683,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [
          RaftDecl('--tw-duration', CssNum(150, 'ms')),
          RaftDecl('transition-duration', CssNum(150, 'ms')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:duration-180',
    1684,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [
          RaftDecl('--tw-duration', CssNum(180, 'ms')),
          RaftDecl('transition-duration', CssNum(180, 'ms')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:duration-[calc(var(--drawer-swipe-strength,1)*180ms)]',
    1685,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [
          RaftDecl('--tw-duration', CssCalc(_v433)),
          RaftDecl('transition-duration', CssCalc(_v433)),
        ],
      ),
    ],
  ),
  RaftUtility('data-ending-style:h-0', 1676, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-ending-style'],
      2000,
      [RaftDecl('height', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('data-ending-style:hidden', 1675, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-ending-style'],
      2000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('data-ending-style:opacity-0', 1681, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-ending-style'],
      2000,
      [RaftDecl('opacity', CssNum(0, '%'))],
    ),
  ]),
  RaftUtility(
    'data-ending-style:pointer-events-none',
    1674,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:scale-[0.99]',
    1678,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [RaftDecl('scale', CssNum(0.99))],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:transform-(--closed-transform)',
    1679,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [RaftDecl('transform', _v434)],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:transform-[scale(0.99)]',
    1680,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [RaftDecl('transform', _v435)],
      ),
    ],
  ),
  RaftUtility(
    'data-ending-style:translate-y-full',
    1677,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-ending-style'],
        2000,
        [
          RaftDecl('--tw-translate-y', CssNum(100, '%')),
          RaftDecl('translate', CssSeq([_v78, _v79])),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-expanded:h-(--toast-height)',
    1686,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-expanded'], 2000, [RaftDecl('height', _v217)]),
    ],
  ),
  RaftUtility(
    'data-expanded:transform-[translateX(var(--toast-swipe-movement-x))_translateY(var(--toast-y))_scale(1)]',
    1687,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-expanded'],
        2000,
        [RaftDecl('transform', _v438)],
      ),
    ],
  ),
  RaftUtility(
    'data-fit-label:**:data-[slot=segmented-control-count]:sr-only',
    2031,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['data-fit-label'],
        3000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-fit-label:**:data-[slot=segmented-control-item]:px-0',
    2047,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['data-fit-label'],
        3000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-fit-label:**:data-[slot=segmented-control-item]:relative',
    2045,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['data-fit-label'],
        3000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    'data-fit-label:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2046,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['data-fit-label'],
        3000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    'data-fit-label:**:data-[slot=segmented-control-label]:sr-only',
    2051,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['data-fit-label'],
        3000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility('data-fit-label:gap-1', 1690, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-label'],
      2000,
      [
        RaftDecl('row-gap', CssNum(4, 'px')),
        RaftDecl('column-gap', CssNum(4, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-fit-label:px-0', 1691, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-label'],
      2000,
      [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-fit-label:px-2', 1692, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-label'],
      2000,
      [
        RaftDecl('padding-left', CssNum(8, 'px')),
        RaftDecl('padding-right', CssNum(8, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-fit-label:sr-only', 1688, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-label'],
      2000,
      [
        RaftDecl('position', CssKeyword('absolute')),
        RaftDecl('width', CssNum(1, 'px')),
        RaftDecl('height', CssNum(1, 'px')),
        RaftDecl('padding-top', CssNum(0)),
        RaftDecl('padding-right', CssNum(0)),
        RaftDecl('padding-bottom', CssNum(0)),
        RaftDecl('padding-left', CssNum(0)),
        RaftDecl('margin-top', CssNum(-1, 'px')),
        RaftDecl('margin-right', CssNum(-1, 'px')),
        RaftDecl('margin-bottom', CssNum(-1, 'px')),
        RaftDecl('margin-left', CssNum(-1, 'px')),
        RaftDecl('overflow-x', CssKeyword('hidden')),
        RaftDecl('overflow-y', CssKeyword('hidden')),
        RaftDecl('clip-path', _v82),
        RaftDecl('white-space', CssKeyword('nowrap')),
        RaftDecl('border-top-width', CssNum(0)),
        RaftDecl('border-right-width', CssNum(0)),
        RaftDecl('border-bottom-width', CssNum(0)),
        RaftDecl('border-left-width', CssNum(0)),
      ],
    ),
  ]),
  RaftUtility('data-fit-label:w-8', 1689, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-label'],
      2000,
      [RaftDecl('width', CssNum(32, 'px'))],
    ),
  ]),
  RaftUtility('data-fit-more:hidden', 1693, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-more'],
      2000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('data-fit-plus:px-0', 1695, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-plus'],
      2000,
      [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('data-fit-plus:w-8', 1694, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-plus'],
      2000,
      [RaftDecl('width', CssNum(32, 'px'))],
    ),
  ]),
  RaftUtility(
    'data-fit-search:[--fit-scroll-basis:auto]',
    1697,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit-search'],
        2000,
        [RaftDecl('--fit-scroll-basis', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'data-fit-search:[--fit-scroll-grow:0]',
    1698,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit-search'],
        2000,
        [RaftDecl('--fit-scroll-grow', CssNum(0))],
      ),
    ],
  ),
  RaftUtility('data-fit-search:relative', 1696, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-search'],
      2000,
      [RaftDecl('position', CssKeyword('relative'))],
    ),
  ]),
  RaftUtility('data-fit-shown:inline-flex', 1699, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['data-fit-shown'], 2000, [RaftDecl('display', _v38)]),
  ]),
  RaftUtility('data-fit-wrap:grow', 1701, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-wrap'],
      2000,
      [RaftDecl('flex-grow', CssNum(1))],
    ),
  ]),
  RaftUtility(
    'data-fit-wrap:mt-(--fit-gap)',
    1700,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit-wrap'],
        2000,
        [RaftDecl('margin-top', CssVar('--fit-gap'))],
      ),
    ],
  ),
  RaftUtility('data-fit-wrapping:flex-wrap', 1702, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-wrapping'],
      2000,
      [RaftDecl('flex-wrap', CssKeyword('wrap'))],
    ),
  ]),
  RaftUtility('data-fit-wrapping:gap-y-0', 1703, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-fit-wrapping'],
      2000,
      [RaftDecl('row-gap', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility(
    'data-has-actions:grid-cols-[minmax(0,1fr)_auto]',
    1704,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-has-actions'],
        2000,
        [RaftDecl('grid-template-columns', _v439)],
      ),
    ],
  ),
  RaftUtility(
    'data-has-icon:grid-cols-[auto_minmax(0,1fr)]',
    1705,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-has-icon'],
        2000,
        [RaftDecl('grid-template-columns', _v440)],
      ),
    ],
  ),
  RaftUtility(
    'data-has-value:active:overlay-medium',
    1711,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-has-value'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility('data-has-value:bg-info-soft', 1706, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-has-value'],
      2000,
      [RaftDecl('background-color', _v294)],
    ),
  ]),
  RaftUtility(
    'data-has-value:hover:bg-info-soft',
    1709,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-has-value', 'hover'],
        3000,
        [RaftDecl('background-color', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'data-has-value:hover:overlay-medium',
    1710,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-has-value', 'hover'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility('data-has-value:inset-ring-0', 1708, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-has-value'],
      2000,
      [RaftDecl('--tw-inset-ring-shadow', _v292), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'data-has-value:text-foreground',
    1707,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-has-value'], 2000, [RaftDecl('color', _v99)]),
    ],
  ),
  RaftUtility('data-hidden:hidden', 1712, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-hidden'],
      2000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility(
    'data-highlighted:bg-brand-soft',
    1713,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-highlighted'],
        2000,
        [RaftDecl('background-color', _v260)],
      ),
    ],
  ),
  RaftUtility(
    'data-icons-only:**:data-[slot=segmented-control-count]:sr-only',
    2032,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-count"]',
        ['data-icons-only'],
        3000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-icons-only:**:data-[slot=segmented-control-item]:px-0',
    2050,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['data-icons-only'],
        3000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-icons-only:**:data-[slot=segmented-control-item]:relative',
    2048,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['data-icons-only'],
        3000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    'data-icons-only:**:data-[slot=segmented-control-item]:w-(--segment-size)',
    2049,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-item"]',
        ['data-icons-only'],
        3000,
        [RaftDecl('width', _v83)],
      ),
    ],
  ),
  RaftUtility(
    'data-icons-only:**:data-[slot=segmented-control-label]:sr-only',
    2052,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="segmented-control-label"]',
        ['data-icons-only'],
        3000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility('data-indeterminate:absolute', 1717, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-indeterminate'],
      2000,
      [RaftDecl('position', CssKeyword('absolute'))],
    ),
  ]),
  RaftUtility(
    'data-indeterminate:animate-[raft-progress-indeterminate_1.4s_ease-in-out_infinite]',
    1720,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-indeterminate'],
        2000,
        [RaftDecl('animation', _v443)],
      ),
    ],
  ),
  RaftUtility(
    'data-indeterminate:origin-left',
    1719,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-indeterminate'],
        2000,
        [RaftDecl('transform-origin', CssNum(0))],
      ),
    ],
  ),
  RaftUtility(
    'data-indeterminate:shadow-none',
    1721,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-indeterminate'],
        2000,
        [RaftDecl('--tw-shadow', _v24), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('data-indeterminate:w-1/2', 1718, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-indeterminate'],
      2000,
      [RaftDecl('width', CssNum(50, '%'))],
    ),
  ]),
  RaftUtility(
    'data-instant:transition-none',
    1723,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-instant'],
        2000,
        [RaftDecl('transition-property', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:**:data-[slot=kbd]:bg-danger-soft',
    2011,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="kbd"]',
        ['data-invalid'],
        3000,
        [RaftDecl('background-color', _v323)],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:**:data-[slot=kbd]:inset-ring-danger-strong',
    2013,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="kbd"]',
        ['data-invalid'],
        3000,
        [RaftDecl('--tw-inset-ring-color', _v361)],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:**:data-[slot=kbd]:text-danger-strong',
    2012,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="kbd"]',
        ['data-invalid'],
        3000,
        [RaftDecl('color', _v361)],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:border-danger-strong',
    1724,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-invalid'],
        2000,
        [
          RaftDecl('border-top-color', _v361),
          RaftDecl('border-right-color', _v361),
          RaftDecl('border-bottom-color', _v361),
          RaftDecl('border-left-color', _v361),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:focus-visible:border-danger-strong',
    1728,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-invalid', 'focus-visible'],
        3000,
        [
          RaftDecl('border-top-color', _v361),
          RaftDecl('border-right-color', _v361),
          RaftDecl('border-bottom-color', _v361),
          RaftDecl('border-left-color', _v361),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:focus-visible:ring-0',
    1729,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-invalid', 'focus-visible'],
        3000,
        [RaftDecl('--tw-ring-shadow', _v18), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:focus-visible:ring-[color-mix(in_oklch,var(--danger)_60%,transparent)]',
    1730,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-invalid', 'focus-visible'],
        3000,
        [RaftDecl('--tw-ring-color', _v206)],
      ),
      RaftLayer(
        'self',
        ['data-invalid', 'focus-visible'],
        3000,
        [RaftDecl('--tw-ring-color', _v446)],
      ),
    ],
  ),
  RaftUtility(
    'data-invalid:hover:border-danger-strong',
    1727,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-invalid', 'hover'],
        3000,
        [
          RaftDecl('border-top-color', _v361),
          RaftDecl('border-right-color', _v361),
          RaftDecl('border-bottom-color', _v361),
          RaftDecl('border-left-color', _v361),
        ],
      ),
    ],
  ),
  RaftUtility('data-invalid:inset-ring', 1725, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-invalid'],
      2000,
      [RaftDecl('--tw-inset-ring-shadow', _v447), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'data-invalid:inset-ring-danger-strong',
    1726,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-invalid'],
        2000,
        [RaftDecl('--tw-inset-ring-color', _v361)],
      ),
    ],
  ),
  RaftUtility('data-limited:opacity-0', 1740, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-limited'],
      2000,
      [RaftDecl('opacity', CssNum(0, '%'))],
    ),
  ]),
  RaftUtility(
    'data-muted:text-foreground-hint',
    1742,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-muted'], 2000, [RaftDecl('color', _v36)]),
    ],
  ),
  RaftUtility(
    'data-nested-drawer-open:h-(--drawer-frontmost-height)',
    1743,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-nested-drawer-open'],
        2000,
        [RaftDecl('height', _v448)],
      ),
    ],
  ),
  RaftUtility(
    'data-nested-drawer-open:overflow-hidden',
    1744,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-nested-drawer-open'],
        2000,
        [
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-nested-drawer-swiping:duration-0',
    1745,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-nested-drawer-swiping'],
        2000,
        [
          RaftDecl('--tw-duration', CssNum(0, 'ms')),
          RaftDecl('transition-duration', CssNum(0, 'ms')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-overflowing:overflow-x-auto',
    1749,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-overflowing'],
        2000,
        [RaftDecl('overflow-x', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'data-overflowing:overflow-y-hidden',
    1750,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-overflowing'],
        2000,
        [RaftDecl('overflow-y', CssKeyword('hidden'))],
      ),
    ],
  ),
  RaftUtility(
    'data-overflowing:overscroll-x-contain',
    1751,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-overflowing'],
        2000,
        [RaftDecl('overscroll-behavior-x', CssKeyword('contain'))],
      ),
    ],
  ),
  RaftUtility(
    'data-overflowing:scrollbar-none',
    1748,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-overflowing'],
        2000,
        [RaftDecl('scrollbar-width', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-panel-open:[&>svg]:rotate-180',
    2655,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['data-panel-open'],
        2001,
        [RaftDecl('rotate', CssNum(180, 'deg'))],
      ),
    ],
  ),
  RaftUtility(
    'data-panel-open:[&_svg]:rotate-90',
    2513,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& svg',
        ['data-panel-open'],
        2001,
        [RaftDecl('rotate', CssNum(90, 'deg'))],
      ),
    ],
  ),
  RaftUtility('data-placeholder:font-field', 1756, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-placeholder'],
      2000,
      [RaftDecl('--tw-font-weight', _v0), RaftDecl('font-weight', _v0)],
    ),
  ]),
  RaftUtility(
    'data-placeholder:font-medium',
    1757,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-placeholder'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(500)),
          RaftDecl('font-weight', CssNum(500)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-placeholder:text-foreground-hint',
    1758,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-placeholder'], 2000, [RaftDecl('color', _v36)]),
    ],
  ),
  RaftUtility(
    'data-popup-open:[--mi-row-fill:var(--fill-subtle)]',
    1771,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [RaftDecl('--mi-row-fill', _v107)],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:before:bg-fill-medium',
    1774,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-popup-open'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v98),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:bg-brand-soft',
    1763,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [RaftDecl('background-color', _v260)],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:bg-fill-frame-medium',
    1764,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [RaftDecl('background-color', _v25)],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:bg-fill-medium',
    1765,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [RaftDecl('background-color', _v98)],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:border-[1.5px]',
    1761,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-top-width', CssNum(1.5, 'px')),
          RaftDecl('border-right-width', CssNum(1.5, 'px')),
          RaftDecl('border-bottom-width', CssNum(1.5, 'px')),
          RaftDecl('border-left-width', CssNum(1.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:border-line-strong',
    1762,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [
          RaftDecl('border-top-color', _v363),
          RaftDecl('border-right-color', _v363),
          RaftDecl('border-bottom-color', _v363),
          RaftDecl('border-left-color', _v363),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:overlay-medium',
    1766,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'data-popup-open:overlay-sticker-medium',
    1767,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open'],
        2000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility('data-popup-open:pe-[5.5px]', 1769, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-popup-open'],
      2000,
      [RaftDecl('padding-right', CssNum(5.5, 'px'))],
    ),
  ]),
  RaftUtility('data-popup-open:ps-[2.5px]', 1768, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-popup-open'],
      2000,
      [RaftDecl('padding-left', CssNum(2.5, 'px'))],
    ),
  ]),
  RaftUtility(
    'data-popup-open:text-foreground',
    1770,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-popup-open'], 2000, [RaftDecl('color', _v99)]),
    ],
  ),
  RaftUtility(
    'data-pressed:active:bg-selected',
    1785,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-pressed'],
        3000,
        [RaftDecl('background-color', _v293)],
      ),
    ],
  ),
  RaftUtility(
    'data-pressed:active:overlay-sticker-medium',
    1786,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'data-pressed'],
        3000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility(
    'data-pressed:bg-attention-soft',
    1778,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-pressed'],
        2000,
        [RaftDecl('background-color', _v320)],
      ),
    ],
  ),
  RaftUtility('data-pressed:bg-selected', 1779, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-pressed'],
      2000,
      [RaftDecl('background-color', _v293)],
    ),
  ]),
  RaftUtility(
    'data-pressed:border-sticker-ink',
    1777,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-pressed'],
        2000,
        [
          RaftDecl('border-top-color', _v133),
          RaftDecl('border-right-color', _v133),
          RaftDecl('border-bottom-color', _v133),
          RaftDecl('border-left-color', _v133),
        ],
      ),
    ],
  ),
  RaftUtility('data-pressed:font-bold', 1780, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-pressed'],
      2000,
      [
        RaftDecl('--tw-font-weight', CssNum(700)),
        RaftDecl('font-weight', CssNum(700)),
      ],
    ),
  ]),
  RaftUtility(
    'data-pressed:hover:bg-selected',
    1784,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-pressed', 'hover'],
        3000,
        [RaftDecl('background-color', _v293)],
      ),
    ],
  ),
  RaftUtility('data-pressed:ring-[1.5px]', 1782, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-pressed'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v135), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'data-pressed:ring-sticker-edge',
    1783,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-pressed'],
        2000,
        [RaftDecl('--tw-ring-color', _v136)],
      ),
    ],
  ),
  RaftUtility(
    'data-pressed:text-sticker-ink',
    1781,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['data-pressed'], 2000, [RaftDecl('color', _v133)]),
    ],
  ),
  RaftUtility('data-pressed:z-raised', 1776, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['data-pressed'], 2000, [RaftDecl('z-index', CssNum(1))]),
  ]),
  RaftUtility(
    'data-recording:bg-layer-card',
    1793,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-recording'],
        2000,
        [RaftDecl('background-color', _v338)],
      ),
    ],
  ),
  RaftUtility(
    'data-recording:border-[1.5px]',
    1791,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-recording'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-top-width', CssNum(1.5, 'px')),
          RaftDecl('border-right-width', CssNum(1.5, 'px')),
          RaftDecl('border-bottom-width', CssNum(1.5, 'px')),
          RaftDecl('border-left-width', CssNum(1.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-recording:border-line-field',
    1792,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-recording'],
        2000,
        [
          RaftDecl('border-top-color', _v362),
          RaftDecl('border-right-color', _v362),
          RaftDecl('border-bottom-color', _v362),
          RaftDecl('border-left-color', _v362),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-recording:data-invalid:border-danger-strong',
    1796,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-invalid', 'data-recording'],
        3000,
        [
          RaftDecl('border-top-color', _v361),
          RaftDecl('border-right-color', _v361),
          RaftDecl('border-bottom-color', _v361),
          RaftDecl('border-left-color', _v361),
        ],
      ),
    ],
  ),
  RaftUtility('data-recording:h-control', 1789, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['data-recording'], 2000, [RaftDecl('height', _v196)]),
    RaftLayer(
      'self',
      ['data-recording', 'pointer-fine', 'width>=768'],
      2000,
      [RaftDecl('height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('data-recording:mx-0', 1787, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-recording'],
      2000,
      [
        RaftDecl('margin-left', CssNum(0, 'px')),
        RaftDecl('margin-right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-recording:my-[calc((24px-var(--control-height))/2)]',
    1788,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-recording'],
        2000,
        [
          RaftDecl('margin-top', CssCalc(_v450)),
          RaftDecl('margin-bottom', CssCalc(_v450)),
        ],
      ),
      RaftLayer(
        'self',
        ['data-recording', 'pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('margin-top', CssNum(-5, 'px')),
          RaftDecl('margin-bottom', CssNum(-5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-recording:px-[calc(--spacing(2)-1.5px)]',
    1794,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-recording'],
        2000,
        [
          RaftDecl('padding-left', CssNum(6.5, 'px')),
          RaftDecl('padding-right', CssNum(6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('data-recording:py-0', 1795, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-recording'],
      2000,
      [
        RaftDecl('padding-top', CssNum(0, 'px')),
        RaftDecl('padding-bottom', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'data-recording:rounded-(--control-radius)',
    1790,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-recording'],
        2000,
        [
          RaftDecl('border-top-left-radius', _v395),
          RaftDecl('border-top-right-radius', _v395),
          RaftDecl('border-bottom-right-radius', _v395),
          RaftDecl('border-bottom-left-radius', _v395),
        ],
      ),
      RaftLayer(
        'self',
        ['data-recording', 'pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('border-top-left-radius', CssNum(8, 'px')),
          RaftDecl('border-top-right-radius', CssNum(8, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(8, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(8, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-selected:**:data-[slot=\'select-item-text\']:font-bold',
    1945,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot=\'select-item-text\']',
        ['data-selected'],
        3000,
        [
          RaftDecl('--tw-font-weight', CssNum(700)),
          RaftDecl('font-weight', CssNum(700)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-selected:before:bg-fill-cell-selected',
    1799,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-selected'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v391),
        ],
      ),
    ],
  ),
  RaftUtility('data-selected:bg-info-soft', 1797, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-selected'],
      2000,
      [RaftDecl('background-color', _v294)],
    ),
  ]),
  RaftUtility('data-selected:font-bold', 1798, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-selected'],
      2000,
      [
        RaftDecl('--tw-font-weight', CssNum(700)),
        RaftDecl('font-weight', CssNum(700)),
      ],
    ),
  ]),
  RaftUtility(
    'data-soft-keyboard:max-h-[calc(var(--dialog-visible-height)-env(safe-area-inset-top,0px)-var(--header-height)-16px)]',
    1802,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-soft-keyboard'],
        2000,
        [RaftDecl('max-height', CssCalc(_v453))],
      ),
    ],
  ),
  RaftUtility(
    'data-soft-keyboard:max-h-none',
    1803,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-soft-keyboard'],
        2000,
        [RaftDecl('max-height', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-soft-keyboard:top-[calc(var(--dialog-visible-top)+env(safe-area-inset-top,0px)+var(--header-height))]',
    1800,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-soft-keyboard'],
        2000,
        [RaftDecl('top', CssCalc(_v455))],
      ),
    ],
  ),
  RaftUtility('data-soft-keyboard:top-auto', 1801, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-soft-keyboard'],
      2000,
      [RaftDecl('top', CssKeyword('auto'))],
    ),
  ]),
  RaftUtility(
    'data-soft-keyboard:translate-none',
    1805,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-soft-keyboard'],
        2000,
        [RaftDecl('translate', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'data-soft-keyboard:translate-y-0',
    1804,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-soft-keyboard'],
        2000,
        [
          RaftDecl('--tw-translate-y', CssNum(0, 'px')),
          RaftDecl('translate', CssSeq([_v78, _v79])),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-stacked:*:data-[slot=button]:w-full',
    1971,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="button"]',
        ['data-stacked'],
        3000,
        [RaftDecl('width', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-stacked:[&>*>[data-slot=button]:only-child]:w-full',
    2547,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > * > [data-slot=button]:only-child',
        ['data-stacked'],
        4000,
        [RaftDecl('width', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-stacked:flex-col-reverse',
    1809,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-stacked'],
        2000,
        [RaftDecl('flex-direction', _v456)],
      ),
    ],
  ),
  RaftUtility('data-stacked:grid-cols-1', 1808, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-stacked'],
      2000,
      [RaftDecl('grid-template-columns', _v457)],
    ),
  ]),
  RaftUtility('data-stacked:items-stretch', 1810, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-stacked'],
      2000,
      [RaftDecl('align-items', CssKeyword('stretch'))],
    ),
  ]),
  RaftUtility('data-stacked:ms-0', 1806, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-stacked'],
      2000,
      [RaftDecl('margin-left', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('data-stacked:w-full', 1807, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-stacked'],
      2000,
      [RaftDecl('width', CssNum(100, '%'))],
    ),
  ]),
  RaftUtility(
    'data-starting-style:blur-(--drawer-blur)',
    1818,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-starting-style'],
        2000,
        [RaftDecl('--tw-blur', _v421), RaftDecl('filter', _v406)],
      ),
    ],
  ),
  RaftUtility('data-starting-style:h-0', 1811, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-starting-style'],
      2000,
      [RaftDecl('height', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility(
    'data-starting-style:opacity-0',
    1817,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-starting-style'],
        2000,
        [RaftDecl('opacity', CssNum(0, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'data-starting-style:scale-[0.97]',
    1813,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-starting-style'],
        2000,
        [RaftDecl('scale', CssNum(0.97))],
      ),
    ],
  ),
  RaftUtility(
    'data-starting-style:transform-(--closed-transform)',
    1814,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-starting-style'],
        2000,
        [RaftDecl('transform', _v434)],
      ),
    ],
  ),
  RaftUtility(
    'data-starting-style:transform-[scale(0.97)]',
    1815,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-starting-style'],
        2000,
        [RaftDecl('transform', _v458)],
      ),
    ],
  ),
  RaftUtility(
    'data-starting-style:transform-[translateY(120%)_scale(0.98)]',
    1816,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-starting-style'],
        2000,
        [
          RaftDecl('transform', CssSeq([_v108, _v109])),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-starting-style:translate-y-full',
    1812,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-starting-style'],
        2000,
        [
          RaftDecl('--tw-translate-y', CssNum(100, '%')),
          RaftDecl('translate', CssSeq([_v78, _v79])),
        ],
      ),
    ],
  ),
  RaftUtility(
    'data-sticker-edge:ring-[1.5px]',
    1819,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-sticker-edge'],
        2000,
        [RaftDecl('--tw-ring-shadow', _v135), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('data-swiping:duration-0', 1820, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-swiping'],
      2000,
      [
        RaftDecl('--tw-duration', CssNum(0, 'ms')),
        RaftDecl('transition-duration', CssNum(0, 'ms')),
      ],
    ),
  ]),
  RaftUtility(
    'data-tight-fold:mask-fade-b-edge',
    1821,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tight-fold'],
        2000,
        [RaftDecl('mask-image', _v460)],
      ),
    ],
  ),
  RaftUtility('data-visible:opacity-100', 1823, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-visible'],
      2000,
      [RaftDecl('opacity', CssNum(100, '%'))],
    ),
  ]),
  RaftUtility(
    'data-visible:pointer-events-auto',
    1822,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-visible'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility('decoration-1', 906, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-decoration-thickness', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('decoration-2', 907, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-decoration-thickness', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('decoration-[1.5px]', 908, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-decoration-thickness', CssNum(1.5, 'px')),
    ]),
  ]),
  RaftUtility('decoration-foreground', 904, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('text-decoration-color', _v99)]),
  ]),
  RaftUtility(
    'decoration-foreground-link/40',
    905,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('text-decoration-color', _v461)]),
      RaftLayer('self', [], 1000, [RaftDecl('text-decoration-color', _v463)]),
    ],
  ),
  RaftUtility(
    'disabled:**:data-[slot=\'select-icon\']:text-foreground-disabled',
    1942,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot=\'select-icon\']',
        ['disabled'],
        3000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'disabled:**:data-picker-trigger-indicator:text-foreground-disabled',
    1754,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-picker-trigger-indicator]',
        ['disabled'],
        3000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'disabled:[&>svg:first-child]:text-foreground-disabled',
    2661,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg:first-child',
        ['disabled'],
        3001,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'disabled:[--list-row-ink-2:var(--foreground-disabled)]',
    1441,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['disabled'],
        2000,
        [RaftDecl('--list-row-ink-2', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'disabled:[--list-row-ink-3:var(--foreground-disabled)]',
    1442,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['disabled'],
        2000,
        [RaftDecl('--list-row-ink-3', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'disabled:[--list-row-ink:var(--foreground-disabled)]',
    1443,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['disabled'],
        2000,
        [RaftDecl('--list-row-ink', _v290)],
      ),
    ],
  ),
  RaftUtility('disabled:bg-fill-muted', 1432, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('background-color', _v209)],
    ),
  ]),
  RaftUtility('disabled:bg-none', 1434, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('background-image', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('disabled:bg-transparent', 1433, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['disabled'], 2000, [RaftDecl('background-color', _v11)]),
  ]),
  RaftUtility(
    'disabled:border-line-hairline',
    1430,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['disabled'],
        2000,
        [
          RaftDecl('border-top-color', _v239),
          RaftDecl('border-right-color', _v239),
          RaftDecl('border-bottom-color', _v239),
          RaftDecl('border-left-color', _v239),
        ],
      ),
    ],
  ),
  RaftUtility('disabled:border-transparent', 1431, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [
        RaftDecl('border-top-color', _v11),
        RaftDecl('border-right-color', _v11),
        RaftDecl('border-bottom-color', _v11),
        RaftDecl('border-left-color', _v11),
      ],
    ),
  ]),
  RaftUtility('disabled:cursor-default', 1427, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('cursor', CssKeyword('default'))],
    ),
  ]),
  RaftUtility('disabled:cursor-not-allowed', 1428, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['disabled'], 2000, [RaftDecl('cursor', _v291)]),
  ]),
  RaftUtility(
    'disabled:data-placeholder:text-foreground-disabled',
    1759,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-placeholder', 'disabled'],
        3000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility('disabled:inset-ring-0', 1440, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('--tw-inset-ring-shadow', _v292), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility('disabled:opacity-100', 1438, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('opacity', CssNum(100, '%'))],
    ),
  ]),
  RaftUtility('disabled:opacity-40', 1436, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('opacity', CssNum(40, '%'))],
    ),
  ]),
  RaftUtility('disabled:opacity-45', 1437, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('opacity', CssNum(45, '%'))],
    ),
  ]),
  RaftUtility(
    'disabled:placeholder:text-foreground-disabled',
    1444,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::placeholder',
        ['disabled'],
        2001,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'disabled:pointer-events-none',
    1425,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['disabled'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility('disabled:resize-none', 1429, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('resize', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('disabled:ring-0', 1439, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v18), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'disabled:text-foreground-disabled',
    1435,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['disabled'], 2000, [RaftDecl('color', _v290)]),
    ],
  ),
  RaftUtility('disabled:transform-none', 1426, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['disabled'],
      2000,
      [RaftDecl('transform', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('duration-100', 966, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(100, 'ms')),
      RaftDecl('transition-duration', CssNum(100, 'ms')),
    ]),
  ]),
  RaftUtility('duration-150', 967, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(150, 'ms')),
      RaftDecl('transition-duration', CssNum(150, 'ms')),
    ]),
  ]),
  RaftUtility('duration-200', 968, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(200, 'ms')),
      RaftDecl('transition-duration', CssNum(200, 'ms')),
    ]),
  ]),
  RaftUtility('duration-220', 969, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(220, 'ms')),
      RaftDecl('transition-duration', CssNum(220, 'ms')),
    ]),
  ]),
  RaftUtility('duration-240', 970, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(240, 'ms')),
      RaftDecl('transition-duration', CssNum(240, 'ms')),
    ]),
  ]),
  RaftUtility('duration-250', 971, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(250, 'ms')),
      RaftDecl('transition-duration', CssNum(250, 'ms')),
    ]),
  ]),
  RaftUtility('duration-300', 972, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(300, 'ms')),
      RaftDecl('transition-duration', CssNum(300, 'ms')),
    ]),
  ]),
  RaftUtility('duration-75', 964, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(75, 'ms')),
      RaftDecl('transition-duration', CssNum(75, 'ms')),
    ]),
  ]),
  RaftUtility('duration-90', 965, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-duration', CssNum(90, 'ms')),
      RaftDecl('transition-duration', CssNum(90, 'ms')),
    ]),
  ]),
  RaftUtility('ease-(--drawer-ease)', 973, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-ease', CssVar('--drawer-ease')),
      RaftDecl('transition-timing-function', CssVar('--drawer-ease')),
    ]),
  ]),
  RaftUtility(
    'ease-[cubic-bezier(0.22,1,0.36,1)]',
    974,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-ease', _v464),
        RaftDecl('transition-timing-function', _v464),
      ]),
    ],
  ),
  RaftUtility('ease-out', 975, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-ease', _v116),
      RaftDecl('transition-timing-function', _v116),
    ]),
  ]),
  RaftUtility('ease-slide', 976, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-ease', _v150),
      RaftDecl('transition-timing-function', _v150),
    ]),
  ]),
  RaftUtility('empty:hidden', 1350, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['empty'],
      2000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility(
    'enabled:active:bg-fill-medium',
    1422,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'enabled'],
        3000,
        [RaftDecl('background-color', _v98)],
      ),
    ],
  ),
  RaftUtility(
    'enabled:active:overlay-medium',
    1423,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'enabled'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'enabled:active:overlay-sticker-medium',
    1424,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'enabled'],
        3000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility(
    'enabled:focus-visible:bg-brand-soft',
    1421,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['enabled', 'focus-visible'],
        3000,
        [RaftDecl('background-color', _v260)],
      ),
    ],
  ),
  RaftUtility('enabled:hover:bg-brand-soft', 1417, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['enabled', 'hover'],
      3000,
      [RaftDecl('background-color', _v260)],
    ),
  ]),
  RaftUtility(
    'enabled:hover:bg-fill-medium',
    1418,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['enabled', 'hover'],
        3000,
        [RaftDecl('background-color', _v98)],
      ),
    ],
  ),
  RaftUtility(
    'enabled:hover:overlay-medium',
    1419,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['enabled', 'hover'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'enabled:hover:overlay-sticker-medium',
    1420,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['enabled', 'hover'],
        3000,
        [RaftDecl('background-image', _v262)],
      ),
    ],
  ),
  RaftUtility('end-0', 23, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(0, 'px'))]),
  ]),
  RaftUtility('field-sizing-content', 175, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('field-sizing', CssKeyword('content')),
    ]),
  ]),
  RaftUtility('fill-current', 642, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('fill', _v16)]),
  ]),
  RaftUtility('fill-none', 643, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('fill', CssKeyword('none'))]),
  ]),
  RaftUtility(
    'first:[--dialog-body-top:var(--surface-inset)]',
    1345,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['first-child'],
        2000,
        [RaftDecl('--dialog-body-top', CssNum(20, 'px'))],
      ),
      RaftLayer(
        'self',
        ['first-child', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('--dialog-body-top', CssNum(16, 'px'))],
      ),
    ],
  ),
  RaftUtility('first:border-t-0', 1339, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [
        RaftDecl('border-top-style', _v12),
        RaftDecl('border-top-width', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('first:mt-0', 1337, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [RaftDecl('margin-top', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('first:pt-(--surface-inset)', 1340, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [RaftDecl('padding-top', CssNum(20, 'px'))],
    ),
    RaftLayer(
      'self',
      ['first-child', 'pointer-fine', 'width>=768'],
      2000,
      [RaftDecl('padding-top', CssNum(16, 'px'))],
    ),
  ]),
  RaftUtility('first:pt-0', 1341, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [RaftDecl('padding-top', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('first:pt-2', 1342, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [RaftDecl('padding-top', CssNum(8, 'px'))],
    ),
  ]),
  RaftUtility('first:pt-3', 1343, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [RaftDecl('padding-top', CssNum(12, 'px'))],
    ),
  ]),
  RaftUtility('first:pt-4', 1344, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [RaftDecl('padding-top', CssNum(16, 'px'))],
    ),
  ]),
  RaftUtility('first:rounded-t-container', 1338, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['first-child'],
      2000,
      [
        RaftDecl('border-top-left-radius', CssNum(10, 'px')),
        RaftDecl('border-top-right-radius', CssNum(10, 'px')),
      ],
    ),
  ]),
  RaftUtility('fixed', 12, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('position', CssKeyword('fixed'))]),
  ]),
  RaftUtility('flex', 168, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', CssKeyword('flex'))]),
  ]),
  RaftUtility('flex-1', 394, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex', CssNum(1))]),
  ]),
  RaftUtility(
    'flex-[var(--mi-owner-flex,0_1)_var(--mi-owner-basis,auto)]',
    395,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('flex', CssSeq([_v466, _v467])),
      ]),
    ],
  ),
  RaftUtility('flex-auto', 396, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex', CssKeyword('auto'))]),
  ]),
  RaftUtility('flex-col', 464, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('flex-direction', CssKeyword('column')),
    ]),
  ]),
  RaftUtility('flex-none', 397, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex', CssKeyword('none'))]),
  ]),
  RaftUtility('flex-nowrap', 466, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-wrap', CssKeyword('nowrap'))]),
  ]),
  RaftUtility('flex-row', 465, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('flex-direction', CssKeyword('row')),
    ]),
  ]),
  RaftUtility('flex-wrap', 467, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-wrap', CssKeyword('wrap'))]),
  ]),
  RaftUtility('flex-wrap-reverse', 468, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-wrap', _v468)]),
  ]),
  RaftUtility('float-end', 102, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('float', _v378)]),
  ]),
  RaftUtility(
    'focus-visible:before:outline-2',
    1400,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('outline-style', _v469),
          RaftDecl('outline-width', CssNum(2, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:before:outline-foreground',
    1402,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('outline-color', _v99),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:before:outline-none',
    1403,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-outline-style', CssKeyword('none')),
          RaftDecl('outline-style', CssKeyword('none')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:before:outline-offset-2',
    1401,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('outline-offset', CssNum(2, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('focus-visible:bg-brand-soft', 1388, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [RaftDecl('background-color', _v260)],
    ),
  ]),
  RaftUtility(
    'focus-visible:keyboard:-outline-offset-2',
    2385,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('outline-offset', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:before:bg-foreground',
    2393,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v99),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:before:inset-ring-2',
    2394,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-shadow', _v126),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:before:inset-ring-foreground',
    2395,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-color', _v99),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:before:w-0.5',
    2392,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('width', CssNum(2, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:inset-ring-2',
    2381,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [
          RaftDecl('--tw-inset-ring-shadow', _v126),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:inset-ring-foreground',
    2382,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('--tw-inset-ring-color', _v99)],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-1',
    2383,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [
          RaftDecl('outline-style', _v469),
          RaftDecl('outline-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-2',
    2384,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [
          RaftDecl('outline-style', _v469),
          RaftDecl('outline-width', CssNum(2, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-foreground',
    2388,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('outline-color', _v99)],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-foreground-on-hud',
    2389,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('outline-color', _v256)],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-line-strong',
    2390,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('outline-color', _v363)],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-offset-1',
    2386,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('outline-offset', CssNum(1, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-offset-2',
    2387,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('outline-offset', CssNum(2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:keyboard:outline-white',
    2391,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('outline-color', _v470)],
      ),
    ],
  ),
  RaftUtility('focus-visible:outline-2', 1396, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [
        RaftDecl('outline-style', _v469),
        RaftDecl('outline-width', CssNum(2, 'px')),
      ],
    ),
  ]),
  RaftUtility('focus-visible:outline-none', 1399, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [
        RaftDecl('--tw-outline-style', CssKeyword('none')),
        RaftDecl('outline-style', CssKeyword('none')),
      ],
    ),
  ]),
  RaftUtility(
    'focus-visible:outline-offset-2',
    1397,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible'],
        2000,
        [RaftDecl('outline-offset', CssNum(2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'focus-visible:outline-transparent',
    1398,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible'],
        2000,
        [RaftDecl('outline-color', _v11)],
      ),
    ],
  ),
  RaftUtility('focus-visible:ring-0', 1392, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v18), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'focus-visible:ring-line-strong',
    1393,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible'],
        2000,
        [RaftDecl('--tw-ring-color', _v363)],
      ),
    ],
  ),
  RaftUtility('focus-visible:ring-offset-0', 1394, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [
        RaftDecl('--tw-ring-offset-width', CssNum(0, 'px')),
        RaftDecl('--tw-ring-offset-shadow', _v472),
      ],
    ),
  ]),
  RaftUtility(
    'focus-visible:ring-offset-layer-sidebar',
    1395,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-visible'],
        2000,
        [RaftDecl('--tw-ring-offset-color', _v343)],
      ),
    ],
  ),
  RaftUtility('focus-visible:shadow-focus', 1390, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [RaftDecl('--tw-shadow', _v120), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility('focus-visible:shadow-none', 1391, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [RaftDecl('--tw-shadow', _v24), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility(
    'focus-visible:text-foreground',
    1389,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['focus-visible'], 2000, [RaftDecl('color', _v99)]),
    ],
  ),
  RaftUtility('focus-visible:z-raised', 1387, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus-visible'],
      2000,
      [RaftDecl('z-index', CssNum(1))],
    ),
  ]),
  RaftUtility(
    'focus-within:[--mi-header-mask:linear-gradient(to_left,transparent_calc(var(--mi-toolbar-width)+8px),black_calc(var(--mi-toolbar-width)+20px))]',
    1351,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-within'],
        2000,
        [RaftDecl('--mi-header-mask', _v480)],
      ),
    ],
  ),
  RaftUtility(
    'focus-within:[--mi-toolbar-opacity:1]',
    1352,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-within'],
        2000,
        [RaftDecl('--mi-toolbar-opacity', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'focus-within:[--mi-toolbar-pe:auto]',
    1353,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['focus-within'],
        2000,
        [RaftDecl('--mi-toolbar-pe', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility('focus:border-transparent', 1385, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus'],
      2000,
      [
        RaftDecl('border-top-color', _v11),
        RaftDecl('border-right-color', _v11),
        RaftDecl('border-bottom-color', _v11),
        RaftDecl('border-left-color', _v11),
      ],
    ),
  ]),
  RaftUtility('focus:flex', 1384, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus'],
      2000,
      [RaftDecl('display', CssKeyword('flex'))],
    ),
  ]),
  RaftUtility('focus:ring-0', 1386, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['focus'],
      2000,
      [RaftDecl('--tw-ring-shadow', _v18), RaftDecl('box-shadow', _v23)],
    ),
  ]),
  RaftUtility('font-bold', 840, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-font-weight', CssNum(700)),
      RaftDecl('font-weight', CssNum(700)),
    ]),
  ]),
  RaftUtility('font-card-title', 841, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-font-weight', _v481),
      RaftDecl('font-weight', _v481),
    ]),
  ]),
  RaftUtility('font-field', 842, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-font-weight', _v0),
      RaftDecl('font-weight', _v0),
    ]),
  ]),
  RaftUtility('font-heading', 786, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-family', _v482)]),
  ]),
  RaftUtility('font-medium', 843, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-font-weight', CssNum(500)),
      RaftDecl('font-weight', CssNum(500)),
    ]),
  ]),
  RaftUtility('font-mono', 787, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-family', _v131)]),
  ]),
  RaftUtility('font-normal', 844, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-font-weight', CssNum(400)),
      RaftDecl('font-weight', CssNum(400)),
    ]),
  ]),
  RaftUtility('font-sans', 788, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-family', _v34)]),
  ]),
  RaftUtility('font-semibold', 845, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-font-weight', CssNum(600)),
      RaftDecl('font-weight', CssNum(600)),
    ]),
  ]),
  RaftUtility('frame-decor-top', 631, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('background-repeat', CssKeyword('no-repeat')),
      RaftDecl('background-position', _v486),
    ]),
    RaftLayer(
      'self',
      ['width>=1024'],
      1000,
      [RaftDecl('background-image', _v487)],
    ),
  ]),
  RaftUtility('from-layer-canvas', 635, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-gradient-from', _v337),
      RaftDecl('--tw-gradient-stops', _v494),
    ]),
  ]),
  RaftUtility('gap-(--field-gap)', 479, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', _v495),
      RaftDecl('column-gap', _v495),
    ]),
  ]),
  RaftUtility('gap-(--spinner-gap)', 480, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssVar('--spinner-gap')),
      RaftDecl('column-gap', CssVar('--spinner-gap')),
    ]),
  ]),
  RaftUtility('gap-0', 481, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(0, 'px')),
      RaftDecl('column-gap', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('gap-0.5', 482, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(2, 'px')),
      RaftDecl('column-gap', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('gap-1', 483, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(4, 'px')),
      RaftDecl('column-gap', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('gap-1.5', 484, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(6, 'px')),
      RaftDecl('column-gap', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('gap-2', 485, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(8, 'px')),
      RaftDecl('column-gap', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('gap-2.5', 486, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(10, 'px')),
      RaftDecl('column-gap', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('gap-3', 487, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(12, 'px')),
      RaftDecl('column-gap', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('gap-4', 488, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(16, 'px')),
      RaftDecl('column-gap', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('gap-5', 489, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(20, 'px')),
      RaftDecl('column-gap', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('gap-[2.5px]', 490, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(2.5, 'px')),
      RaftDecl('column-gap', CssNum(2.5, 'px')),
    ]),
  ]),
  RaftUtility('gap-[3px]', 491, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(3, 'px')),
      RaftDecl('column-gap', CssNum(3, 'px')),
    ]),
  ]),
  RaftUtility('gap-[7px]', 492, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssNum(7, 'px')),
      RaftDecl('column-gap', CssNum(7, 'px')),
    ]),
  ]),
  RaftUtility('gap-[inherit]', 493, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', CssKeyword('inherit')),
      RaftDecl('column-gap', CssKeyword('inherit')),
    ]),
  ]),
  RaftUtility('gap-embedded-inset', 494, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('row-gap', _v92),
      RaftDecl('column-gap', _v92),
    ]),
  ]),
  RaftUtility('gap-x-0', 495, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(0, 'px'))]),
  ]),
  RaftUtility('gap-x-1', 496, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(4, 'px'))]),
  ]),
  RaftUtility('gap-x-1.5', 497, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(6, 'px'))]),
  ]),
  RaftUtility('gap-x-2', 498, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(8, 'px'))]),
  ]),
  RaftUtility('gap-x-2.5', 499, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(10, 'px'))]),
  ]),
  RaftUtility('gap-x-3', 500, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(12, 'px'))]),
  ]),
  RaftUtility('gap-x-4', 501, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(16, 'px'))]),
  ]),
  RaftUtility('gap-x-6', 502, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('column-gap', CssNum(24, 'px'))]),
  ]),
  RaftUtility('gap-y-0', 503, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('row-gap', CssNum(0, 'px'))]),
  ]),
  RaftUtility('gap-y-0.5', 504, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('row-gap', CssNum(2, 'px'))]),
  ]),
  RaftUtility('gap-y-1', 505, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('row-gap', CssNum(4, 'px'))]),
  ]),
  RaftUtility('gap-y-2', 506, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('row-gap', CssNum(8, 'px'))]),
  ]),
  RaftUtility('gap-y-3', 507, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('row-gap', CssNum(12, 'px'))]),
  ]),
  RaftUtility('grid', 169, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', CssKeyword('grid'))]),
  ]),
  RaftUtility('grid-cols-1', 451, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v457)]),
  ]),
  RaftUtility('grid-cols-2', 452, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v496)]),
  ]),
  RaftUtility('grid-cols-3', 453, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v394)]),
  ]),
  RaftUtility('grid-cols-[1fr_auto_1fr]', 454, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v497)]),
  ]),
  RaftUtility('grid-cols-[minmax(0,1fr)]', 455, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v110)]),
  ]),
  RaftUtility(
    'grid-cols-[minmax(0,1fr)_auto]',
    456,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v439)]),
    ],
  ),
  RaftUtility(
    'grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)]',
    457,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v498)]),
    ],
  ),
  RaftUtility(
    'grid-cols-[minmax(0,1fr)_max-content]',
    458,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('grid-template-columns', CssSeq([_v110, _v499])),
      ]),
    ],
  ),
  RaftUtility(
    'grid-cols-[minmax(88px,max-content)_minmax(0,1fr)]',
    459,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('grid-template-columns', CssSeq([_v500, _v110])),
      ]),
    ],
  ),
  RaftUtility(
    'grid-cols-[repeat(2,var(--spinner-pixel))]',
    460,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-template-columns', _v502)]),
    ],
  ),
  RaftUtility('grid-cols-subgrid', 461, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('grid-template-columns', CssKeyword('subgrid')),
    ]),
  ]),
  RaftUtility('grid-flow-col', 445, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('grid-auto-flow', CssKeyword('column')),
    ]),
  ]),
  RaftUtility('grid-rows-[minmax(0,1fr)]', 462, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-template-rows', _v110)]),
  ]),
  RaftUtility('grid-rows-subgrid', 463, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('grid-template-rows', CssKeyword('subgrid')),
    ]),
  ]),
  RaftUtility('group', -1, RaftUtilityStatus.descendant, [
    RaftLayer(
      '& .r-code-copy',
      ['hover'],
      3000,
      [RaftDecl('opacity', CssNum(0.55))],
    ),
  ]),
  RaftUtility(
    'group-data-[active=true]/inbox-item:[--inbox-item-revealed:1]',
    1160,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-active=true'],
        2000,
        [RaftDecl('--inbox-item-revealed', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[active=true]/inbox-item:opacity-100',
    1159,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-active=true'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[active=true]/inbox-item:pointer-events-auto',
    1158,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-active=true'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[dragging=true]/task-draggable:not-in-data-drag-origin:shadow-float',
    1162,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'group/task-draggable:data-dragging=true',
          'not:(:where([data-drag-origin]) *)',
        ],
        2000,
        [RaftDecl('--tw-shadow', _v413), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[dragging=true]/task-draggable:transform-none',
    1161,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/task-draggable:data-dragging=true'],
        2000,
        [RaftDecl('transform', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[drop-state=allowed]:block',
    1163,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group:data-drop-state=allowed'],
        2000,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[drop-state=allowed]:hidden',
    1164,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group:data-drop-state=allowed'],
        2000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[drop-state=blocked]:block',
    1165,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group:data-drop-state=blocked'],
        2000,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[drop-state=blocked]:hidden',
    1166,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group:data-drop-state=blocked'],
        2000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[drop-state=blocked]:text-foreground-muted',
    1167,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group:data-drop-state=blocked'],
        2000,
        [RaftDecl('color', _v100)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[invalid]/field:font-bold',
    1168,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/field:data-invalid'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(700)),
          RaftDecl('font-weight', CssNum(700)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=2xs]/avatar:-bottom-0.5',
    1170,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=2xs'],
        2000,
        [RaftDecl('bottom', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=2xs]/avatar:-right-0.5',
    1169,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=2xs'],
        2000,
        [RaftDecl('right', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=2xs]/avatar:border',
    1172,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=2xs'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-top-width', CssNum(1, 'px')),
          RaftDecl('border-right-width', CssNum(1, 'px')),
          RaftDecl('border-bottom-width', CssNum(1, 'px')),
          RaftDecl('border-left-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=2xs]/avatar:outline',
    1173,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=2xs'],
        2000,
        [
          RaftDecl('outline-style', _v469),
          RaftDecl('outline-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=2xs]/avatar:size-[7px]',
    1171,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=2xs'],
        2000,
        [
          RaftDecl('width', CssNum(7, 'px')),
          RaftDecl('height', CssNum(7, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=3xs]/avatar:-bottom-0.5',
    1175,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=3xs'],
        2000,
        [RaftDecl('bottom', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=3xs]/avatar:-right-0.5',
    1174,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=3xs'],
        2000,
        [RaftDecl('right', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=3xs]/avatar:border',
    1177,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=3xs'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-top-width', CssNum(1, 'px')),
          RaftDecl('border-right-width', CssNum(1, 'px')),
          RaftDecl('border-bottom-width', CssNum(1, 'px')),
          RaftDecl('border-left-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=3xs]/avatar:outline',
    1178,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=3xs'],
        2000,
        [
          RaftDecl('outline-style', _v469),
          RaftDecl('outline-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=3xs]/avatar:size-1.5',
    1176,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=3xs'],
        2000,
        [
          RaftDecl('width', CssNum(6, 'px')),
          RaftDecl('height', CssNum(6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=lg]/avatar:[&>svg]:block',
    2646,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/avatar:data-size=lg'],
        2001,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=lg]/avatar:[&>svg]:size-2',
    2647,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/avatar:data-size=lg'],
        2001,
        [
          RaftDecl('width', CssNum(8, 'px')),
          RaftDecl('height', CssNum(8, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=lg]/avatar:bottom-[-5px]',
    1180,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=lg'],
        2000,
        [RaftDecl('bottom', CssNum(-5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=lg]/avatar:right-[-5px]',
    1179,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=lg'],
        2000,
        [RaftDecl('right', CssNum(-5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=lg]/avatar:size-3.5',
    1181,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=lg'],
        2000,
        [
          RaftDecl('width', CssNum(14, 'px')),
          RaftDecl('height', CssNum(14, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=lg]/progress:h-2.5',
    1182,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/progress:data-size=lg'],
        2000,
        [RaftDecl('height', CssNum(10, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=md]/avatar:[&>svg]:block',
    2648,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/avatar:data-size=md'],
        2001,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=md]/avatar:[&>svg]:size-1.5',
    2649,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/avatar:data-size=md'],
        2001,
        [
          RaftDecl('width', CssNum(6, 'px')),
          RaftDecl('height', CssNum(6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=md]/avatar:size-[11px]',
    1183,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=md'],
        2000,
        [
          RaftDecl('width', CssNum(11, 'px')),
          RaftDecl('height', CssNum(11, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=md]/avatar:size-[19px]',
    1184,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=md'],
        2000,
        [
          RaftDecl('width', CssNum(19, 'px')),
          RaftDecl('height', CssNum(19, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=sm]/avatar:bottom-[-3px]',
    1186,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=sm'],
        2000,
        [RaftDecl('bottom', CssNum(-3, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=sm]/avatar:right-[-3px]',
    1185,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=sm'],
        2000,
        [RaftDecl('right', CssNum(-3, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=sm]/avatar:size-[9px]',
    1187,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=sm'],
        2000,
        [
          RaftDecl('width', CssNum(9, 'px')),
          RaftDecl('height', CssNum(9, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=sm]/meter:h-1.5',
    1188,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/meter:data-size=sm'],
        2000,
        [RaftDecl('height', CssNum(6, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=sm]/progress:h-1.5',
    1189,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/progress:data-size=sm'],
        2000,
        [RaftDecl('height', CssNum(6, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xl]/avatar:-bottom-2',
    1191,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xl'],
        2000,
        [RaftDecl('bottom', CssNum(-8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xl]/avatar:-right-2',
    1190,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xl'],
        2000,
        [RaftDecl('right', CssNum(-8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xl]/avatar:[&>svg]:block',
    2650,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/avatar:data-size=xl'],
        2001,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xl]/avatar:[&>svg]:size-2',
    2651,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/avatar:data-size=xl'],
        2001,
        [
          RaftDecl('width', CssNum(8, 'px')),
          RaftDecl('height', CssNum(8, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xl]/avatar:border-2',
    1193,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xl'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-top-width', CssNum(2, 'px')),
          RaftDecl('border-right-width', CssNum(2, 'px')),
          RaftDecl('border-bottom-width', CssNum(2, 'px')),
          RaftDecl('border-left-width', CssNum(2, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xl]/avatar:size-5',
    1192,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xl'],
        2000,
        [
          RaftDecl('width', CssNum(20, 'px')),
          RaftDecl('height', CssNum(20, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xs]/avatar:-bottom-0.5',
    1195,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xs'],
        2000,
        [RaftDecl('bottom', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xs]/avatar:-right-0.5',
    1194,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xs'],
        2000,
        [RaftDecl('right', CssNum(-2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xs]/avatar:border',
    1197,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xs'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-top-width', CssNum(1, 'px')),
          RaftDecl('border-right-width', CssNum(1, 'px')),
          RaftDecl('border-bottom-width', CssNum(1, 'px')),
          RaftDecl('border-left-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xs]/avatar:outline',
    1198,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xs'],
        2000,
        [
          RaftDecl('outline-style', _v469),
          RaftDecl('outline-width', CssNum(1, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[size=xs]/avatar:size-[7px]',
    1196,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/avatar:data-size=xs'],
        2000,
        [
          RaftDecl('width', CssNum(7, 'px')),
          RaftDecl('height', CssNum(7, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[tone=unread]/list-row:font-bold',
    1199,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/list-row:data-tone=unread'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(700)),
          RaftDecl('font-weight', CssNum(700)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[tone=unread]/sidebar-item:font-bold',
    1200,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/sidebar-item:data-tone=unread'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(700)),
          RaftDecl('font-weight', CssNum(700)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[unread=true]/inbox-item:after:block',
    1335,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['group/inbox-item:data-unread=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('display', CssKeyword('block')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[unread=true]/inbox-item:after:hidden',
    1336,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['group/inbox-item:data-unread=true'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('display', CssKeyword('none')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[unread=true]/inbox-item:font-bold',
    1201,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-unread=true'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(700)),
          RaftDecl('font-weight', CssNum(700)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-[unread=true]/inbox-item:text-foreground',
    1202,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-unread=true'],
        2000,
        [RaftDecl('color', _v99)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-active/lightbox-thumb:bg-transparent',
    1136,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/lightbox-thumb:data-active'],
        2000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-active/sidebar-item:text-sticker-ink',
    1137,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/sidebar-item:data-active'],
        2000,
        [RaftDecl('color', _v133)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-closed/action-card:pb-3',
    1138,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/action-card:data-closed'],
        2000,
        [RaftDecl('padding-bottom', CssNum(12, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-disabled/field:text-foreground-disabled',
    1139,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/field:data-disabled'],
        2000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-disabled/label:text-foreground-disabled',
    1140,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/label:data-disabled'],
        2000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-expanded/drawer-popup:overflow-y-auto',
    1141,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/drawer-popup:data-expanded'],
        2000,
        [RaftDecl('overflow-y', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-fit-collapse/fit-group:contents',
    1142,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/fit-group:data-fit-collapse'],
        2000,
        [RaftDecl('display', CssKeyword('contents'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-fit-collapse/fit-group:hidden',
    1143,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/fit-group:data-fit-collapse'],
        2000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-interactive/list-row:group-data-[tone=danger]/list-row:[&>svg]:size-4.5',
    2652,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/list-row:data-interactive', 'group/list-row:data-tone=danger'],
        3001,
        [
          RaftDecl('width', CssNum(18, 'px')),
          RaftDecl('height', CssNum(18, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-interactive/list-row:group-data-[tone=warning]/list-row:[&>svg]:size-4.5',
    2653,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['group/list-row:data-interactive', 'group/list-row:data-tone=warning'],
        3001,
        [
          RaftDecl('width', CssNum(18, 'px')),
          RaftDecl('height', CssNum(18, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-invalid/field:text-danger-strong',
    1144,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/field:data-invalid'],
        2000,
        [RaftDecl('color', _v361)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-measuring/ellipsis:hidden',
    1145,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/ellipsis:data-measuring'],
        2000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-nested-drawer-open/drawer-popup:opacity-0',
    1146,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/drawer-popup:data-nested-drawer-open'],
        2000,
        [RaftDecl('opacity', CssNum(0, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-nested-drawer-swiping/drawer-popup:opacity-100',
    1147,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/drawer-popup:data-nested-drawer-swiping'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-open/section:hidden',
    1148,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/section:data-open'],
        2000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-open/system-group:mb-0',
    1149,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/system-group:data-open'],
        2000,
        [RaftDecl('margin-bottom', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-open/system-group:pb-1.5',
    1150,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/system-group:data-open'],
        2000,
        [RaftDecl('padding-bottom', CssNum(6, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-panel-open:rotate-0',
    1151,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group:data-panel-open'],
        2000,
        [RaftDecl('rotate', CssNum(0, 'deg'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-popup-open/inbox-item:[--inbox-item-revealed:1]',
    1154,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-popup-open'],
        2000,
        [RaftDecl('--inbox-item-revealed', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-popup-open/inbox-item:opacity-100',
    1153,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-popup-open'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-popup-open/inbox-item:pointer-events-auto',
    1152,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:data-popup-open'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'group-data-read/notification-center-item:font-semibold',
    1155,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/notification-center-item:data-read'],
        2000,
        [
          RaftDecl('--tw-font-weight', CssNum(600)),
          RaftDecl('font-weight', CssNum(600)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-data-read/notification-center-item:text-foreground-muted',
    1156,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/notification-center-item:data-read'],
        2000,
        [RaftDecl('color', _v100)],
      ),
    ],
  ),
  RaftUtility(
    'group-data-swiping/drawer-popup:select-none',
    1157,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/drawer-popup:data-swiping'],
        2000,
        [
          RaftDecl('-webkit-user-select', CssKeyword('none')),
          RaftDecl('user-select', CssKeyword('none')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'group-focus-within/inbox-item:[--inbox-item-revealed:1]',
    1123,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:focus-within'],
        2000,
        [RaftDecl('--inbox-item-revealed', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'group-focus-within/inbox-item:opacity-100',
    1122,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:focus-within'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'group-focus-within/inbox-item:pointer-events-auto',
    1121,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:focus-within'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'group-focus-within/toast:[animation-play-state:paused]',
    1124,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/toast:focus-within'],
        2000,
        [RaftDecl('animation-play-state', CssKeyword('paused'))],
      ),
    ],
  ),
  RaftUtility(
    'group-hover/composer-attachment:opacity-100',
    1128,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/composer-attachment:hover'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility('group-hover/img:flex', 1129, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['group/img:hover'],
      2000,
      [RaftDecl('display', CssKeyword('flex'))],
    ),
  ]),
  RaftUtility(
    'group-hover/inbox-item:[--inbox-item-revealed:1]',
    1132,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:hover'],
        2000,
        [RaftDecl('--inbox-item-revealed', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'group-hover/inbox-item:opacity-100',
    1131,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:hover'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'group-hover/inbox-item:pointer-events-auto',
    1130,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/inbox-item:hover'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'group-hover/lightbox-thumb:bg-layer-backdrop-nested/70',
    1133,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/lightbox-thumb:hover'],
        2000,
        [RaftDecl('background-color', _v336)],
      ),
      RaftLayer(
        'self',
        ['group/lightbox-thumb:hover'],
        2000,
        [RaftDecl('background-color', _v504)],
      ),
    ],
  ),
  RaftUtility(
    'group-hover/split-action:bg-fill-subtle',
    1134,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/split-action:hover'],
        2000,
        [RaftDecl('background-color', _v107)],
      ),
    ],
  ),
  RaftUtility(
    'group-hover/toast:[animation-play-state:paused]',
    1135,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['group/toast:hover'],
        2000,
        [RaftDecl('animation-play-state', CssKeyword('paused'))],
      ),
    ],
  ),
  RaftUtility('group-hover:text-foreground', 1125, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['group:hover'], 2000, [RaftDecl('color', _v99)]),
  ]),
  RaftUtility(
    'group-hover:text-foreground/20',
    1126,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['group:hover'], 2000, [RaftDecl('color', _v99)]),
      RaftLayer('self', ['group:hover'], 2000, [RaftDecl('color', _v506)]),
    ],
  ),
  RaftUtility(
    'group-hover:text-transparent',
    1127,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['group:hover'], 2000, [RaftDecl('color', _v11)]),
    ],
  ),
  RaftUtility('group/action-card', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/attachment', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/avatar', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/avatar-group', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/banner', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/card-header', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/code-block', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/composer-attachment', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/copyable-code', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/drawer-popup', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/ellipsis', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/field', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/field-item', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/file-row', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/fit-group', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/img', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/input-group', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/label', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/lightbox-thumb', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/list-row', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/message', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/message-replies', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/meter', -1, RaftUtilityStatus.marker, []),
  RaftUtility(
    'group/notification-center-item',
    -1,
    RaftUtilityStatus.marker,
    [],
  ),
  RaftUtility('group/panel-frame', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/progress', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/section', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/section-header', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/sidebar-item', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/split-action', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/system-group', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/task-drag-overlay', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/task-draggable', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/toast', -1, RaftUtilityStatus.marker, []),
  RaftUtility('group/video', -1, RaftUtilityStatus.marker, []),
  RaftUtility('grow', 401, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-grow', CssNum(1))]),
  ]),
  RaftUtility('grow-(--fit-scroll-grow,1)', 402, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-grow', _v507)]),
  ]),
  RaftUtility('h-(--bar-button-size)', 215, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v193)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(28, 'px'))],
    ),
  ]),
  RaftUtility(
    'h-(--code-block-header-height)',
    216,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', _v508)]),
    ],
  ),
  RaftUtility(
    'h-(--collapsible-panel-height)',
    217,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', _v509)]),
    ],
  ),
  RaftUtility('h-(--drawer-content-height)', 218, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v510)]),
  ]),
  RaftUtility('h-(--frame-item-height)', 219, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v199)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('h-(--header-height)', 220, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v210)]),
  ]),
  RaftUtility('h-(--option-height)', 221, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v511)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('h-(--row-height)', 222, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v512)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('h-(--segment-size)', 223, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v83)]),
  ]),
  RaftUtility(
    'h-(--shell-header-height,var(--header-height))',
    224,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', _v513)]),
    ],
  ),
  RaftUtility('h-(--switch-height)', 225, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v57)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(22, 'px'))],
    ),
  ]),
  RaftUtility(
    'h-(--task-dnd-placeholder-height,72px)',
    226,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', _v514)]),
    ],
  ),
  RaftUtility(
    'h-(--text-callout--line-height)',
    227,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(20, 'px'))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('height', CssNum(22, 'px'))],
      ),
    ],
  ),
  RaftUtility('h-(--toast-stack-height)', 228, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v515)]),
  ]),
  RaftUtility('h-0', 229, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(0, 'px'))]),
  ]),
  RaftUtility('h-0.5', 230, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(2, 'px'))]),
  ]),
  RaftUtility('h-1', 231, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(4, 'px'))]),
  ]),
  RaftUtility('h-10', 241, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(40, 'px'))]),
  ]),
  RaftUtility('h-11', 242, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(44, 'px'))]),
  ]),
  RaftUtility('h-16', 243, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(64, 'px'))]),
  ]),
  RaftUtility('h-2', 232, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(8, 'px'))]),
  ]),
  RaftUtility('h-20', 244, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(80, 'px'))]),
  ]),
  RaftUtility('h-3', 233, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(12, 'px'))]),
  ]),
  RaftUtility('h-3.5', 234, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(14, 'px'))]),
  ]),
  RaftUtility('h-4', 235, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(16, 'px'))]),
  ]),
  RaftUtility('h-44', 245, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(176, 'px'))]),
  ]),
  RaftUtility('h-5', 236, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(20, 'px'))]),
  ]),
  RaftUtility('h-56', 246, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(224, 'px'))]),
  ]),
  RaftUtility('h-6', 237, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(24, 'px'))]),
  ]),
  RaftUtility('h-7', 238, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(28, 'px'))]),
  ]),
  RaftUtility('h-72', 247, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(288, 'px'))]),
  ]),
  RaftUtility('h-8', 239, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(32, 'px'))]),
  ]),
  RaftUtility('h-9', 240, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(36, 'px'))]),
  ]),
  RaftUtility('h-96', 248, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(384, 'px'))]),
  ]),
  RaftUtility('h-[0.75em]', 249, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(0.75, 'em'))]),
  ]),
  RaftUtility('h-[18px]', 251, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(18, 'px'))]),
  ]),
  RaftUtility('h-[22px]', 252, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(22, 'px'))]),
  ]),
  RaftUtility('h-[3px]', 250, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(3, 'px'))]),
  ]),
  RaftUtility('h-[90dvh]', 253, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(90, 'dvh'))]),
  ]),
  RaftUtility('h-[calc(100%-1lh)]', 254, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssCalc(_v516))]),
  ]),
  RaftUtility(
    'h-[calc(var(--frame-item-height)+2*var(--header-air))]',
    255,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', CssCalc(_v518))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('height', CssNum(44, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'h-[calc(var(--header-height)+env(safe-area-inset-top,0px))]',
    256,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', _v519)]),
    ],
  ),
  RaftUtility(
    'h-[min(760px,calc(100dvh-2rem))]',
    257,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('height', _v521)]),
    ],
  ),
  RaftUtility('h-auto', 258, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssKeyword('auto'))]),
  ]),
  RaftUtility('h-control', 259, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v196)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('h-control-cta', 260, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v522)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(40, 'px'))],
    ),
  ]),
  RaftUtility('h-control-embedded', 261, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v2)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(22, 'px'))],
    ),
  ]),
  RaftUtility('h-fit', 262, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v523)]),
  ]),
  RaftUtility('h-full', 263, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(100, '%'))]),
  ]),
  RaftUtility('h-lh', 264, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(1, 'lh'))]),
  ]),
  RaftUtility('h-px', 265, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', CssNum(1, 'px'))]),
  ]),
  RaftUtility('h-timeline-section', 266, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('height', _v524)]),
  ]),
  RaftUtility(
    'has-[+[data-slot=card-content]]:pb-0',
    1551,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:+data-slot=card-content'],
        2000,
        [RaftDecl('padding-bottom', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-banner-close]]:[--banner-action-end:span_2]',
    1552,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-banner-close'],
        2000,
        [RaftDecl('--banner-action-end', _v84)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-inbox-item-time]]:h-(--text-subhead--line-height)',
    1553,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-inbox-item-time'],
        2000,
        [RaftDecl('height', CssNum(20, 'px'))],
      ),
      RaftLayer(
        'self',
        ['has:>data-inbox-item-time', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('height', CssNum(22, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-inbox-item-time]]:items-baseline',
    1554,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-inbox-item-time'],
        2000,
        [RaftDecl('align-items', CssKeyword('baseline'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-popup-open]]:[--split-action-main-tint:var(--fill-subtle)]',
    1555,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-popup-open'],
        2000,
        [RaftDecl('--split-action-main-tint', _v107)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-reveal=hover]_[data-popup-open]]:[--inbox-item-revealed:1]',
    1556,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-reveal=hover data-popup-open'],
        3000,
        [RaftDecl('--inbox-item-revealed', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=banner-action],>[data-banner-close]]:py-[calc((var(--banner-button)-1lh)/2+(--spacing(1)))]',
    1557,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=banner-action>data-banner-close'],
        2000,
        [
          RaftDecl('padding-top', CssCalc(_v528)),
          RaftDecl('padding-bottom', CssCalc(_v528)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=banner-description]]:[--banner-last-row:var(--banner-desc-row,1)]',
    1558,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=banner-description'],
        2000,
        [RaftDecl('--banner-last-row', _v529)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=banner-title]]:[--banner-desc-row:2]',
    1559,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=banner-title'],
        2000,
        [RaftDecl('--banner-desc-row', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=card-leading]]:[--card-text-col:2]',
    1561,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=card-leading'],
        2000,
        [RaftDecl('--card-text-col', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=card-leading]]:[--card-trailing-col:3]',
    1562,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=card-leading'],
        2000,
        [RaftDecl('--card-trailing-col', CssNum(3))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=card-leading]]:grid-cols-[auto_minmax(0,1fr)]',
    1560,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=card-leading'],
        2000,
        [RaftDecl('grid-template-columns', _v440)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=card-leading]]:has-[>[data-slot=card-trailing]]:grid-cols-[auto_minmax(0,1fr)_auto]',
    1564,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=card-leading', 'has:>data-slot=card-trailing'],
        3000,
        [RaftDecl('grid-template-columns', _v111)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=card-trailing]]:grid-cols-[minmax(0,1fr)_auto]',
    1563,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=card-trailing'],
        2000,
        [RaftDecl('grid-template-columns', _v439)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=inbox-item-line]]:has-[>[data-reveal=hover]]:pr-(--inbox-item-actions-room,0px)',
    1565,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-reveal=hover', 'has:>data-slot=inbox-item-line'],
        3000,
        [RaftDecl('padding-right', _v530)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=message-reference-indicator],>[data-slot=message-reference-read-mark]]:inline-block',
    1568,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'has:>data-slot=message-reference-indicator>data-slot=message-reference-read-mark',
        ],
        2000,
        [RaftDecl('display', _v50)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=message-reference-indicator],>[data-slot=message-reference-read-mark]]:mr-2.5',
    1567,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'has:>data-slot=message-reference-indicator>data-slot=message-reference-read-mark',
        ],
        2000,
        [RaftDecl('margin-right', CssNum(10, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=message-reference-indicator],>[data-slot=message-reference-read-mark]]:overflow-visible',
    1569,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'has:>data-slot=message-reference-indicator>data-slot=message-reference-read-mark',
        ],
        2000,
        [
          RaftDecl('overflow-x', CssKeyword('visible')),
          RaftDecl('overflow-y', CssKeyword('visible')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=message-reference-indicator],>[data-slot=message-reference-read-mark]]:relative',
    1566,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'has:>data-slot=message-reference-indicator>data-slot=message-reference-read-mark',
        ],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=sidebar-item-meta-icon]]:items-center',
    1570,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=sidebar-item-meta-icon'],
        2000,
        [RaftDecl('align-items', CssKeyword('center'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=spinner]]:[--banner-text-col:2]',
    1573,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=spinner'],
        2000,
        [RaftDecl('--banner-text-col', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=spinner]]:grid-cols-[16px_minmax(0,1fr)]',
    1571,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=spinner'],
        2000,
        [RaftDecl('grid-template-columns', _v531)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>[data-slot=spinner]]:grid-cols-[20px_minmax(0,1fr)]',
    1572,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-slot=spinner'],
        2000,
        [RaftDecl('grid-template-columns', _v532)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>svg,>[data-slot=spinner],>[data-slot=message-reference-icon]]:px-[4.5px]',
    1578,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>svg>data-slot=spinner>data-slot=message-reference-icon'],
        2000,
        [
          RaftDecl('padding-left', CssNum(4.5, 'px')),
          RaftDecl('padding-right', CssNum(4.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[>svg]:[--banner-text-col:2]',
    1577,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>svg'],
        1001,
        [RaftDecl('--banner-text-col', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    'has-[>svg]:grid-cols-[16px_minmax(0,1fr)]',
    1574,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>svg'],
        1001,
        [RaftDecl('grid-template-columns', _v531)],
      ),
    ],
  ),
  RaftUtility(
    'has-[>svg]:grid-cols-[20px_minmax(0,1fr)]',
    1575,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>svg'],
        1001,
        [RaftDecl('grid-template-columns', _v532)],
      ),
    ],
  ),
  RaftUtility('has-[>svg]:pl-[18px]', 1576, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['has:>svg'],
      1001,
      [RaftDecl('padding-left', CssNum(18, 'px'))],
    ),
  ]),
  RaftUtility(
    'has-[[data-slot=composer-attachments-scroll-area]]:min-w-0',
    1534,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=composer-attachments-scroll-area'],
        2000,
        [RaftDecl('min-width', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=composer-attachments-scroll-area]]:p-0',
    1535,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=composer-attachments-scroll-area'],
        2000,
        [
          RaftDecl('padding-top', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
          RaftDecl('padding-bottom', CssNum(0, 'px')),
          RaftDecl('padding-left', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=file-preview]]:size-9',
    1536,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=file-preview'],
        2000,
        [
          RaftDecl('width', CssNum(36, 'px')),
          RaftDecl('height', CssNum(36, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=file-row-open]:active]:overlay-medium',
    1537,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=file-row-open+active'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=file-row-open]:focus-visible]:shadow-focus',
    1538,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=file-row-open+focus-visible'],
        3000,
        [RaftDecl('--tw-shadow', _v120), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=inbox-item-open]:focus-visible]:keyboard:before:inset-ring-2',
    2402,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'has:data-slot=inbox-item-open+focus-visible',
          'not:in:root+data-input-modality=pointer',
        ],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-shadow', _v126),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=inbox-item-open]:focus-visible]:keyboard:before:inset-ring-foreground',
    2403,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'has:data-slot=inbox-item-open+focus-visible',
          'not:in:root+data-input-modality=pointer',
        ],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-color', _v99),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=input-group-control]:disabled]:[--ig-addon-fg:var(--foreground-disabled)]',
    1542,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=input-group-control+disabled'],
        3000,
        [RaftDecl('--ig-addon-fg', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=input-group-control]:disabled]:[--ig-text-fg:var(--foreground-disabled)]',
    1543,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=input-group-control+disabled'],
        3000,
        [RaftDecl('--ig-text-fg', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=input-group-control]:disabled]:bg-fill-muted',
    1541,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=input-group-control+disabled'],
        3000,
        [RaftDecl('background-color', _v209)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=input-group-control]:disabled]:border-line-hairline',
    1540,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=input-group-control+disabled'],
        3000,
        [
          RaftDecl('border-top-color', _v239),
          RaftDecl('border-right-color', _v239),
          RaftDecl('border-bottom-color', _v239),
          RaftDecl('border-left-color', _v239),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=input-group-control]:disabled]:cursor-not-allowed',
    1539,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=input-group-control+disabled'],
        3000,
        [RaftDecl('cursor', _v291)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=input-group-control][data-invalid]]:border-danger-strong',
    1544,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=input-group-control+data-invalid'],
        3000,
        [
          RaftDecl('border-top-color', _v361),
          RaftDecl('border-right-color', _v361),
          RaftDecl('border-bottom-color', _v361),
          RaftDecl('border-left-color', _v361),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=message-multi-select-checkbox][data-checked]]:[--mi-row-fill:var(--info-soft)]',
    1545,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-multi-select-checkbox+data-checked'],
        3000,
        [RaftDecl('--mi-row-fill', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=message-multi-select-checkbox][data-checked]]:hover:[--mi-row-fill:var(--info-soft)]',
    1546,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-multi-select-checkbox+data-checked', 'hover'],
        4000,
        [RaftDecl('--mi-row-fill', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=sortable-composer-attachments-list]]:min-w-0',
    1547,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=sortable-composer-attachments-list'],
        2000,
        [RaftDecl('min-width', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[[data-slot=sortable-composer-attachments-list]]:pt-0',
    1548,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=sortable-composer-attachments-list'],
        2000,
        [RaftDecl('padding-top', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-[strong]:text-foreground',
    1549,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['has:strong'], 1001, [RaftDecl('color', _v99)]),
    ],
  ),
  RaftUtility('has-[svg]:px-0', 1550, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['has:svg'],
      1001,
      [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'has-data-[icon=inline-end]:pr-2.5',
    1502,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-icon=inline-end'],
        2000,
        [RaftDecl('padding-right', CssNum(10, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[icon=inline-end]:pr-3.5',
    1503,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-icon=inline-end'],
        2000,
        [RaftDecl('padding-right', CssNum(14, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[icon=inline-start]:pl-2.5',
    1504,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-icon=inline-start'],
        2000,
        [RaftDecl('padding-left', CssNum(10, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[icon=inline-start]:pl-3.5',
    1505,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-icon=inline-start'],
        2000,
        [RaftDecl('padding-left', CssNum(14, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[input-group-trim=inline-end]:[--ig-control-pr:0]',
    1506,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-input-group-trim=inline-end'],
        2000,
        [RaftDecl('--ig-control-pr', CssNum(0))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=composer-attachments-scroll-area]:block',
    1508,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=composer-attachments-scroll-area'],
        2000,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=composer-attachments-scroll-area]:relative',
    1507,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=composer-attachments-scroll-area'],
        2000,
        [RaftDecl('position', CssKeyword('relative'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=file-preview]:bg-transparent',
    1511,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=file-preview'],
        2000,
        [RaftDecl('background-color', _v11)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=file-preview]:border-0',
    1510,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=file-preview'],
        2000,
        [
          RaftDecl('border-top-style', _v12),
          RaftDecl('border-right-style', _v12),
          RaftDecl('border-bottom-style', _v12),
          RaftDecl('border-left-style', _v12),
          RaftDecl('border-top-width', CssNum(0, 'px')),
          RaftDecl('border-right-width', CssNum(0, 'px')),
          RaftDecl('border-bottom-width', CssNum(0, 'px')),
          RaftDecl('border-left-width', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=file-preview]:overflow-visible',
    1509,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=file-preview'],
        2000,
        [
          RaftDecl('overflow-x', CssKeyword('visible')),
          RaftDecl('overflow-y', CssKeyword('visible')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-leading]:grid-cols-[auto_minmax(0,1fr)_auto]',
    1512,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-leading'],
        2000,
        [RaftDecl('grid-template-columns', _v111)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-line]:@container/inbox-item-row',
    1513,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-line'],
        2000,
        [RaftDecl('container-type', _v80), RaftDecl('container-name', _v533)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-line]:[--inbox-item-content-end:-1]',
    1514,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-line'],
        2000,
        [RaftDecl('--inbox-item-content-end', CssNum(-1))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-line]:hover:[--inbox-item-time-display:inline]',
    1515,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-line', 'hover'],
        3000,
        [RaftDecl('--inbox-item-time-display', CssKeyword('inline'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-line]:keyboard:focus-within:[--inbox-item-time-display:inline]',
    2401,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'focus-within',
          'has:data-slot=inbox-item-line',
          'not:in:root+data-input-modality=pointer',
        ],
        3000,
        [RaftDecl('--inbox-item-time-display', CssKeyword('inline'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-line]:pointer-coarse:[--inbox-item-actions-room:--spacing(11)]',
    2276,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-line', 'pointer-coarse'],
        2000,
        [RaftDecl('--inbox-item-actions-room', CssNum(44, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-line]:pointer-fine:[:focus-within,[data-active=true],[data-popup-open],:has([data-popup-open])]:[--inbox-item-actions-room:--spacing(10)]',
    2535,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'has:data-slot=inbox-item-line',
          'is(:focus-within, [data-active=true], [data-popup-open], :has([data-popup-open]))',
          'pointer-fine',
        ],
        3000,
        [RaftDecl('--inbox-item-actions-room', CssNum(40, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-line]:pointer-fine:hover:[--inbox-item-actions-room:--spacing(10)]',
    2296,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-line', 'hover', 'pointer-fine'],
        3000,
        [RaftDecl('--inbox-item-actions-room', CssNum(40, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-selection]:grid-cols-[auto_minmax(0,1fr)_auto]',
    1516,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-selection'],
        2000,
        [RaftDecl('grid-template-columns', _v111)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=inbox-item-selection]:has-data-[slot=inbox-item-leading]:grid-cols-[auto_auto_minmax(0,1fr)_auto]',
    1517,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'has:data-slot=inbox-item-leading',
          'has:data-slot=inbox-item-selection',
        ],
        3000,
        [RaftDecl('grid-template-columns', _v534)],
      ),
    ],
  ),
  RaftUtility('has-data-[slot=kbd]:pr-2.5', 1521, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['has:data-slot=kbd'],
      2000,
      [RaftDecl('padding-right', CssNum(10, 'px'))],
    ),
  ]),
  RaftUtility('has-data-[slot=kbd]:py-1', 1520, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['has:data-slot=kbd'],
      2000,
      [
        RaftDecl('padding-top', CssNum(4, 'px')),
        RaftDecl('padding-bottom', CssNum(4, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'has-data-[slot=message-item-delegated-by-button]:max-w-[45%]',
    1524,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-delegated-by-button'],
        2000,
        [RaftDecl('max-width', CssNum(45, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-item-delegated-by-button]:whitespace-pre',
    1525,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-delegated-by-button'],
        2000,
        [RaftDecl('white-space', CssKeyword('pre'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-item-delegated-by-name]:max-w-[45%]',
    1526,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-delegated-by-name'],
        2000,
        [RaftDecl('max-width', CssNum(45, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-item-delegated-by-name]:whitespace-pre',
    1527,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-delegated-by-name'],
        2000,
        [RaftDecl('white-space', CssKeyword('pre'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-item-delegated-by]:[--mi-owner-basis:3rem]',
    1522,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-delegated-by'],
        2000,
        [RaftDecl('--mi-owner-basis', CssNum(48, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-item-delegated-by]:[--mi-owner-flex:1_0]',
    1523,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-delegated-by'],
        2000,
        [RaftDecl('--mi-owner-flex', _v535)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-item-search-match]:[--mi-row-fill:var(--info-soft)]',
    1528,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-search-match'],
        2000,
        [RaftDecl('--mi-row-fill', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-item-search-match]:hover:[--mi-row-fill:var(--info-soft)]',
    1529,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-item-search-match', 'hover'],
        3000,
        [RaftDecl('--mi-row-fill', _v294)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-quoted-preview-author-delegated-by]:flex-wrap',
    1530,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-quoted-preview-author-delegated-by'],
        2000,
        [RaftDecl('flex-wrap', CssKeyword('wrap'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=message-reaction-error-indicator]:bg-warning-soft',
    1531,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=message-reaction-error-indicator'],
        2000,
        [RaftDecl('background-color', _v359)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=notification-center-item-icon]:before:left-[63px]',
    1532,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['has:data-slot=notification-center-item-icon'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', CssNum(63, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-data-[slot=sortable-composer-attachments-list]:block',
    1533,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=sortable-composer-attachments-list'],
        2000,
        [RaftDecl('display', CssKeyword('block'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-disabled:cursor-not-allowed',
    1489,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-disabled'],
        2000,
        [RaftDecl('cursor', _v291)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-disabled:text-foreground-disabled',
    1490,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-disabled'],
        2000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-invalid:border-danger-strong',
    1491,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-invalid'],
        2000,
        [
          RaftDecl('border-top-color', _v361),
          RaftDecl('border-right-color', _v361),
          RaftDecl('border-bottom-color', _v361),
          RaftDecl('border-left-color', _v361),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:[--mi-ct-color:var(--foreground-hint)]',
    1495,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('--mi-ct-color', _v36)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:[--mi-header-mask:linear-gradient(to_left,transparent_calc(var(--mi-toolbar-width)+8px),black_calc(var(--mi-toolbar-width)+20px))]',
    1496,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('--mi-header-mask', _v480)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:[--mi-row-fill:var(--fill-subtle)]',
    1497,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('--mi-row-fill', _v107)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:[--mi-toolbar-opacity:1]',
    1498,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('--mi-toolbar-opacity', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:[--mi-toolbar-pe:auto]',
    1499,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('--mi-toolbar-pe', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:opacity-100',
    1494,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('opacity', CssNum(100, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:overlay-subtle',
    1493,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('background-image', _v225)],
      ),
    ],
  ),
  RaftUtility(
    'has-data-popup-open:pointer-events-auto',
    1492,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-popup-open'],
        2000,
        [RaftDecl('pointer-events', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility('has-disabled:bg-fill-muted', 1488, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['has:disabled'],
      2000,
      [RaftDecl('background-color', _v209)],
    ),
  ]),
  RaftUtility(
    'has-disabled:border-line-hairline',
    1487,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:disabled'],
        2000,
        [
          RaftDecl('border-top-color', _v239),
          RaftDecl('border-right-color', _v239),
          RaftDecl('border-bottom-color', _v239),
          RaftDecl('border-left-color', _v239),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-focus-visible:keyboard:inset-ring-2',
    2399,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [
          RaftDecl('--tw-inset-ring-shadow', _v126),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'has-focus-visible:keyboard:inset-ring-foreground',
    2400,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('--tw-inset-ring-color', _v99)],
      ),
    ],
  ),
  RaftUtility(
    'has-focus-visible:shadow-focus',
    1486,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:focus-visible'],
        2000,
        [RaftDecl('--tw-shadow', _v120), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('hidden', 170, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', CssKeyword('none'))]),
  ]),
  RaftUtility(
    'hover:*:data-[slot=checkbox-indicator-graphic]:text-foreground/20',
    1973,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="checkbox-indicator-graphic"]',
        ['hover'],
        3000,
        [RaftDecl('color', _v99)],
      ),
      RaftLayer(
        ':is(& > *)[data-slot="checkbox-indicator-graphic"]',
        ['hover'],
        3000,
        [RaftDecl('color', _v506)],
      ),
    ],
  ),
  RaftUtility(
    'hover:[--mi-ct-color:var(--foreground-hint)]',
    1370,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['hover'], 2000, [RaftDecl('--mi-ct-color', _v36)]),
    ],
  ),
  RaftUtility(
    'hover:[--mi-header-mask:linear-gradient(to_left,transparent_calc(var(--mi-toolbar-width)+8px),black_calc(var(--mi-toolbar-width)+20px))]',
    1371,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['hover'], 2000, [RaftDecl('--mi-header-mask', _v480)]),
    ],
  ),
  RaftUtility(
    'hover:[--mi-toolbar-opacity:1]',
    1372,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover'],
        2000,
        [RaftDecl('--mi-toolbar-opacity', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'hover:[--mi-toolbar-pe:auto]',
    1373,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover'],
        2000,
        [RaftDecl('--mi-toolbar-pe', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'hover:before:bg-foreground-muted',
    1382,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['hover'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v100),
        ],
      ),
    ],
  ),
  RaftUtility('hover:bg-brand-soft', 1355, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-color', _v260)]),
  ]),
  RaftUtility('hover:bg-fill-frame-medium', 1356, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-color', _v25)]),
  ]),
  RaftUtility('hover:bg-fill-medium', 1357, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-color', _v98)]),
  ]),
  RaftUtility('hover:bg-fill-subtle', 1358, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-color', _v107)]),
  ]),
  RaftUtility('hover:bg-ink-8', 1359, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-color', _v536)]),
  ]),
  RaftUtility('hover:bg-none', 1361, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['hover'],
      2000,
      [RaftDecl('background-image', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('hover:bg-transparent', 1360, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-color', _v11)]),
  ]),
  RaftUtility(
    'hover:border-sticker-paper/80',
    1354,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover'],
        2000,
        [
          RaftDecl('border-top-color', _v352),
          RaftDecl('border-right-color', _v352),
          RaftDecl('border-bottom-color', _v352),
          RaftDecl('border-left-color', _v352),
        ],
      ),
      RaftLayer(
        'self',
        ['hover'],
        2000,
        [
          RaftDecl('border-top-color', _v538),
          RaftDecl('border-right-color', _v538),
          RaftDecl('border-bottom-color', _v538),
          RaftDecl('border-left-color', _v538),
        ],
      ),
    ],
  ),
  RaftUtility(
    'hover:data-checked:shadow-none',
    1656,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-checked', 'hover'],
        3000,
        [RaftDecl('--tw-shadow', _v24), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility(
    'hover:data-indeterminate:shadow-none',
    1722,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-indeterminate', 'hover'],
        3000,
        [RaftDecl('--tw-shadow', _v24), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('hover:decoration-current', 1369, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['hover'],
      2000,
      [RaftDecl('text-decoration-color', _v16)],
    ),
  ]),
  RaftUtility('hover:overlay-medium', 1362, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-image', _v243)]),
  ]),
  RaftUtility(
    'hover:overlay-sticker-medium',
    1363,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['hover'], 2000, [RaftDecl('background-image', _v262)]),
    ],
  ),
  RaftUtility('hover:overlay-subtle', 1364, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('background-image', _v225)]),
  ]),
  RaftUtility(
    'hover:text-[color-mix(in_oklab,var(--foreground-link)_80%,var(--foreground))]',
    1365,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['hover'], 2000, [RaftDecl('color', _v461)]),
      RaftLayer('self', ['hover'], 2000, [RaftDecl('color', _v540)]),
    ],
  ),
  RaftUtility('hover:text-foreground', 1366, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('color', _v99)]),
  ]),
  RaftUtility('hover:text-white', 1367, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['hover'], 2000, [RaftDecl('color', _v470)]),
  ]),
  RaftUtility('hover:underline', 1368, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['hover'],
      2000,
      [RaftDecl('text-decoration-line', CssKeyword('underline'))],
    ),
  ]),
  RaftUtility('image-transparency-bg', 570, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--checker-cell', _v543),
      RaftDecl('background-color', _v545),
      RaftDecl('background-image', _v555),
      RaftDecl('background-position', _v560),
      RaftDecl('background-size', _v561),
    ]),
    RaftLayer('self', [], 1000, [
      RaftDecl('background-color', CssColor(0xFFFFFFFF)),
      RaftDecl('background-image', _v569),
      RaftDecl('background-position', _v560),
      RaftDecl('background-size', _v561),
    ]),
  ]),
  RaftUtility(
    'in-data-[disabled=true]:text-foreground-disabled',
    1468,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-disabled=true'],
        1000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[slot=message-action-card-header-description]:inline',
    1470,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=message-action-card-header-description'],
        1000,
        [RaftDecl('display', CssKeyword('inline'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[slot=message-action-card-header-description]:mt-0',
    1469,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=message-action-card-header-description'],
        1000,
        [RaftDecl('margin-top', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[slot=system-message-group-panel]:py-1.5',
    1471,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=system-message-group-panel'],
        1000,
        [
          RaftDecl('padding-top', CssNum(6, 'px')),
          RaftDecl('padding-bottom', CssNum(6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[slot=tooltip-content]:shadow-[inset_0_0_0_1px_color-mix(in_oklch,var(--foreground-on-hud)_70%,transparent)]',
    1473,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=tooltip-content'],
        1000,
        [RaftDecl('--tw-shadow', _v571), RaftDecl('box-shadow', _v23)],
      ),
      RaftLayer(
        'self',
        ['ancestor:data-slot=tooltip-content'],
        1000,
        [RaftDecl('--tw-shadow', _v575)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[slot=tooltip-content]:text-foreground-on-hud/70',
    1472,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-slot=tooltip-content'],
        1000,
        [RaftDecl('color', _v256)],
      ),
      RaftLayer(
        'self',
        ['ancestor:data-slot=tooltip-content'],
        1000,
        [RaftDecl('color', _v576)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[state=idle]:opacity-0',
    1474,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-state=idle'],
        1000,
        [RaftDecl('opacity', CssNum(0, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[state=pulling]:opacity-(--pull-progress)',
    1475,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-state=pulling'],
        1000,
        [RaftDecl('opacity', _v577)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[state=pulling]:transition-none',
    1476,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-state=pulling'],
        1000,
        [RaftDecl('transition-property', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement\$=right]:left-auto',
    1477,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement\$=right'],
        1000,
        [RaftDecl('left', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement\$=right]:mx-0',
    1478,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement\$=right'],
        1000,
        [
          RaftDecl('margin-left', CssNum(0, 'px')),
          RaftDecl('margin-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement^=top]:[--toast-peek-dir:1]',
    1482,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement^=top'],
        1000,
        [RaftDecl('--toast-peek-dir', CssNum(1))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement^=top]:[--toast-y:calc(var(--toast-offset-y)+(var(--toast-index)*var(--toast-gap))+var(--toast-swipe-movement-y))]',
    1483,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement^=top'],
        1000,
        [RaftDecl('--toast-y', CssCalc(_v579))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement^=top]:before:bottom-full',
    1485,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['ancestor:data-toast-placement^=top'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('bottom', CssNum(100, '%')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement^=top]:before:top-auto',
    1484,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['ancestor:data-toast-placement^=top'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssKeyword('auto')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement^=top]:bottom-auto',
    1480,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement^=top'],
        1000,
        [RaftDecl('bottom', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement^=top]:origin-top',
    1481,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement^=top'],
        1000,
        [RaftDecl('transform-origin', CssKeyword('top'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-[toast-placement^=top]:top-0',
    1479,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-toast-placement^=top'],
        1000,
        [RaftDecl('top', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-disabled:text-foreground-disabled',
    1446,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-disabled'],
        1000,
        [RaftDecl('color', _v290)],
      ),
    ],
  ),
  RaftUtility('in-data-fit-collapse:block', 1447, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-collapse'],
      1000,
      [RaftDecl('display', CssKeyword('block'))],
    ),
  ]),
  RaftUtility(
    'in-data-fit-collapse:data-open:absolute',
    1746,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-collapse', 'data-open'],
        2000,
        [RaftDecl('position', CssKeyword('absolute'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-fit-collapse:data-open:min-w-0',
    1747,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-collapse', 'data-open'],
        2000,
        [RaftDecl('min-width', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-fit-collapse:focus-within:absolute',
    1450,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-collapse', 'focus-within'],
        2000,
        [RaftDecl('position', CssKeyword('absolute'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-fit-collapse:focus-within:min-w-0',
    1451,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-collapse', 'focus-within'],
        2000,
        [RaftDecl('min-width', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'in-data-fit-collapse:inline-flex',
    1448,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-collapse'],
        1000,
        [RaftDecl('display', _v38)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-fit-collapse:not-data-open:not-focus-within:hidden',
    1449,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-collapse', 'not:data-open', 'not:focus-within'],
        3000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility('in-data-fit-label:contents', 1453, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-label'],
      1000,
      [RaftDecl('display', CssKeyword('contents'))],
    ),
  ]),
  RaftUtility('in-data-fit-label:hidden', 1454, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-label'],
      1000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('in-data-fit-label:px-0', 1456, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-label'],
      1000,
      [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('in-data-fit-label:sr-only', 1452, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-label'],
      1000,
      [
        RaftDecl('position', CssKeyword('absolute')),
        RaftDecl('width', CssNum(1, 'px')),
        RaftDecl('height', CssNum(1, 'px')),
        RaftDecl('padding-top', CssNum(0)),
        RaftDecl('padding-right', CssNum(0)),
        RaftDecl('padding-bottom', CssNum(0)),
        RaftDecl('padding-left', CssNum(0)),
        RaftDecl('margin-top', CssNum(-1, 'px')),
        RaftDecl('margin-right', CssNum(-1, 'px')),
        RaftDecl('margin-bottom', CssNum(-1, 'px')),
        RaftDecl('margin-left', CssNum(-1, 'px')),
        RaftDecl('overflow-x', CssKeyword('hidden')),
        RaftDecl('overflow-y', CssKeyword('hidden')),
        RaftDecl('clip-path', _v82),
        RaftDecl('white-space', CssKeyword('nowrap')),
        RaftDecl('border-top-width', CssNum(0)),
        RaftDecl('border-right-width', CssNum(0)),
        RaftDecl('border-bottom-width', CssNum(0)),
        RaftDecl('border-left-width', CssNum(0)),
      ],
    ),
  ]),
  RaftUtility('in-data-fit-label:w-8', 1455, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-label'],
      1000,
      [RaftDecl('width', CssNum(32, 'px'))],
    ),
  ]),
  RaftUtility('in-data-fit-plus:block', 1458, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-plus'],
      1000,
      [RaftDecl('display', CssKeyword('block'))],
    ),
  ]),
  RaftUtility('in-data-fit-plus:hidden', 1459, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-plus'],
      1000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('in-data-fit-plus:px-0', 1461, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-plus'],
      1000,
      [
        RaftDecl('padding-left', CssNum(0, 'px')),
        RaftDecl('padding-right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('in-data-fit-plus:sr-only', 1457, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-plus'],
      1000,
      [
        RaftDecl('position', CssKeyword('absolute')),
        RaftDecl('width', CssNum(1, 'px')),
        RaftDecl('height', CssNum(1, 'px')),
        RaftDecl('padding-top', CssNum(0)),
        RaftDecl('padding-right', CssNum(0)),
        RaftDecl('padding-bottom', CssNum(0)),
        RaftDecl('padding-left', CssNum(0)),
        RaftDecl('margin-top', CssNum(-1, 'px')),
        RaftDecl('margin-right', CssNum(-1, 'px')),
        RaftDecl('margin-bottom', CssNum(-1, 'px')),
        RaftDecl('margin-left', CssNum(-1, 'px')),
        RaftDecl('overflow-x', CssKeyword('hidden')),
        RaftDecl('overflow-y', CssKeyword('hidden')),
        RaftDecl('clip-path', _v82),
        RaftDecl('white-space', CssKeyword('nowrap')),
        RaftDecl('border-top-width', CssNum(0)),
        RaftDecl('border-right-width', CssNum(0)),
        RaftDecl('border-bottom-width', CssNum(0)),
        RaftDecl('border-left-width', CssNum(0)),
      ],
    ),
  ]),
  RaftUtility('in-data-fit-plus:w-8', 1460, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['ancestor:data-fit-plus'],
      1000,
      [RaftDecl('width', CssNum(32, 'px'))],
    ),
  ]),
  RaftUtility(
    'in-data-stacked:active:bg-layer-card',
    1466,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'ancestor:data-stacked'],
        2000,
        [RaftDecl('background-color', _v338)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-stacked:active:overlay-medium',
    1467,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'ancestor:data-stacked'],
        2000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-stacked:bg-layer-card',
    1463,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-stacked'],
        1000,
        [RaftDecl('background-color', _v338)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-stacked:border-line-strong',
    1462,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-stacked'],
        1000,
        [
          RaftDecl('border-top-color', _v363),
          RaftDecl('border-right-color', _v363),
          RaftDecl('border-bottom-color', _v363),
          RaftDecl('border-left-color', _v363),
        ],
      ),
    ],
  ),
  RaftUtility(
    'in-data-stacked:hover:bg-layer-card',
    1464,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-stacked', 'hover'],
        2000,
        [RaftDecl('background-color', _v338)],
      ),
    ],
  ),
  RaftUtility(
    'in-data-stacked:hover:overlay-medium',
    1465,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-stacked', 'hover'],
        2000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility('inert:invisible', 1445, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['is([inert], [inert] *)'],
      2000,
      [RaftDecl('visibility', CssKeyword('hidden'))],
    ),
  ]),
  RaftUtility('inline', 171, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', CssKeyword('inline'))]),
  ]),
  RaftUtility('inline-block', 172, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', _v50)]),
  ]),
  RaftUtility('inline-flex', 173, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', _v38)]),
  ]),
  RaftUtility('inline-grid', 174, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('display', _v580)]),
  ]),
  RaftUtility('inset-0', 16, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('top', CssNum(0, 'px')),
      RaftDecl('right', CssNum(0, 'px')),
      RaftDecl('bottom', CssNum(0, 'px')),
      RaftDecl('left', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('inset-auto', 17, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('top', CssKeyword('auto')),
      RaftDecl('right', CssKeyword('auto')),
      RaftDecl('bottom', CssKeyword('auto')),
      RaftDecl('left', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('inset-ring', 928, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-inset-ring-shadow', _v447),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('inset-ring-0', 929, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-inset-ring-shadow', _v292),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('inset-ring-[1.5px]', 930, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-inset-ring-shadow', _v132),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('inset-ring-line-hairline', 934, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--tw-inset-ring-color', _v239)]),
  ]),
  RaftUtility('inset-ring-line-seam', 935, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--tw-inset-ring-color', _v299)]),
  ]),
  RaftUtility('inset-ring-sticker-ink', 936, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--tw-inset-ring-color', _v133)]),
  ]),
  RaftUtility('inset-s-0', 22, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('left', CssNum(0, 'px'))]),
  ]),
  RaftUtility('inset-x-0', 18, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('left', CssNum(0, 'px')),
      RaftDecl('right', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('inset-x-4', 19, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('left', CssNum(16, 'px')),
      RaftDecl('right', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('inset-x-6', 20, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('left', CssNum(24, 'px')),
      RaftDecl('right', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('inset-y-0', 21, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('top', CssNum(0, 'px')),
      RaftDecl('bottom', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('invisible', 9, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('visibility', CssKeyword('hidden'))]),
  ]),
  RaftUtility('isolate', 65, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('isolation', CssKeyword('isolate'))]),
  ]),
  RaftUtility('items-baseline', 470, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('align-items', CssKeyword('baseline')),
    ]),
  ]),
  RaftUtility('items-center', 471, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('align-items', CssKeyword('center')),
    ]),
  ]),
  RaftUtility('items-end', 472, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('align-items', CssKeyword('flex-end')),
    ]),
  ]),
  RaftUtility('items-start', 473, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('align-items', _v53)]),
  ]),
  RaftUtility('items-stretch', 474, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('align-items', CssKeyword('stretch')),
    ]),
  ]),
  RaftUtility('justify-between', 475, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('justify-content', _v1)]),
  ]),
  RaftUtility('justify-center', 476, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('justify-content', CssKeyword('center')),
    ]),
  ]),
  RaftUtility('justify-end', 477, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('justify-content', CssKeyword('flex-end')),
    ]),
  ]),
  RaftUtility('justify-self-end', 512, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('justify-self', CssKeyword('flex-end')),
    ]),
  ]),
  RaftUtility('justify-self-start', 513, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('justify-self', _v53)]),
  ]),
  RaftUtility('justify-start', 478, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('justify-content', _v53)]),
  ]),
  RaftUtility(
    'keyboard:has-focus-visible:shadow-[inset_0_0_0_2px_var(--foreground)]',
    2398,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:focus-visible', 'not:in:root+data-input-modality=pointer'],
        2000,
        [RaftDecl('--tw-shadow', _v581), RaftDecl('box-shadow', _v23)],
      ),
    ],
  ),
  RaftUtility('last:[&>td]:border-b-0', 2671, RaftUtilityStatus.descendant, [
    RaftLayer(
      '& > td',
      ['last-child'],
      2001,
      [
        RaftDecl('border-bottom-style', _v12),
        RaftDecl('border-bottom-width', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('last:mb-0', 1346, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['last-child'],
      2000,
      [RaftDecl('margin-bottom', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility('last:pb-4', 1347, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['last-child'],
      2000,
      [RaftDecl('padding-bottom', CssNum(16, 'px'))],
    ),
  ]),
  RaftUtility('leading-10', 829, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(40, 'px')),
      RaftDecl('line-height', CssNum(40, 'px')),
    ]),
  ]),
  RaftUtility('leading-12', 830, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(48, 'px')),
      RaftDecl('line-height', CssNum(48, 'px')),
    ]),
  ]),
  RaftUtility('leading-14', 831, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(56, 'px')),
      RaftDecl('line-height', CssNum(56, 'px')),
    ]),
  ]),
  RaftUtility('leading-16', 832, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(64, 'px')),
      RaftDecl('line-height', CssNum(64, 'px')),
    ]),
  ]),
  RaftUtility('leading-4', 824, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(16, 'px')),
      RaftDecl('line-height', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('leading-5', 825, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(20, 'px')),
      RaftDecl('line-height', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('leading-6', 826, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(24, 'px')),
      RaftDecl('line-height', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('leading-7', 827, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(28, 'px')),
      RaftDecl('line-height', CssNum(28, 'px')),
    ]),
  ]),
  RaftUtility('leading-8', 828, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(32, 'px')),
      RaftDecl('line-height', CssNum(32, 'px')),
    ]),
  ]),
  RaftUtility('leading-[1.2em]', 833, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(1.2, 'em')),
      RaftDecl('line-height', CssNum(1.2, 'em')),
    ]),
  ]),
  RaftUtility('leading-[1.3em]', 834, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(1.3, 'em')),
      RaftDecl('line-height', CssNum(1.3, 'em')),
    ]),
  ]),
  RaftUtility('leading-[1.4]', 835, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(1.4)),
      RaftDecl('line-height', CssNum(1.4)),
    ]),
  ]),
  RaftUtility('leading-[inherit]', 836, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssKeyword('inherit')),
      RaftDecl('line-height', CssKeyword('inherit')),
    ]),
  ]),
  RaftUtility(
    'leading-[var(--chip-line-height,calc(var(--text-body--line-height)-2px))]',
    837,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-leading', _v582),
        RaftDecl('line-height', _v582),
      ]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--tw-leading', _v583), RaftDecl('line-height', _v583)],
      ),
    ],
  ),
  RaftUtility('leading-none', 838, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(1)),
      RaftDecl('line-height', CssNum(1)),
    ]),
  ]),
  RaftUtility('leading-tight', 839, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-leading', CssNum(1.25)),
      RaftDecl('line-height', CssNum(1.25)),
    ]),
  ]),
  RaftUtility('left-(--drawer-inset)', 61, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('left', _v151)]),
  ]),
  RaftUtility('left-0', 62, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('left', CssNum(0, 'px'))]),
  ]),
  RaftUtility('left-1.5', 63, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('left', CssNum(6, 'px'))]),
  ]),
  RaftUtility('left-1/2', 64, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('left', CssNum(50, '%'))]),
  ]),
  RaftUtility(
    'line-clamp-(--ellipsis-lines)',
    159,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('overflow-x', CssKeyword('hidden')),
        RaftDecl('overflow-y', CssKeyword('hidden')),
        RaftDecl('display', _v584),
        RaftDecl('-webkit-box-orient', CssKeyword('vertical')),
        RaftDecl('-webkit-line-clamp', _v585),
      ]),
    ],
  ),
  RaftUtility('line-clamp-1', 160, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('hidden')),
      RaftDecl('overflow-y', CssKeyword('hidden')),
      RaftDecl('display', _v584),
      RaftDecl('-webkit-box-orient', CssKeyword('vertical')),
      RaftDecl('-webkit-line-clamp', CssNum(1)),
    ]),
  ]),
  RaftUtility('line-clamp-2', 161, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('hidden')),
      RaftDecl('overflow-y', CssKeyword('hidden')),
      RaftDecl('display', _v584),
      RaftDecl('-webkit-box-orient', CssKeyword('vertical')),
      RaftDecl('-webkit-line-clamp', CssNum(2)),
    ]),
  ]),
  RaftUtility('line-clamp-3', 162, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('hidden')),
      RaftDecl('overflow-y', CssKeyword('hidden')),
      RaftDecl('display', _v584),
      RaftDecl('-webkit-box-orient', CssKeyword('vertical')),
      RaftDecl('-webkit-line-clamp', CssNum(3)),
    ]),
  ]),
  RaftUtility('line-clamp-none', 163, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('visible')),
      RaftDecl('overflow-y', CssKeyword('visible')),
      RaftDecl('display', CssKeyword('block')),
      RaftDecl('-webkit-box-orient', _v586),
      RaftDecl('-webkit-line-clamp', CssKeyword('unset')),
    ]),
  ]),
  RaftUtility('list-cell', 1098, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--list-cell', CssNum(1))]),
    RaftLayer(
      '::before',
      ['data-located'],
      2001,
      [RaftDecl('--located-tint', _v391), RaftDecl('animation', _v589)],
    ),
    RaftLayer(
      '::before',
      [
        'data-located',
        'not:( :active, [data-selected]:not([data-selected="false"]), [data-active]:not([data-active="false"]), [aria-selected="true"], [aria-current]:not([aria-current="false"]), [data-popup-open] )',
      ],
      4001,
      [RaftDecl('background-image', _v590)],
    ),
    RaftLayer(
      '::before',
      ['data-located=held'],
      2001,
      [RaftDecl('animation', _v592)],
    ),
  ]),
  RaftUtility('list-decimal', 442, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('list-style-type', CssKeyword('decimal')),
    ]),
  ]),
  RaftUtility('list-disc', 443, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('list-style-type', CssKeyword('disc')),
    ]),
  ]),
  RaftUtility('m-0', 105, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(0, 'px')),
      RaftDecl('margin-right', CssNum(0, 'px')),
      RaftDecl('margin-bottom', CssNum(0, 'px')),
      RaftDecl('margin-left', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('mask-(--mi-header-mask,none)', 638, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('mask-image', _v593)]),
  ]),
  RaftUtility('mask-fade-b', 639, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('mask-image', _v595)]),
  ]),
  RaftUtility('mask-fade-x', 637, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['data-overflow=start'],
      2000,
      [RaftDecl('mask-image', _v597)],
    ),
    RaftLayer(
      'self',
      ['data-overflow=end'],
      2000,
      [RaftDecl('mask-image', _v598)],
    ),
    RaftLayer(
      'self',
      ['data-overflow=both'],
      2000,
      [RaftDecl('mask-image', _v601)],
    ),
  ]),
  RaftUtility('max-h-(--available-height)', 267, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', _v602)]),
  ]),
  RaftUtility('max-h-32', 268, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(128, 'px'))]),
  ]),
  RaftUtility('max-h-40', 269, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(160, 'px'))]),
  ]),
  RaftUtility('max-h-64', 270, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(256, 'px'))]),
  ]),
  RaftUtility('max-h-72', 271, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(288, 'px'))]),
  ]),
  RaftUtility('max-h-[136px]', 275, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(136, 'px'))]),
  ]),
  RaftUtility('max-h-[70dvh]', 272, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(70, 'dvh'))]),
  ]),
  RaftUtility('max-h-[80vh]', 273, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(80, 'vh'))]),
  ]),
  RaftUtility('max-h-[82vh]', 274, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(82, 'vh'))]),
  ]),
  RaftUtility('max-h-[calc(100dvh-2rem)]', 276, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssCalc(_v520))]),
  ]),
  RaftUtility(
    'max-h-[min(15rem,var(--available-height))]',
    277,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('max-height', _v603)]),
    ],
  ),
  RaftUtility(
    'max-h-[min(max(60dvh,var(--mobile-nav-server-popover-floor,0px)),calc(var(--available-height)-env(safe-area-inset-top,0px)))]',
    278,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('max-height', _v607)]),
    ],
  ),
  RaftUtility('max-h-full', 279, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssNum(100, '%'))]),
  ]),
  RaftUtility('max-h-none', 280, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-height', CssKeyword('none'))]),
  ]),
  RaftUtility(
    'max-md:**:data-[slot=panel-action]:active:bg-fill-frame-medium',
    2167,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-action"]:active',
        ['width<768'],
        3000,
        [RaftDecl('background-color', _v25)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-action]:hover:bg-fill-frame-medium',
    2166,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-action"]:hover',
        ['width<768'],
        3000,
        [RaftDecl('background-color', _v25)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-action]:text-foreground-on-frame',
    2165,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-action"]',
        ['width<768'],
        2000,
        [RaftDecl('color', _v30)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-meta]:text-foreground-on-frame-muted',
    2169,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-meta"]',
        ['width<768'],
        2000,
        [RaftDecl('color', _v31)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-title-trigger]:[&>svg]:text-foreground-on-frame-muted',
    2657,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-title-trigger"] > svg',
        ['width<768'],
        2001,
        [RaftDecl('color', _v31)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-title-trigger]:active:bg-fill-frame-medium',
    2173,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-title-trigger"]:active',
        ['width<768'],
        3000,
        [RaftDecl('background-color', _v25)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-title-trigger]:data-popup-open:bg-fill-frame-medium',
    2174,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-title-trigger"][data-popup-open]',
        ['width<768'],
        3000,
        [RaftDecl('background-color', _v25)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-title-trigger]:hover:bg-fill-frame-medium',
    2172,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-title-trigger"]:hover',
        ['width<768'],
        3000,
        [RaftDecl('background-color', _v25)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-title-trigger]:text-foreground-on-frame',
    2171,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-title-trigger"]',
        ['width<768'],
        2000,
        [RaftDecl('color', _v30)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:**:data-[slot=panel-title]:text-foreground-on-frame',
    2170,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="panel-title"]',
        ['width<768'],
        2000,
        [RaftDecl('color', _v30)],
      ),
    ],
  ),
  RaftUtility(
    'max-md:*:data-[slot=panel-header-icon]:hidden',
    2168,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="panel-header-icon"]',
        ['width<768'],
        2000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'max-md:*:data-[slot=tabs-list]:px-4',
    2175,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="tabs-list"]',
        ['width<768'],
        2000,
        [
          RaftDecl('padding-left', CssNum(16, 'px')),
          RaftDecl('padding-right', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'max-md:after:-inset-y-[calc((var(--control-height)+2*var(--control-hit-inset)-1lh)/2)]',
    2164,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['width<768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v610)),
          RaftDecl('bottom', CssCalc(_v610)),
        ],
      ),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width<768', 'width>=768'],
        1001,
        [RaftDecl('top', CssCalc(_v613)), RaftDecl('bottom', CssCalc(_v613))],
      ),
    ],
  ),
  RaftUtility('max-md:after:inset-x-0', 2163, RaftUtilityStatus.resolved, [
    RaftLayer(
      '::after',
      ['width<768'],
      1001,
      [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('left', CssNum(0, 'px')),
        RaftDecl('right', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('max-md:bg-layer-canvas', 2154, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('background-color', _v337)],
    ),
  ]),
  RaftUtility('max-md:bg-layer-frame', 2155, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('background-color', _v340)],
    ),
  ]),
  RaftUtility('max-md:border-l-0', 2153, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [
        RaftDecl('border-left-style', _v12),
        RaftDecl('border-left-width', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('max-md:flex-col', 2149, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('flex-direction', CssKeyword('column'))],
    ),
  ]),
  RaftUtility('max-md:font-semibold', 2161, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [
        RaftDecl('--tw-font-weight', CssNum(600)),
        RaftDecl('font-weight', CssNum(600)),
      ],
    ),
  ]),
  RaftUtility('max-md:gap-0', 2151, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [
        RaftDecl('row-gap', CssNum(0, 'px')),
        RaftDecl('column-gap', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('max-md:gap-2', 2152, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [
        RaftDecl('row-gap', CssNum(8, 'px')),
        RaftDecl('column-gap', CssNum(8, 'px')),
      ],
    ),
  ]),
  RaftUtility('max-md:h-auto', 2146, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('height', CssKeyword('auto'))],
    ),
  ]),
  RaftUtility('max-md:hidden', 2145, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('display', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('max-md:items-end', 2150, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('align-items', CssKeyword('flex-end'))],
    ),
  ]),
  RaftUtility('max-md:max-w-none', 2148, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('max-width', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('max-md:min-h-11', 2147, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('min-height', CssNum(44, 'px'))],
    ),
  ]),
  RaftUtility(
    'max-md:pb-[calc(env(safe-area-inset-bottom)+0.5rem)]',
    2159,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['width<768'],
        1000,
        [RaftDecl('padding-bottom', CssCalc(_v614))],
      ),
    ],
  ),
  RaftUtility(
    'max-md:pt-[env(safe-area-inset-top,0px)]',
    2158,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['width<768'], 1000, [RaftDecl('padding-top', _v66)]),
    ],
  ),
  RaftUtility('max-md:px-4', 2156, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [
        RaftDecl('padding-left', CssNum(16, 'px')),
        RaftDecl('padding-right', CssNum(16, 'px')),
      ],
    ),
  ]),
  RaftUtility('max-md:py-2.5', 2157, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [
        RaftDecl('padding-top', CssNum(10, 'px')),
        RaftDecl('padding-bottom', CssNum(10, 'px')),
      ],
    ),
  ]),
  RaftUtility('max-md:sticky', 2142, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('position', CssKeyword('sticky'))],
    ),
  ]),
  RaftUtility('max-md:text-body', 2160, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width<768'],
      1000,
      [RaftDecl('font-size', CssNum(16, 'px')), RaftDecl('line-height', _v615)],
    ),
    RaftLayer(
      'self',
      ['pointer-fine', 'width<768', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(14, 'px')), RaftDecl('line-height', _v616)],
    ),
  ]),
  RaftUtility(
    'max-md:text-foreground-on-frame',
    2162,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', ['width<768'], 1000, [RaftDecl('color', _v30)]),
    ],
  ),
  RaftUtility('max-md:top-0', 2143, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['width<768'], 1000, [RaftDecl('top', CssNum(0, 'px'))]),
  ]),
  RaftUtility('max-md:z-chrome', 2144, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['width<768'], 1000, [RaftDecl('z-index', CssNum(35))]),
  ]),
  RaftUtility('max-w-(--available-width)', 343, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', _v617)]),
  ]),
  RaftUtility('max-w-1/2', 344, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(50, '%'))]),
  ]),
  RaftUtility('max-w-100', 351, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(400, 'px'))]),
  ]),
  RaftUtility('max-w-160', 352, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(640, 'px'))]),
  ]),
  RaftUtility('max-w-28', 346, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(112, 'px'))]),
  ]),
  RaftUtility('max-w-40', 347, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(160, 'px'))]),
  ]),
  RaftUtility('max-w-44', 348, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(176, 'px'))]),
  ]),
  RaftUtility('max-w-4xl', 345, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(896, 'px'))]),
  ]),
  RaftUtility('max-w-60', 349, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(240, 'px'))]),
  ]),
  RaftUtility('max-w-80', 350, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(320, 'px'))]),
  ]),
  RaftUtility('max-w-[256px]', 357, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(256, 'px'))]),
  ]),
  RaftUtility('max-w-[26rem]', 353, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(416, 'px'))]),
  ]),
  RaftUtility('max-w-[280px]', 358, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(280, 'px'))]),
  ]),
  RaftUtility('max-w-[300px]', 359, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(300, 'px'))]),
  ]),
  RaftUtility('max-w-[33%]', 354, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(33, '%'))]),
  ]),
  RaftUtility('max-w-[360px]', 360, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(360, 'px'))]),
  ]),
  RaftUtility('max-w-[400px]', 361, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(400, 'px'))]),
  ]),
  RaftUtility('max-w-[420px]', 362, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(420, 'px'))]),
  ]),
  RaftUtility('max-w-[45%]', 355, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(45, '%'))]),
  ]),
  RaftUtility('max-w-[560px]', 363, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(560, 'px'))]),
  ]),
  RaftUtility('max-w-[86vw]', 356, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(86, 'vw'))]),
  ]),
  RaftUtility('max-w-[calc(100%-1.5rem)]', 364, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssCalc(_v618))]),
  ]),
  RaftUtility('max-w-[calc(100vw-48px)]', 365, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssCalc(_v619))]),
  ]),
  RaftUtility('max-w-[min(100%,24em)]', 368, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', _v620)]),
  ]),
  RaftUtility(
    'max-w-[min(20rem,var(--available-width,20rem))]',
    366,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('max-width', _v622)]),
    ],
  ),
  RaftUtility(
    'max-w-[min(24rem,var(--available-width,calc(100vw-2rem)))]',
    367,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('max-width', _v625)]),
    ],
  ),
  RaftUtility('max-w-[min(360px,100%)]', 369, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', _v626)]),
  ]),
  RaftUtility(
    'max-w-[min(var(--available-width),max(var(--anchor-width),24rem))]',
    370,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('max-width', _v629)]),
    ],
  ),
  RaftUtility('max-w-full', 371, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(100, '%'))]),
  ]),
  RaftUtility('max-w-max', 372, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', _v499)]),
  ]),
  RaftUtility('max-w-md', 373, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(448, 'px'))]),
  ]),
  RaftUtility('max-w-none', 374, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssKeyword('none'))]),
  ]),
  RaftUtility('max-w-sm', 375, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(384, 'px'))]),
  ]),
  RaftUtility('max-w-xl', 376, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('max-width', CssNum(576, 'px'))]),
  ]),
  RaftUtility('mb-0', 146, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssNum(0, 'px'))]),
  ]),
  RaftUtility('mb-0.5', 147, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssNum(2, 'px'))]),
  ]),
  RaftUtility('mb-1', 148, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssNum(4, 'px'))]),
  ]),
  RaftUtility('mb-2', 149, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssNum(8, 'px'))]),
  ]),
  RaftUtility('mb-3', 150, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssNum(12, 'px'))]),
  ]),
  RaftUtility('mb-4', 151, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssNum(16, 'px'))]),
  ]),
  RaftUtility(
    'mb-[calc(var(--control-embedded-inset)-9px)]',
    152,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssCalc(_v630))]),
    ],
  ),
  RaftUtility(
    'mb-[calc(var(--spacing-timeline-row)-(--spacing(7)-var(--text-mono-meta--line-height))/2)]',
    153,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssCalc(_v631))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('margin-bottom', CssCalc(_v632))],
      ),
    ],
  ),
  RaftUtility('mb-px', 154, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-bottom', CssNum(1, 'px'))]),
  ]),
  RaftUtility(
    'md:[@media(max-height:600px)]:py-0',
    2700,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssNum(0, 'px')),
          RaftDecl('padding-bottom', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:[@media(max-height:600px)]:py-[calc((var(--row-height)-20px)/2)]',
    2701,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['height<=600', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v634)),
          RaftDecl('padding-bottom', CssCalc(_v634)),
        ],
      ),
      RaftLayer(
        'self',
        ['height<=600', 'pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssNum(7, 'px')),
          RaftDecl('padding-bottom', CssNum(7, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('md:border-r', 2189, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [
        RaftDecl('border-right-style', _v12),
        RaftDecl('border-right-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility('md:flex', 2178, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('display', CssKeyword('flex'))],
    ),
  ]),
  RaftUtility('md:flex-1', 2181, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['width>=768'], 1000, [RaftDecl('flex', CssNum(1))]),
  ]),
  RaftUtility('md:flex-row', 2184, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('flex-direction', CssKeyword('row'))],
    ),
  ]),
  RaftUtility('md:gap-2', 2187, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [
        RaftDecl('row-gap', CssNum(8, 'px')),
        RaftDecl('column-gap', CssNum(8, 'px')),
      ],
    ),
  ]),
  RaftUtility('md:items-baseline', 2185, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('align-items', CssKeyword('baseline'))],
    ),
  ]),
  RaftUtility('md:justify-start', 2186, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('justify-content', _v53)],
    ),
  ]),
  RaftUtility(
    'md:max-h-[calc(100dvh-var(--dialog-top,8vh)-16px)]',
    2179,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['width>=768'],
        1000,
        [RaftDecl('max-height', CssCalc(_v637))],
      ),
    ],
  ),
  RaftUtility('md:max-w-md', 2180, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('max-width', CssNum(448, 'px'))],
    ),
  ]),
  RaftUtility('md:me-2', 2177, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('margin-right', CssNum(8, 'px'))],
    ),
  ]),
  RaftUtility('md:overflow-clip', 2188, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [
        RaftDecl('overflow-x', CssKeyword('clip')),
        RaftDecl('overflow-y', CssKeyword('clip')),
      ],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:**:data-[slot=button]:after:inset-x-[-3px]',
    2377,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="button"]::after',
        ['pointer-fine', 'width>=768'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', CssNum(-3, 'px')),
          RaftDecl('right', CssNum(-3, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:*:data-[slot=avatar]:mr-[-3px]',
    2376,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="avatar"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('margin-right', CssNum(-3, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:*:data-[slot=tabs-list]:data-[variant=default]:py-[calc((var(--header-height)-1px-var(--control-height))/2)]',
    2379,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="tabs-list"][data-variant="default"]',
        ['pointer-fine', 'width>=768'],
        3000,
        [
          RaftDecl('padding-top', CssCalc(_v640)),
          RaftDecl('padding-bottom', CssCalc(_v640)),
        ],
      ),
      RaftLayer(
        ':is(& > *)[data-slot="tabs-list"][data-variant="default"]',
        ['pointer-fine', 'width>=768'],
        3000,
        [
          RaftDecl('padding-top', CssCalc(_v642)),
          RaftDecl('padding-bottom', CssCalc(_v642)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:*:data-[slot=tabs-list]:px-(--page-inset)',
    2378,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="tabs-list"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('padding-left', _v643), RaftDecl('padding-right', _v643)],
      ),
      RaftLayer(
        ':is(& > *)[data-slot="tabs-list"]',
        ['pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('padding-left', CssNum(16, 'px')),
          RaftDecl('padding-right', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:-mr-[calc((var(--bar-button-size)-18px)/2)]',
    2302,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('margin-right', CssCalc(_v646))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('margin-right', CssNum(-5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:@min-[40rem]/tasks:py-0',
    2380,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['container:tasks (width >= 40rem)', 'pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssNum(0, 'px')),
          RaftDecl('padding-bottom', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[&>[role=menuitem]]:size-control',
    2593,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > [role=menuitem]',
        ['pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('width', _v196), RaftDecl('height', _v196)],
      ),
      RaftLayer(
        '& > [role=menuitem]',
        ['pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('width', CssNum(34, 'px')),
          RaftDecl('height', CssNum(34, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[&_[data-slot=sidebar-group-label]]:px-2',
    2438,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& [data-slot=sidebar-group-label]',
        ['pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('padding-left', CssNum(8, 'px')),
          RaftDecl('padding-right', CssNum(8, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[&_svg:not([class*=\'size-\'])]:size-4',
    2526,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& svg:not([class*=\'size-\'])',
        ['pointer-fine', 'width>=768'],
        2001,
        [
          RaftDecl('width', CssNum(16, 'px')),
          RaftDecl('height', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--banner-button:var(--control-height)]',
    2346,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--banner-button', _v196)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--banner-button', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--cell-pad-x:calc(var(--page-inset)-var(--cell-inset-x))]',
    2347,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--cell-pad-x', CssCalc(_v647))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--cell-pad-x', CssCalc(_v648))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--column-margin:var(--page-inset)]',
    2348,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--column-margin', _v643)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--column-margin', CssNum(16, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--control-embedded-size:calc(var(--control-height)-2*var(--control-embedded-inset))]',
    2349,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--control-embedded-size', CssCalc(_v649))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--control-embedded-size', CssCalc(_v650))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--icon-inset:calc((var(--bar-button-size)-var(--control-icon-size))/2)]',
    2350,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--icon-inset', CssCalc(_v195))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--icon-inset', CssNum(5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--icon-inset:calc((var(--control-height)-18px)/2)]',
    2351,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--icon-inset', CssCalc(_v652))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--icon-inset', CssNum(8, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--ig-hit:0px]',
    2352,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--ig-hit', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--segment-size:var(--control-height)]',
    2353,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--segment-size', _v196)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--segment-size', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:[--title-trigger-inset:var(--icon-inset)]',
    2354,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('--title-trigger-inset', CssVar('--icon-inset'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:-end-[calc(var(--spacing-control-hit)+1.5px)]',
    2358,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('right', CssCalc(_v275)),
        ],
      ),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [RaftDecl('right', CssNum(-6.5, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:-inset-[calc((var(--control-height)+2*var(--control-hit-inset)-var(--bar-button-size))/2+1.5px)]',
    2355,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v273)),
          RaftDecl('right', CssCalc(_v273)),
          RaftDecl('bottom', CssCalc(_v273)),
          RaftDecl('left', CssCalc(_v273)),
        ],
      ),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-9.5, 'px')),
          RaftDecl('right', CssNum(-9.5, 'px')),
          RaftDecl('bottom', CssNum(-9.5, 'px')),
          RaftDecl('left', CssNum(-9.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:-inset-[calc(var(--control-hit-inset)+1.5px)]',
    2356,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v275)),
          RaftDecl('right', CssCalc(_v275)),
          RaftDecl('bottom', CssCalc(_v275)),
          RaftDecl('left', CssCalc(_v275)),
        ],
      ),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-6.5, 'px')),
          RaftDecl('right', CssNum(-6.5, 'px')),
          RaftDecl('bottom', CssNum(-6.5, 'px')),
          RaftDecl('left', CssNum(-6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:-inset-e-[calc(--spacing(4)+1.5px)]',
    2359,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('right', CssNum(-17.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:-inset-y-[calc(var(--control-hit-inset)+1.5px)]',
    2357,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v275)),
          RaftDecl('bottom', CssCalc(_v275)),
        ],
      ),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('top', CssNum(-6.5, 'px')),
          RaftDecl('bottom', CssNum(-6.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:hidden',
    2362,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('display', CssKeyword('none')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:left-0',
    2361,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:after:right-[calc(-2*var(--control-hit-inset)-1.5px)]',
    2360,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('right', CssCalc(_v654)),
        ],
      ),
      RaftLayer(
        '::after',
        ['pointer-fine', 'width>=768'],
        1001,
        [RaftDecl('right', CssNum(-11.5, 'px'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:block', 2303, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('display', CssKeyword('block'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:data-fit-label:px-0',
    2374,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit-label', 'pointer-fine', 'width>=768'],
        2000,
        [
          RaftDecl('padding-left', CssNum(0, 'px')),
          RaftDecl('padding-right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:data-fit-label:w-(--control-height)',
    2373,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit-label', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('width', _v196)],
      ),
      RaftLayer(
        'self',
        ['data-fit-label', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('width', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:data-fit-plus:w-(--control-height)',
    2375,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-fit-plus', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('width', _v196)],
      ),
      RaftLayer(
        'self',
        ['data-fit-plus', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('width', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:first:pt-1.5',
    2363,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['first-child', 'pointer-fine', 'width>=768'],
        2000,
        [RaftDecl('padding-top', CssNum(6, 'px'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:flex', 2304, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('display', CssKeyword('flex'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:gap-1', 2322, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('row-gap', CssNum(4, 'px')),
        RaftDecl('column-gap', CssNum(4, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:h-(--bar-button-size)',
    2309,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('height', _v193)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('height', CssNum(28, 'px'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:h-5', 2310, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(20, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:h-6', 2311, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(24, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:h-control', 2312, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', _v196)],
    ),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:in-data-chevron-at-end:hidden',
    2366,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-chevron-at-end', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:in-data-fit-label:hidden',
    2368,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-label', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('display', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:in-data-fit-label:sr-only',
    2367,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-label', 'pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('position', CssKeyword('absolute')),
          RaftDecl('width', CssNum(1, 'px')),
          RaftDecl('height', CssNum(1, 'px')),
          RaftDecl('padding-top', CssNum(0)),
          RaftDecl('padding-right', CssNum(0)),
          RaftDecl('padding-bottom', CssNum(0)),
          RaftDecl('padding-left', CssNum(0)),
          RaftDecl('margin-top', CssNum(-1, 'px')),
          RaftDecl('margin-right', CssNum(-1, 'px')),
          RaftDecl('margin-bottom', CssNum(-1, 'px')),
          RaftDecl('margin-left', CssNum(-1, 'px')),
          RaftDecl('overflow-x', CssKeyword('hidden')),
          RaftDecl('overflow-y', CssKeyword('hidden')),
          RaftDecl('clip-path', _v82),
          RaftDecl('white-space', CssKeyword('nowrap')),
          RaftDecl('border-top-width', CssNum(0)),
          RaftDecl('border-right-width', CssNum(0)),
          RaftDecl('border-bottom-width', CssNum(0)),
          RaftDecl('border-left-width', CssNum(0)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:in-data-fit-label:w-(--control-height)',
    2369,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-label', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', _v196)],
      ),
      RaftLayer(
        'self',
        ['ancestor:data-fit-label', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:in-data-fit-plus:w-(--control-height)',
    2370,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['ancestor:data-fit-plus', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', _v196)],
      ),
      RaftLayer(
        'self',
        ['ancestor:data-fit-plus', 'pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:justify-center',
    2321,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('justify-content', CssKeyword('center'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:me-0', 2301, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('margin-right', CssNum(0, 'px'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:min-h-(--bar-button-size)',
    2313,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('min-height', _v193)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('min-height', CssNum(28, 'px'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:min-h-6', 2314, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('min-height', CssNum(24, 'px'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:min-h-control',
    2315,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('min-height', _v196)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('min-height', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:min-w-6', 2320, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('min-width', CssNum(24, 'px'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:mx-[calc((var(--control-icon-size)-var(--bar-button-size))/2)]',
    2300,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('margin-left', CssCalc(_v656)),
          RaftDecl('margin-right', CssCalc(_v656)),
        ],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('margin-left', CssNum(-5, 'px')),
          RaftDecl('margin-right', CssNum(-5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:not-data-fit-label:aria-disabled:bg-fill-muted',
    2372,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'aria-disabled=true',
          'not:data-fit-label',
          'pointer-fine',
          'width>=768',
        ],
        3000,
        [RaftDecl('background-color', _v209)],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:not-data-fit-label:aria-disabled:border-line-hairline',
    2371,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'aria-disabled=true',
          'not:data-fit-label',
          'pointer-fine',
          'width>=768',
        ],
        3000,
        [
          RaftDecl('border-top-color', _v239),
          RaftDecl('border-right-color', _v239),
          RaftDecl('border-bottom-color', _v239),
          RaftDecl('border-left-color', _v239),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:not-data-fit-label:disabled:bg-fill-muted',
    2365,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['disabled', 'not:data-fit-label', 'pointer-fine', 'width>=768'],
        3000,
        [RaftDecl('background-color', _v209)],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:not-data-fit-label:disabled:border-line-hairline',
    2364,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['disabled', 'not:data-fit-label', 'pointer-fine', 'width>=768'],
        3000,
        [
          RaftDecl('border-top-color', _v239),
          RaftDecl('border-right-color', _v239),
          RaftDecl('border-bottom-color', _v239),
          RaftDecl('border-left-color', _v239),
        ],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:not-sr-only', 2298, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('position', CssKeyword('static')),
        RaftDecl('width', CssKeyword('auto')),
        RaftDecl('height', CssKeyword('auto')),
        RaftDecl('padding-top', CssNum(0)),
        RaftDecl('padding-right', CssNum(0)),
        RaftDecl('padding-bottom', CssNum(0)),
        RaftDecl('padding-left', CssNum(0)),
        RaftDecl('margin-top', CssNum(0)),
        RaftDecl('margin-right', CssNum(0)),
        RaftDecl('margin-bottom', CssNum(0)),
        RaftDecl('margin-left', CssNum(0)),
        RaftDecl('overflow-x', CssKeyword('visible')),
        RaftDecl('overflow-y', CssKeyword('visible')),
        RaftDecl('clip-path', CssKeyword('none')),
        RaftDecl('white-space', CssKeyword('normal')),
      ],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:p-(--page-inset)',
    2326,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', _v643),
          RaftDecl('padding-right', _v643),
          RaftDecl('padding-bottom', _v643),
          RaftDecl('padding-left', _v643),
        ],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssNum(16, 'px')),
          RaftDecl('padding-right', CssNum(16, 'px')),
          RaftDecl('padding-bottom', CssNum(16, 'px')),
          RaftDecl('padding-left', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:pb-1.5', 2342, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-bottom', CssNum(6, 'px'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:pl-(--sidebar-glyph-axis)',
    2343,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', _v643)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', CssNum(16, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:pl-(--sidebar-text-axis)',
    2344,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', CssCalc(_v657))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', CssNum(40, 'px'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:pl-2.5', 2345, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-left', CssNum(10, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:pr-2.5', 2339, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-right', CssNum(10, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:pr-3', 2340, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-right', CssNum(12, 'px'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:pr-[calc(max(0px,calc(8px-var(--scrollbar-size,0px)))+10px)]',
    2341,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-right', CssCalc(_v660))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:pt-1', 2336, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-top', CssNum(4, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:pt-1.5', 2337, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-top', CssNum(6, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:pt-2', 2338, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-top', CssNum(8, 'px'))],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:px-(--page-inset)',
    2327,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', _v643), RaftDecl('padding-right', _v643)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-left', CssNum(16, 'px')),
          RaftDecl('padding-right', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:px-(--sidebar-glyph-axis)',
    2328,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', _v643), RaftDecl('padding-right', _v643)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-left', CssNum(16, 'px')),
          RaftDecl('padding-right', CssNum(16, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:px-(--title-trigger-inset)',
    2329,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', _v73), RaftDecl('padding-right', _v73)],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:px-2', 2330, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('padding-left', CssNum(8, 'px')),
        RaftDecl('padding-right', CssNum(8, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:px-[calc((var(--bar-button-size)-var(--control-icon-size)-3px)/2)]',
    2331,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-left', CssCalc(_v662)),
          RaftDecl('padding-right', CssCalc(_v662)),
        ],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-left', CssNum(3.5, 'px')),
          RaftDecl('padding-right', CssNum(3.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:py-0', 2332, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('padding-top', CssNum(0, 'px')),
        RaftDecl('padding-bottom', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility('md:pointer-fine:py-2', 2333, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('padding-top', CssNum(8, 'px')),
        RaftDecl('padding-bottom', CssNum(8, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:py-[calc((var(--header-height)-1px-var(--control-height))/2)]',
    2334,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v640)),
          RaftDecl('padding-bottom', CssCalc(_v640)),
        ],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v642)),
          RaftDecl('padding-bottom', CssCalc(_v642)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:py-[calc((var(--header-height)-var(--control-height))/2)]',
    2335,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v664)),
          RaftDecl('padding-bottom', CssCalc(_v664)),
        ],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v666)),
          RaftDecl('padding-bottom', CssCalc(_v666)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:rounded-(--bar-button-radius)',
    2323,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('border-top-left-radius', _v667),
          RaftDecl('border-top-right-radius', _v667),
          RaftDecl('border-bottom-right-radius', _v667),
          RaftDecl('border-bottom-left-radius', _v667),
        ],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('border-top-left-radius', CssNum(6, 'px')),
          RaftDecl('border-top-right-radius', CssNum(6, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(6, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:rounded-control',
    2324,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('border-top-left-radius', CssNum(8, 'px')),
          RaftDecl('border-top-right-radius', CssNum(8, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(8, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(8, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:rounded-sticker',
    2325,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('border-top-left-radius', CssNum(4, 'px')),
          RaftDecl('border-top-right-radius', CssNum(4, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(4, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(4, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:size-(--bar-button-size)',
    2305,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', _v193), RaftDecl('height', _v193)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('width', CssNum(28, 'px')),
          RaftDecl('height', CssNum(28, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:size-4', 2306, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('width', CssNum(16, 'px')),
        RaftDecl('height', CssNum(16, 'px')),
      ],
    ),
  ]),
  RaftUtility('md:pointer-fine:size-auto', 2307, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('width', CssKeyword('auto')),
        RaftDecl('height', CssKeyword('auto')),
      ],
    ),
  ]),
  RaftUtility(
    'md:pointer-fine:size-control',
    2308,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', _v196), RaftDecl('height', _v196)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('width', CssNum(34, 'px')),
          RaftDecl('height', CssNum(34, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:top-[calc(-1*(var(--control-height)+8px)/2)]',
    2299,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('top', CssCalc(_v670))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('top', CssNum(-21, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'md:pointer-fine:w-(--control-height)',
    2316,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', _v196)],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('width', CssNum(34, 'px'))],
      ),
    ],
  ),
  RaftUtility('md:pointer-fine:w-5', 2317, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('width', CssNum(20, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:w-7', 2318, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('width', CssNum(28, 'px'))],
    ),
  ]),
  RaftUtility('md:pointer-fine:w-auto', 2319, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('width', CssKeyword('auto'))],
    ),
  ]),
  RaftUtility('md:py-0', 2190, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [
        RaftDecl('padding-top', CssNum(0, 'px')),
        RaftDecl('padding-bottom', CssNum(0, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'md:py-[calc((var(--row-height)-20px)/2)]',
    2191,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v634)),
          RaftDecl('padding-bottom', CssCalc(_v634)),
        ],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssNum(7, 'px')),
          RaftDecl('padding-bottom', CssNum(7, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('md:shrink-1000', 2182, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('flex-shrink', CssNum(1000))],
    ),
  ]),
  RaftUtility('md:top-(--dialog-top,8vh)', 2176, RaftUtilityStatus.resolved, [
    RaftLayer('self', ['width>=768'], 1000, [RaftDecl('top', _v635)]),
  ]),
  RaftUtility('md:translate-y-0', 2183, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [
        RaftDecl('--tw-translate-y', CssNum(0, 'px')),
        RaftDecl('translate', CssSeq([_v78, _v79])),
      ],
    ),
  ]),
  RaftUtility('md:whitespace-nowrap', 2192, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [RaftDecl('white-space', CssKeyword('nowrap'))],
    ),
  ]),
  RaftUtility('me-5', 124, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-right', CssNum(20, 'px'))]),
  ]),
  RaftUtility('me-auto', 125, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-right', CssKeyword('auto'))]),
  ]),
  RaftUtility(
    'min-h-(--card-title-line-height)',
    281,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('min-height', _v671)]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('min-height', CssNum(22, 'px'))],
      ),
    ],
  ),
  RaftUtility('min-h-(--header-height)', 282, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', _v210)]),
  ]),
  RaftUtility('min-h-(--row-height)', 283, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', _v512)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('min-height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('min-h-0', 284, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(0, 'px'))]),
  ]),
  RaftUtility('min-h-10', 289, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(40, 'px'))]),
  ]),
  RaftUtility('min-h-11', 290, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(44, 'px'))]),
  ]),
  RaftUtility('min-h-13', 291, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(52, 'px'))]),
  ]),
  RaftUtility('min-h-16', 292, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(64, 'px'))]),
  ]),
  RaftUtility('min-h-5', 285, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(20, 'px'))]),
  ]),
  RaftUtility('min-h-6', 286, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(24, 'px'))]),
  ]),
  RaftUtility('min-h-64', 293, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(256, 'px'))]),
  ]),
  RaftUtility('min-h-7', 287, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(28, 'px'))]),
  ]),
  RaftUtility('min-h-8', 288, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(32, 'px'))]),
  ]),
  RaftUtility(
    'min-h-[calc(var(--field-line-height)*3+--spacing(6))]',
    294,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('min-height', CssCalc(_v674))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('min-height', CssNum(90, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'min-h-[calc(var(--spacing-option)+var(--text-mono-meta--line-height)+(--spacing(2)))]',
    295,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('min-height', CssCalc(_v676))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('min-height', CssNum(60, 'px'))],
      ),
    ],
  ),
  RaftUtility('min-h-control', 296, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', _v196)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('min-height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('min-h-dvh', 297, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(100, 'dvh'))]),
  ]),
  RaftUtility('min-h-full', 298, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', CssNum(100, '%'))]),
  ]),
  RaftUtility('min-h-option', 299, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-height', _v511)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('min-height', CssNum(34, 'px'))],
    ),
  ]),
  RaftUtility('min-w-(--bar-button-size)', 377, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', _v193)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('min-width', CssNum(28, 'px'))],
    ),
  ]),
  RaftUtility('min-w-(--fit-search-min)', 378, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', _v677)]),
  ]),
  RaftUtility('min-w-0', 379, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(0, 'px'))]),
  ]),
  RaftUtility('min-w-3', 380, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(12, 'px'))]),
  ]),
  RaftUtility('min-w-36', 386, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(144, 'px'))]),
  ]),
  RaftUtility('min-w-4', 381, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(16, 'px'))]),
  ]),
  RaftUtility('min-w-4.5', 382, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(18, 'px'))]),
  ]),
  RaftUtility('min-w-40', 387, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(160, 'px'))]),
  ]),
  RaftUtility('min-w-44', 388, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(176, 'px'))]),
  ]),
  RaftUtility('min-w-5', 383, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(20, 'px'))]),
  ]),
  RaftUtility('min-w-6', 384, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(24, 'px'))]),
  ]),
  RaftUtility('min-w-60', 389, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(240, 'px'))]),
  ]),
  RaftUtility('min-w-8', 385, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(32, 'px'))]),
  ]),
  RaftUtility('min-w-[160px]', 390, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(160, 'px'))]),
  ]),
  RaftUtility('min-w-[220px]', 391, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', CssNum(220, 'px'))]),
  ]),
  RaftUtility(
    'min-w-[max(var(--anchor-width),220px)]',
    392,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('min-width', _v678)]),
    ],
  ),
  RaftUtility('min-w-min', 393, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('min-width', _v296)]),
  ]),
  RaftUtility('ml-0', 156, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-left', CssNum(0, 'px'))]),
  ]),
  RaftUtility('ml-auto', 157, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-left', CssKeyword('auto'))]),
  ]),
  RaftUtility(
    'motion-reduce:**:data-[slot=copyable-code-icon]:transition-none',
    2141,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="copyable-code-icon"]',
        ['motion-reduce'],
        2000,
        [RaftDecl('transition-property', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'motion-reduce:[&>svg]:transition-none',
    2656,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& > svg',
        ['motion-reduce'],
        1001,
        [RaftDecl('transition-property', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility('motion-reduce:animate-none', 2139, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['motion-reduce'],
      1000,
      [RaftDecl('animation', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('motion-reduce:scale-x-100', 2137, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['motion-reduce'],
      1000,
      [RaftDecl('--tw-scale-x', CssNum(100, '%')), RaftDecl('scale', _v393)],
    ),
  ]),
  RaftUtility(
    'motion-reduce:transform-none',
    2138,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['motion-reduce'],
        1000,
        [RaftDecl('transform', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'motion-reduce:transition-none',
    2140,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['motion-reduce'],
        1000,
        [RaftDecl('transition-property', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility('mr-1.5', 145, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-right', CssNum(6, 'px'))]),
  ]),
  RaftUtility('ms-1', 120, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-left', CssNum(4, 'px'))]),
  ]),
  RaftUtility('ms-auto', 121, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-left', CssKeyword('auto'))]),
  ]),
  RaftUtility('mt-0', 131, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(0, 'px'))]),
  ]),
  RaftUtility('mt-0.5', 132, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(2, 'px'))]),
  ]),
  RaftUtility('mt-1', 133, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(4, 'px'))]),
  ]),
  RaftUtility('mt-1.5', 134, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(6, 'px'))]),
  ]),
  RaftUtility('mt-2', 135, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(8, 'px'))]),
  ]),
  RaftUtility('mt-3', 136, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(12, 'px'))]),
  ]),
  RaftUtility('mt-4', 137, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(16, 'px'))]),
  ]),
  RaftUtility('mt-5', 138, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssNum(20, 'px'))]),
  ]),
  RaftUtility('mt-[calc((27px-1lh)/2)]', 139, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssCalc(_v680))]),
  ]),
  RaftUtility('mt-auto', 140, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssKeyword('auto'))]),
  ]),
  RaftUtility('mt-option-inset', 141, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('margin-top', CssCalc(_v682))]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('margin-top', CssCalc(_v684))],
    ),
  ]),
  RaftUtility('mx-0.5', 107, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-left', CssNum(2, 'px')),
      RaftDecl('margin-right', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility(
    'mx-[calc(var(--control-embedded-inset)-0.75rem-1px)]',
    108,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('margin-left', CssCalc(_v94)),
        RaftDecl('margin-right', CssCalc(_v94)),
      ]),
    ],
  ),
  RaftUtility('mx-auto', 109, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-left', CssKeyword('auto')),
      RaftDecl('margin-right', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('my-0', 113, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(0, 'px')),
      RaftDecl('margin-bottom', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('my-1', 114, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(4, 'px')),
      RaftDecl('margin-bottom', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('my-2', 115, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(8, 'px')),
      RaftDecl('margin-bottom', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('my-3', 116, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssNum(12, 'px')),
      RaftDecl('margin-bottom', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('my-auto', 117, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', CssKeyword('auto')),
      RaftDecl('margin-bottom', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('my-timeline-row', 118, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('margin-top', _v367),
      RaftDecl('margin-bottom', _v367),
    ]),
  ]),
  RaftUtility('narrow-dialog-enter', -1, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('animation', _v686)]),
    RaftLayer(
      'self',
      ['motion-reduce'],
      1000,
      [RaftDecl('animation', CssKeyword('none'))],
    ),
  ]),
  RaftUtility('no-underline', 902, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-decoration-line', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('normal-case', 899, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-transform', CssKeyword('none')),
    ]),
  ]),
  RaftUtility(
    'not-aria-selected:not-data-[selected=true]:data-popup-open:bg-fill-subtle',
    1773,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open', 'not:aria-selected=true', 'not:data-selected=true'],
        4000,
        [RaftDecl('background-color', _v107)],
      ),
    ],
  ),
  RaftUtility(
    'not-aria-selected:not-data-[selected=true]:has-data-popup-open:bg-fill-subtle',
    1500,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'has:data-popup-open',
          'not:aria-selected=true',
          'not:data-selected=true',
        ],
        4000,
        [RaftDecl('background-color', _v107)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[density=compact]:has-data-[slot=inbox-item-trailing]:[--inbox-item-content-display:grid]',
    1518,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-trailing', 'not:data-density=compact'],
        3000,
        [RaftDecl('--inbox-item-content-display', CssKeyword('grid'))],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[density=compact]:has-data-[slot=inbox-item-trailing]:[--inbox-item-content-end:-1]',
    1519,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:data-slot=inbox-item-trailing', 'not:data-density=compact'],
        3000,
        [RaftDecl('--inbox-item-content-end', CssNum(-1))],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[frame=bar]:*:data-[slot=message-embed-content]:first:overflow-clip',
    2015,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="message-embed-content"]:first-child',
        ['not:data-frame=bar'],
        4000,
        [
          RaftDecl('overflow-x', CssKeyword('clip')),
          RaftDecl('overflow-y', CssKeyword('clip')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[frame=bar]:*:data-[slot=message-embed-content]:first:rounded-t-[calc(var(--radius-container)-1px)]',
    2016,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="message-embed-content"]:first-child',
        ['not:data-frame=bar'],
        4000,
        [
          RaftDecl('border-top-left-radius', CssNum(9, 'px')),
          RaftDecl('border-top-right-radius', CssNum(9, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[frame=bar]:*:data-[slot=message-embed-content]:last:overflow-clip',
    2017,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="message-embed-content"]:last-child',
        ['not:data-frame=bar'],
        4000,
        [
          RaftDecl('overflow-x', CssKeyword('clip')),
          RaftDecl('overflow-y', CssKeyword('clip')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[frame=bar]:*:data-[slot=message-embed-content]:last:rounded-b-[calc(var(--radius-container)-1px)]',
    2018,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="message-embed-content"]:last-child',
        ['not:data-frame=bar'],
        4000,
        [
          RaftDecl('border-bottom-right-radius', CssNum(9, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(9, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[icon-kind=avatar]:[&_svg]:size-3.5',
    2511,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& svg',
        ['not:data-icon-kind=avatar'],
        2001,
        [
          RaftDecl('width', CssNum(14, 'px')),
          RaftDecl('height', CssNum(14, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-[icon-kind=avatar]:[&_svg]:stroke-2',
    2512,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        '& svg',
        ['not:data-icon-kind=avatar'],
        2001,
        [RaftDecl('stroke-width', CssNum(2))],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:data-[tone=away]:text-foreground-hint',
    2107,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=away', 'not:data-active'],
        3000,
        [RaftDecl('color', _v36)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:data-[tone=muted]:text-foreground-muted',
    2110,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=muted', 'not:data-active'],
        3000,
        [RaftDecl('color', _v100)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:focus-visible:keyboard:before:inset-ring-2',
    2396,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'focus-visible',
          'not:data-active',
          'not:in:root+data-input-modality=pointer',
        ],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-shadow', _v126),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:focus-visible:keyboard:before:inset-ring-foreground',
    2397,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'focus-visible',
          'not:data-active',
          'not:in:root+data-input-modality=pointer',
        ],
        3001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('--tw-inset-ring-color', _v99),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:not-data-selected:data-popup-open:before:bg-fill-cell-hover',
    1775,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['data-popup-open', 'not:data-active', 'not:data-selected'],
        4001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v687),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:not-data-selected:has-data-popup-open:before:bg-fill-cell-hover',
    1501,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        ['has:data-popup-open', 'not:data-active', 'not:data-selected'],
        4001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v687),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:not-data-selected:not-data-disabled:not-disabled:not-aria-disabled:active:before:bg-fill-cell-press',
    1415,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'active',
          'not:aria-disabled=true',
          'not:data-active',
          'not:data-disabled',
          'not:data-selected',
          'not:disabled',
        ],
        7001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v688),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-active:not-data-selected:not-data-disabled:not-disabled:not-aria-disabled:hover:before:bg-fill-cell-hover',
    1383,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::before',
        [
          'hover',
          'not:aria-disabled=true',
          'not:data-active',
          'not:data-disabled',
          'not:data-selected',
          'not:disabled',
        ],
        7001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('background-color', _v687),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-disabled:active:overlay-medium',
    1411,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['active', 'not:data-disabled'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-disabled:cursor-pointer',
    1110,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['not:data-disabled'],
        2000,
        [RaftDecl('cursor', CssKeyword('pointer'))],
      ),
    ],
  ),
  RaftUtility(
    'not-data-disabled:hover:bg-brand-soft',
    1376,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'not:data-disabled'],
        3000,
        [RaftDecl('background-color', _v260)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-located:hover:[--mi-row-fill:var(--fill-subtle)]',
    1377,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'not:data-located'],
        3000,
        [RaftDecl('--mi-row-fill', _v107)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-measured:**:data-[slot=button]:transition-none',
    1964,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& *)[data-slot="button"]',
        ['not:data-measured'],
        3000,
        [RaftDecl('transition-property', CssKeyword('none'))],
      ),
    ],
  ),
  RaftUtility(
    'not-data-recording:hover:inset-ring',
    1379,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'not:data-recording'],
        3000,
        [
          RaftDecl('--tw-inset-ring-shadow', _v447),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-data-recording:hover:inset-ring-line-hairline',
    1380,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'not:data-recording'],
        3000,
        [RaftDecl('--tw-inset-ring-color', _v239)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-recording:hover:overlay-medium',
    1378,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'not:data-recording'],
        3000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'not-data-selected:data-popup-open:overlay-subtle',
    1772,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-popup-open', 'not:data-selected'],
        3000,
        [RaftDecl('background-image', _v225)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:hover:underline',
    1374,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'not:disabled'],
        3000,
        [RaftDecl('text-decoration-line', CssKeyword('underline'))],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:data-[tone=away]:[--list-row-ink-2:var(--foreground-hint)]',
    2105,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=away', 'not:aria-disabled=true', 'not:disabled'],
        4000,
        [RaftDecl('--list-row-ink-2', _v36)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:data-[tone=away]:[--list-row-ink:var(--foreground-hint)]',
    2106,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=away', 'not:aria-disabled=true', 'not:disabled'],
        4000,
        [RaftDecl('--list-row-ink', _v36)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:data-[tone=danger]:[--list-row-risk-ink:var(--danger-strong)]',
    2108,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=danger', 'not:aria-disabled=true', 'not:disabled'],
        4000,
        [RaftDecl('--list-row-risk-ink', _v361)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:data-[tone=muted]:[--list-row-ink:var(--foreground-muted)]',
    2109,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=muted', 'not:aria-disabled=true', 'not:disabled'],
        4000,
        [RaftDecl('--list-row-ink', _v100)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:data-[tone=unread]:[--list-row-ink-2:var(--foreground)]',
    2111,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=unread', 'not:aria-disabled=true', 'not:disabled'],
        4000,
        [RaftDecl('--list-row-ink-2', _v99)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:data-[tone=warning]:[--list-row-risk-ink:var(--warning-strong)]',
    2112,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-tone=warning', 'not:aria-disabled=true', 'not:disabled'],
        4000,
        [RaftDecl('--list-row-risk-ink', _v204)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:hover:underline',
    1375,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['hover', 'not:aria-disabled=true', 'not:disabled'],
        4000,
        [RaftDecl('text-decoration-line', CssKeyword('underline'))],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:not-data-selected:active:overlay-medium',
    1412,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'active',
          'not:aria-disabled=true',
          'not:data-selected',
          'not:disabled',
        ],
        5000,
        [RaftDecl('background-image', _v243)],
      ),
    ],
  ),
  RaftUtility(
    'not-disabled:not-aria-disabled:not-data-selected:hover:overlay-subtle',
    1381,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        [
          'hover',
          'not:aria-disabled=true',
          'not:data-selected',
          'not:disabled',
        ],
        5000,
        [RaftDecl('background-image', _v225)],
      ),
    ],
  ),
  RaftUtility('not-first:before:block', 1272, RaftUtilityStatus.resolved, [
    RaftLayer(
      '::before',
      ['not:first-child'],
      2001,
      [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('display', CssKeyword('block')),
      ],
    ),
  ]),
  RaftUtility(
    'not-forced-colors:bg-(--badge-fill)',
    1116,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['not:forced-colors'],
        1000,
        [RaftDecl('background-color', CssVar('--badge-fill'))],
      ),
    ],
  ),
  RaftUtility(
    'not-forced-colors:inset-ring',
    1118,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['not:forced-colors'],
        1000,
        [
          RaftDecl('--tw-inset-ring-shadow', _v447),
          RaftDecl('box-shadow', _v23),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-forced-colors:inset-ring-(--badge-ring)',
    1119,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['not:forced-colors'],
        1000,
        [RaftDecl('--tw-inset-ring-color', CssVar('--badge-ring'))],
      ),
    ],
  ),
  RaftUtility(
    'not-forced-colors:text-(--badge-fill-text)',
    1117,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['not:forced-colors'],
        1000,
        [RaftDecl('color', _v689)],
      ),
    ],
  ),
  RaftUtility('not-italic', 900, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-style', CssKeyword('normal'))]),
  ]),
  RaftUtility('not-last:border-r', 1109, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['not:last-child'],
      2000,
      [
        RaftDecl('border-right-style', _v12),
        RaftDecl('border-right-width', CssNum(1, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'not-pointer-fine:after:absolute',
    1330,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['not:pointer-fine'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('position', CssKeyword('absolute')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-pointer-fine:after:content-[\'\']',
    1332,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['not:pointer-fine'],
        1001,
        [
          RaftDecl('--tw-content', CssString('')),
          RaftDecl('content', CssVar('--tw-content')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-pointer-fine:after:inset-[-11px]',
    1331,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['not:pointer-fine'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-11, 'px')),
          RaftDecl('right', CssNum(-11, 'px')),
          RaftDecl('bottom', CssNum(-11, 'px')),
          RaftDecl('left', CssNum(-11, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-pointer-fine:not-first:after:left-[-3px]',
    1333,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['not:first-child', 'not:pointer-fine'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', CssNum(-3, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'not-pointer-fine:not-last:after:right-[-3px]',
    1334,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['not:last-child', 'not:pointer-fine'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('right', CssNum(-3, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('not-pointer-fine:pb-1.5', 1120, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['not:pointer-fine'],
      1000,
      [RaftDecl('padding-bottom', CssNum(6, 'px'))],
    ),
  ]),
  RaftUtility('nth-[-n+2]:col-[1/2]', 2124, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['nth-child(-n+2)'],
      2000,
      [RaftDecl('grid-column', _v690)],
    ),
  ]),
  RaftUtility(
    'nth-[3n+2]:[--inbox-item-skeleton-body:70%]',
    2130,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n+2)'],
        2000,
        [RaftDecl('--inbox-item-skeleton-body', CssNum(70, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n+2]:[--inbox-item-skeleton-context:4rem]',
    2131,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n+2)'],
        2000,
        [RaftDecl('--inbox-item-skeleton-context', CssNum(64, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n+2]:[--inbox-item-skeleton-title:45%]',
    2132,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n+2)'],
        2000,
        [RaftDecl('--inbox-item-skeleton-title', CssNum(45, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n+2]:[--list-row-skeleton-description:60%]',
    2133,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n+2)'],
        2000,
        [RaftDecl('--list-row-skeleton-description', CssNum(60, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n+2]:[--list-row-skeleton-title:35%]',
    2134,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n+2)'],
        2000,
        [RaftDecl('--list-row-skeleton-title', CssNum(35, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n]:[--inbox-item-skeleton-body:75%]',
    2125,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n)'],
        2000,
        [RaftDecl('--inbox-item-skeleton-body', CssNum(75, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n]:[--inbox-item-skeleton-context:6rem]',
    2126,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n)'],
        2000,
        [RaftDecl('--inbox-item-skeleton-context', CssNum(96, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n]:[--inbox-item-skeleton-title:55%]',
    2127,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n)'],
        2000,
        [RaftDecl('--inbox-item-skeleton-title', CssNum(55, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n]:[--list-row-skeleton-description:70%]',
    2128,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n)'],
        2000,
        [RaftDecl('--list-row-skeleton-description', CssNum(70, '%'))],
      ),
    ],
  ),
  RaftUtility(
    'nth-[3n]:[--list-row-skeleton-title:55%]',
    2129,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['nth-child(3n)'],
        2000,
        [RaftDecl('--list-row-skeleton-title', CssNum(55, '%'))],
      ),
    ],
  ),
  RaftUtility('object-contain', 645, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('object-fit', CssKeyword('contain')),
    ]),
  ]),
  RaftUtility('object-cover', 646, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('object-fit', CssKeyword('cover'))]),
  ]),
  RaftUtility('only:col-auto', 1348, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['only-child'],
      2000,
      [RaftDecl('grid-column', CssKeyword('auto'))],
    ),
  ]),
  RaftUtility('only:row-auto', 1349, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['only-child'],
      2000,
      [RaftDecl('grid-row', CssKeyword('auto'))],
    ),
  ]),
  RaftUtility(
    'opacity-(--mi-toolbar-opacity,0)',
    911,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('opacity', _v691)]),
    ],
  ),
  RaftUtility('opacity-0', 912, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('opacity', CssNum(0, '%'))]),
  ]),
  RaftUtility('opacity-100', 916, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('opacity', CssNum(100, '%'))]),
  ]),
  RaftUtility('opacity-20', 913, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('opacity', CssNum(20, '%'))]),
  ]),
  RaftUtility('opacity-30', 914, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('opacity', CssNum(30, '%'))]),
  ]),
  RaftUtility('opacity-60', 915, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('opacity', CssNum(60, '%'))]),
  ]),
  RaftUtility(
    'opacity-[max(var(--drawer-overlay-min-opacity,0),calc(1-var(--drawer-swipe-progress)))]',
    917,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('opacity', _v694)]),
    ],
  ),
  RaftUtility('order-1', 82, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('order', CssNum(1))]),
  ]),
  RaftUtility('order-2', 83, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('order', CssNum(2))]),
  ]),
  RaftUtility('order-first', 84, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('order', CssNum(-9999))]),
  ]),
  RaftUtility('order-last', 85, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('order', CssNum(9999))]),
  ]),
  RaftUtility(
    'origin-(--drawer-transform-origin)',
    408,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('transform-origin', _v695)]),
    ],
  ),
  RaftUtility('origin-(--transform-origin)', 409, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('transform-origin', _v696)]),
  ]),
  RaftUtility('origin-bottom', 410, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transform-origin', CssKeyword('bottom')),
    ]),
  ]),
  RaftUtility('origin-center', 411, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transform-origin', CssKeyword('center')),
    ]),
  ]),
  RaftUtility('origin-left', 412, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('transform-origin', CssNum(0))]),
  ]),
  RaftUtility('outline-1', 937, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('outline-style', _v469),
      RaftDecl('outline-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('outline-2', 938, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('outline-style', _v469),
      RaftDecl('outline-width', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('outline-[1px]', 939, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('outline-style', _v469),
      RaftDecl('outline-width', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('outline-layer-canvas', 941, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('outline-color', _v337)]),
  ]),
  RaftUtility('outline-none', 979, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-outline-style', CssKeyword('none')),
      RaftDecl('outline-style', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('outline-offset-2', 940, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('outline-offset', CssNum(2, 'px'))]),
  ]),
  RaftUtility('outline-solid', 980, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-outline-style', CssKeyword('solid')),
      RaftDecl('outline-style', CssKeyword('solid')),
    ]),
  ]),
  RaftUtility('outline-transparent', 942, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('outline-color', _v11)]),
  ]),
  RaftUtility('overflow-clip', 515, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('clip')),
      RaftDecl('overflow-y', CssKeyword('clip')),
    ]),
  ]),
  RaftUtility('overflow-hidden', 516, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('hidden')),
      RaftDecl('overflow-y', CssKeyword('hidden')),
    ]),
  ]),
  RaftUtility('overflow-visible', 517, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('visible')),
      RaftDecl('overflow-y', CssKeyword('visible')),
    ]),
  ]),
  RaftUtility('overflow-x-auto', 518, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('overflow-x', CssKeyword('auto'))]),
  ]),
  RaftUtility('overflow-x-hidden', 519, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('overflow-x', CssKeyword('hidden'))]),
  ]),
  RaftUtility('overflow-y-auto', 520, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('overflow-y', CssKeyword('auto'))]),
  ]),
  RaftUtility('overflow-y-hidden', 521, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('overflow-y', CssKeyword('hidden'))]),
  ]),
  RaftUtility('overscroll-contain', 522, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overscroll-behavior', CssKeyword('contain')),
    ]),
  ]),
  RaftUtility('overscroll-none', 523, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overscroll-behavior', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('p-0', 647, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(0, 'px')),
      RaftDecl('padding-right', CssNum(0, 'px')),
      RaftDecl('padding-bottom', CssNum(0, 'px')),
      RaftDecl('padding-left', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('p-1', 648, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(4, 'px')),
      RaftDecl('padding-right', CssNum(4, 'px')),
      RaftDecl('padding-bottom', CssNum(4, 'px')),
      RaftDecl('padding-left', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('p-1.5', 649, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(6, 'px')),
      RaftDecl('padding-right', CssNum(6, 'px')),
      RaftDecl('padding-bottom', CssNum(6, 'px')),
      RaftDecl('padding-left', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('p-2', 650, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(8, 'px')),
      RaftDecl('padding-right', CssNum(8, 'px')),
      RaftDecl('padding-bottom', CssNum(8, 'px')),
      RaftDecl('padding-left', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('p-3', 651, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(12, 'px')),
      RaftDecl('padding-right', CssNum(12, 'px')),
      RaftDecl('padding-bottom', CssNum(12, 'px')),
      RaftDecl('padding-left', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('p-4', 652, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(16, 'px')),
      RaftDecl('padding-right', CssNum(16, 'px')),
      RaftDecl('padding-bottom', CssNum(16, 'px')),
      RaftDecl('padding-left', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('p-5', 653, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(20, 'px')),
      RaftDecl('padding-right', CssNum(20, 'px')),
      RaftDecl('padding-bottom', CssNum(20, 'px')),
      RaftDecl('padding-left', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('p-[2.5px]', 654, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(2.5, 'px')),
      RaftDecl('padding-right', CssNum(2.5, 'px')),
      RaftDecl('padding-bottom', CssNum(2.5, 'px')),
      RaftDecl('padding-left', CssNum(2.5, 'px')),
    ]),
  ]),
  RaftUtility('p-[3px]', 655, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(3, 'px')),
      RaftDecl('padding-right', CssNum(3, 'px')),
      RaftDecl('padding-bottom', CssNum(3, 'px')),
      RaftDecl('padding-left', CssNum(3, 'px')),
    ]),
  ]),
  RaftUtility('pb-(--page-inset)', 740, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', _v643)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-bottom', CssNum(16, 'px'))],
    ),
  ]),
  RaftUtility(
    'pb-(--sidebar-content-bottom,8px)',
    741,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', _v697)]),
    ],
  ),
  RaftUtility('pb-(--surface-inset)', 742, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(20, 'px'))]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-bottom', CssNum(16, 'px'))],
    ),
  ]),
  RaftUtility('pb-0', 743, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(0, 'px'))]),
  ]),
  RaftUtility('pb-0.5', 744, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(2, 'px'))]),
  ]),
  RaftUtility('pb-1', 745, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(4, 'px'))]),
  ]),
  RaftUtility('pb-2', 746, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(8, 'px'))]),
  ]),
  RaftUtility('pb-3', 747, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(12, 'px'))]),
  ]),
  RaftUtility('pb-4', 748, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(16, 'px'))]),
  ]),
  RaftUtility('pb-5', 749, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssNum(20, 'px'))]),
  ]),
  RaftUtility(
    'pb-[calc(--spacing(3)+env(safe-area-inset-bottom))]',
    750,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v698))]),
    ],
  ),
  RaftUtility('pb-[calc(1px+0.0275em)]', 751, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v699))]),
  ]),
  RaftUtility(
    'pb-[calc(1rem+env(safe-area-inset-bottom,0px))]',
    752,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v700))]),
    ],
  ),
  RaftUtility(
    'pb-[calc(8px+env(safe-area-inset-bottom,0px))]',
    753,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v701))]),
    ],
  ),
  RaftUtility(
    'pb-[calc(env(safe-area-inset-bottom)+1rem)]',
    754,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v702))]),
    ],
  ),
  RaftUtility(
    'pb-[calc(var(--control-embedded-inset)-1px)]',
    755,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v376))]),
    ],
  ),
  RaftUtility(
    'pb-[calc(var(--spacing-timeline-section)-var(--spacing-timeline-lead)-var(--text-mono-meta--line-height)/2)]',
    756,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v705))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-bottom', CssCalc(_v706))],
      ),
    ],
  ),
  RaftUtility(
    'pb-[env(safe-area-inset-bottom,0px)]',
    757,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', _v118)]),
    ],
  ),
  RaftUtility(
    'pb-[max(16px,env(safe-area-inset-bottom,0px))]',
    759,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', _v119)]),
    ],
  ),
  RaftUtility(
    'pb-[max(8px,min(env(safe-area-inset-bottom,0px),34px))]',
    758,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', _v708)]),
    ],
  ),
  RaftUtility('pb-timeline-end', 760, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', CssCalc(_v709))]),
  ]),
  RaftUtility('pb-timeline-row', 761, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-bottom', _v367)]),
  ]),
  RaftUtility('pe-1.5', 700, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(6, 'px'))]),
  ]),
  RaftUtility('pe-2', 701, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(8, 'px'))]),
  ]),
  RaftUtility(
    'pe-[calc(var(--raft-frame-inset-end,0px)+var(--column-margin))]',
    702,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssCalc(_v710))]),
      RaftLayer(
        'self',
        ['width>=768'],
        1000,
        [RaftDecl('padding-right', CssCalc(_v711))],
      ),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-right', CssCalc(_v710))],
      ),
    ],
  ),
  RaftUtility('pl-0', 762, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(0, 'px'))]),
  ]),
  RaftUtility('pl-0.5', 763, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(2, 'px'))]),
  ]),
  RaftUtility('pl-1.5', 764, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(6, 'px'))]),
  ]),
  RaftUtility('pl-2', 765, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(8, 'px'))]),
  ]),
  RaftUtility('pl-2.5', 766, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(10, 'px'))]),
  ]),
  RaftUtility('pl-3', 767, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(12, 'px'))]),
  ]),
  RaftUtility('pl-3.5', 768, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(14, 'px'))]),
  ]),
  RaftUtility('pl-4', 769, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(16, 'px'))]),
  ]),
  RaftUtility('pl-5', 770, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(20, 'px'))]),
  ]),
  RaftUtility('pl-[18px]', 772, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(18, 'px'))]),
  ]),
  RaftUtility('pl-[5.5px]', 771, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(5.5, 'px'))]),
  ]),
  RaftUtility(
    'pl-[calc(16px+env(safe-area-inset-left,0px))]',
    773,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssCalc(_v714))]),
    ],
  ),
  RaftUtility(
    'pl-[calc(env(safe-area-inset-left,0px)+(--spacing(4)))]',
    774,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssCalc(_v715))]),
    ],
  ),
  RaftUtility(
    'pl-[calc(var(--cell-inset-x)+var(--cell-pad-x))]',
    775,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssCalc(_v716))]),
    ],
  ),
  RaftUtility(
    'pl-[calc(var(--control-embedded-inset)-1px)]',
    776,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssCalc(_v376))]),
    ],
  ),
  RaftUtility(
    'pl-[env(safe-area-inset-left,0px)]',
    777,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-left', _v713)]),
    ],
  ),
  RaftUtility(
    'placeholder:text-foreground-hint',
    1204,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('::placeholder', [], 1001, [RaftDecl('color', _v36)]),
    ],
  ),
  RaftUtility(
    'pointer-coarse:*:data-[slot=button]:after:inset-y-[-9.5px]',
    2281,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="button"]::after',
        ['pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-9.5, 'px')),
          RaftDecl('bottom', CssNum(-9.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:*:data-[slot=panel-action]:after:-inset-1.5',
    2283,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="panel-action"]::after',
        ['pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-6, 'px')),
          RaftDecl('right', CssNum(-6, 'px')),
          RaftDecl('bottom', CssNum(-6, 'px')),
          RaftDecl('left', CssNum(-6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:*:data-[slot=panel-action]:after:absolute',
    2282,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="panel-action"]::after',
        ['pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('position', CssKeyword('absolute')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:*:data-[slot=panel-toggle-action]:after:-inset-1.5',
    2285,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="panel-toggle-action"]::after',
        ['pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-6, 'px')),
          RaftDecl('right', CssNum(-6, 'px')),
          RaftDecl('bottom', CssNum(-6, 'px')),
          RaftDecl('left', CssNum(-6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:*:data-[slot=panel-toggle-action]:after:absolute',
    2284,
    RaftUtilityStatus.descendant,
    [
      RaftLayer(
        ':is(& > *)[data-slot="panel-toggle-action"]::after',
        ['pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('position', CssKeyword('absolute')),
        ],
      ),
    ],
  ),
  RaftUtility('pointer-coarse:-mr-6', 2254, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [RaftDecl('margin-right', CssNum(-24, 'px'))],
    ),
  ]),
  RaftUtility(
    'pointer-coarse:after:-inset-3',
    2264,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-12, 'px')),
          RaftDecl('right', CssNum(-12, 'px')),
          RaftDecl('bottom', CssNum(-12, 'px')),
          RaftDecl('left', CssNum(-12, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:-inset-y-2.5',
    2266,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-10, 'px')),
          RaftDecl('bottom', CssNum(-10, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:-inset-y-3',
    2267,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-12, 'px')),
          RaftDecl('bottom', CssNum(-12, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:-inset-y-[calc(--spacing(3)+1.5px)]',
    2268,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-13.5, 'px')),
          RaftDecl('bottom', CssNum(-13.5, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:-left-1.5',
    2272,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', CssNum(-6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:-right-3.5',
    2270,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('right', CssNum(-14, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:-top-[calc(--spacing(11)-100%)]',
    2269,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v718)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:absolute',
    2263,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('position', CssKeyword('absolute')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:bottom-0',
    2271,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('bottom', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:content-[\'\']',
    2273,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('--tw-content', CssString('')),
          RaftDecl('content', CssVar('--tw-content')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:after:inset-x-0',
    2265,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-coarse'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', CssNum(0, 'px')),
          RaftDecl('right', CssNum(0, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:data-[orientation=horizontal]:-mb-6',
    2279,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal', 'pointer-coarse'],
        2000,
        [RaftDecl('margin-bottom', CssNum(-24, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:data-[orientation=horizontal]:h-6',
    2280,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal', 'pointer-coarse'],
        2000,
        [RaftDecl('height', CssNum(24, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'pointer-coarse:data-[orientation=horizontal]:mr-0',
    2278,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['data-orientation=horizontal', 'pointer-coarse'],
        2000,
        [RaftDecl('margin-right', CssNum(0, 'px'))],
      ),
    ],
  ),
  RaftUtility('pointer-coarse:gap-3', 2259, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [
        RaftDecl('row-gap', CssNum(12, 'px')),
        RaftDecl('column-gap', CssNum(12, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'pointer-coarse:has-[>[data-reveal=hover]]:[--inbox-item-aside-room:--spacing(11)]',
    2277,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-reveal=hover', 'pointer-coarse'],
        2000,
        [RaftDecl('--inbox-item-aside-room', CssNum(44, 'px'))],
      ),
    ],
  ),
  RaftUtility('pointer-coarse:inline', 2255, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [RaftDecl('display', CssKeyword('inline'))],
    ),
  ]),
  RaftUtility('pointer-coarse:min-h-11', 2256, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [RaftDecl('min-height', CssNum(44, 'px'))],
    ),
  ]),
  RaftUtility('pointer-coarse:min-h-14', 2257, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [RaftDecl('min-height', CssNum(56, 'px'))],
    ),
  ]),
  RaftUtility(
    'pointer-coarse:mt-[calc((--spacing(11)-1lh)/2)]',
    2253,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-coarse'],
        1000,
        [RaftDecl('margin-top', CssCalc(_v612))],
      ),
    ],
  ),
  RaftUtility('pointer-coarse:only:static', 2274, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['only-child', 'pointer-coarse'],
      2000,
      [RaftDecl('position', CssKeyword('static'))],
    ),
  ]),
  RaftUtility(
    'pointer-coarse:only:translate-y-0',
    2275,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['only-child', 'pointer-coarse'],
        2000,
        [
          RaftDecl('--tw-translate-y', CssNum(0, 'px')),
          RaftDecl('translate', CssSeq([_v78, _v79])),
        ],
      ),
    ],
  ),
  RaftUtility('pointer-coarse:opacity-100', 2262, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [RaftDecl('opacity', CssNum(100, '%'))],
    ),
  ]),
  RaftUtility(
    'pointer-coarse:pointer-events-auto',
    2252,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-coarse'],
        1000,
        [RaftDecl('pointer-events', CssKeyword('auto'))],
      ),
    ],
  ),
  RaftUtility('pointer-coarse:py-2', 2260, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [
        RaftDecl('padding-top', CssNum(8, 'px')),
        RaftDecl('padding-bottom', CssNum(8, 'px')),
      ],
    ),
  ]),
  RaftUtility(
    'pointer-coarse:py-[calc((--spacing(11)-1lh)/2)]',
    2261,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['pointer-coarse'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v612)),
          RaftDecl('padding-bottom', CssCalc(_v612)),
        ],
      ),
    ],
  ),
  RaftUtility('pointer-coarse:w-6', 2258, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['pointer-coarse'],
      1000,
      [RaftDecl('width', CssNum(24, 'px'))],
    ),
  ]),
  RaftUtility('pointer-events-auto', 7, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('pointer-events', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('pointer-events-none', 8, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('pointer-events', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('pointer-fine:after:absolute', 2293, RaftUtilityStatus.resolved, [
    RaftLayer(
      '::after',
      ['pointer-fine'],
      1001,
      [
        RaftDecl('content', CssVar('--tw-content')),
        RaftDecl('position', CssKeyword('absolute')),
      ],
    ),
  ]),
  RaftUtility(
    'pointer-fine:after:content-[\'\']',
    2295,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine'],
        1001,
        [
          RaftDecl('--tw-content', CssString('')),
          RaftDecl('content', CssVar('--tw-content')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-fine:after:inset-[-3px]',
    2294,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['pointer-fine'],
        1001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssNum(-3, 'px')),
          RaftDecl('right', CssNum(-3, 'px')),
          RaftDecl('bottom', CssNum(-3, 'px')),
          RaftDecl('left', CssNum(-3, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'pointer-fine:has-[>[data-reveal=hover]]:[--inbox-item-reveal-aside:1]',
    2297,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['has:>data-reveal=hover', 'pointer-fine'],
        2000,
        [RaftDecl('--inbox-item-reveal-aside', CssNum(1))],
      ),
    ],
  ),
  RaftUtility('pr-(--ig-control-pr,0.75rem)', 722, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', _v719)]),
  ]),
  RaftUtility('pr-(--ta-pr,0.75rem)', 723, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', _v720)]),
  ]),
  RaftUtility('pr-0', 724, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(0, 'px'))]),
  ]),
  RaftUtility('pr-0.5', 725, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(2, 'px'))]),
  ]),
  RaftUtility('pr-1', 726, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(4, 'px'))]),
  ]),
  RaftUtility('pr-1.5', 727, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(6, 'px'))]),
  ]),
  RaftUtility('pr-11', 730, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(44, 'px'))]),
  ]),
  RaftUtility('pr-13', 731, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(52, 'px'))]),
  ]),
  RaftUtility('pr-2', 728, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(8, 'px'))]),
  ]),
  RaftUtility('pr-3', 729, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(12, 'px'))]),
  ]),
  RaftUtility('pr-[37px]', 733, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(37, 'px'))]),
  ]),
  RaftUtility('pr-[6.5px]', 732, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssNum(6.5, 'px'))]),
  ]),
  RaftUtility(
    'pr-[calc(16px+env(safe-area-inset-right,0px))]',
    734,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssCalc(_v64))]),
    ],
  ),
  RaftUtility(
    'pr-[calc(env(safe-area-inset-right,0px)+(--spacing(4)))]',
    735,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssCalc(_v721))]),
    ],
  ),
  RaftUtility(
    'pr-[calc(max(0px,calc(8px-var(--scrollbar-size,0px)))+12px)]',
    736,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssCalc(_v722))]),
    ],
  ),
  RaftUtility(
    'pr-[calc(var(--cell-inset-end)+var(--cell-pad-x))]',
    737,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssCalc(_v723))]),
    ],
  ),
  RaftUtility(
    'pr-[calc(var(--control-embedded-inset)-1px)]',
    738,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-right', CssCalc(_v376))]),
    ],
  ),
  RaftUtility(
    'pr-[env(safe-area-inset-right,0px)]',
    739,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-right', _v63)]),
    ],
  ),
  RaftUtility('print:line-clamp-none', 2249, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['print'],
      1000,
      [
        RaftDecl('overflow-x', CssKeyword('visible')),
        RaftDecl('overflow-y', CssKeyword('visible')),
        RaftDecl('display', CssKeyword('block')),
        RaftDecl('-webkit-box-orient', _v586),
        RaftDecl('-webkit-line-clamp', CssKeyword('unset')),
      ],
    ),
  ]),
  RaftUtility('print:overflow-visible', 2250, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['print'],
      1000,
      [
        RaftDecl('overflow-x', CssKeyword('visible')),
        RaftDecl('overflow-y', CssKeyword('visible')),
      ],
    ),
  ]),
  RaftUtility('print:whitespace-normal', 2251, RaftUtilityStatus.resolved, [
    RaftLayer(
      'self',
      ['print'],
      1000,
      [RaftDecl('white-space', CssKeyword('normal'))],
    ),
  ]),
  RaftUtility('ps-1', 696, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(4, 'px'))]),
  ]),
  RaftUtility('ps-2', 697, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(8, 'px'))]),
  ]),
  RaftUtility('ps-[3px]', 698, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssNum(3, 'px'))]),
  ]),
  RaftUtility(
    'ps-[calc(var(--raft-frame-inset-start,0px)+(var(--rail-width)-1px-var(--rail-item))/2)]',
    699,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-left', CssCalc(_v729))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-left', CssCalc(_v236))],
      ),
    ],
  ),
  RaftUtility('pt-(--dialog-body-top)', 703, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', _v730)]),
  ]),
  RaftUtility('pt-(--page-top)', 704, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', _v731)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-top', CssNum(12, 'px'))],
    ),
  ]),
  RaftUtility('pt-(--surface-inset)', 705, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(20, 'px'))]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('padding-top', CssNum(16, 'px'))],
    ),
  ]),
  RaftUtility('pt-0', 706, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(0, 'px'))]),
  ]),
  RaftUtility('pt-1', 707, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(4, 'px'))]),
  ]),
  RaftUtility('pt-1.5', 708, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(6, 'px'))]),
  ]),
  RaftUtility('pt-2', 709, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(8, 'px'))]),
  ]),
  RaftUtility('pt-2.5', 710, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(10, 'px'))]),
  ]),
  RaftUtility('pt-3', 711, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(12, 'px'))]),
  ]),
  RaftUtility('pt-4', 712, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(16, 'px'))]),
  ]),
  RaftUtility('pt-[calc((27px-1lh)/2)]', 713, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssCalc(_v680))]),
  ]),
  RaftUtility('pt-[calc(1px-0.0275em)]', 714, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssCalc(_v732))]),
  ]),
  RaftUtility(
    'pt-[calc(env(safe-area-inset-top,0px)+(--spacing(3)))]',
    715,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssCalc(_v733))]),
    ],
  ),
  RaftUtility(
    'pt-[calc(var(--spacing-timeline-lead)-(--spacing(7)-var(--text-mono-meta--line-height))/2)]',
    716,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssCalc(_v734))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-top', CssCalc(_v735))],
      ),
    ],
  ),
  RaftUtility(
    'pt-[calc(var(--spacing-timeline-section)-var(--spacing-timeline-row)-var(--text-mono-meta--line-height)/2)]',
    717,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssCalc(_v736))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('padding-top', CssCalc(_v737))],
      ),
    ],
  ),
  RaftUtility(
    'pt-[env(safe-area-inset-top,0px)]',
    718,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('padding-top', _v66)]),
    ],
  ),
  RaftUtility('pt-px', 719, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssNum(1, 'px'))]),
  ]),
  RaftUtility('pt-timeline-lead', 720, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssCalc(_v703))]),
  ]),
  RaftUtility('pt-timeline-start', 721, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('padding-top', CssCalc(_v739))]),
  ]),
  RaftUtility('px-(--column-margin)', 656, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(16, 'px')),
      RaftDecl('padding-right', CssNum(16, 'px')),
    ]),
    RaftLayer(
      'self',
      ['width>=768'],
      1000,
      [
        RaftDecl('padding-left', CssNum(20, 'px')),
        RaftDecl('padding-right', CssNum(20, 'px')),
      ],
    ),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('padding-left', CssNum(16, 'px')),
        RaftDecl('padding-right', CssNum(16, 'px')),
      ],
    ),
  ]),
  RaftUtility('px-(--header-air)', 657, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', _v41),
      RaftDecl('padding-right', _v41),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('padding-left', CssNum(5, 'px')),
        RaftDecl('padding-right', CssNum(5, 'px')),
      ],
    ),
  ]),
  RaftUtility('px-(--surface-inset)', 658, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(20, 'px')),
      RaftDecl('padding-right', CssNum(20, 'px')),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('padding-left', CssNum(16, 'px')),
        RaftDecl('padding-right', CssNum(16, 'px')),
      ],
    ),
  ]),
  RaftUtility('px-(--title-trigger-inset)', 659, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', _v73),
      RaftDecl('padding-right', _v73),
    ]),
  ]),
  RaftUtility('px-0', 660, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(0, 'px')),
      RaftDecl('padding-right', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('px-0.5', 661, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(2, 'px')),
      RaftDecl('padding-right', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('px-1', 662, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(4, 'px')),
      RaftDecl('padding-right', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('px-1.5', 663, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(6, 'px')),
      RaftDecl('padding-right', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('px-2', 664, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(8, 'px')),
      RaftDecl('padding-right', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('px-2.5', 665, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(10, 'px')),
      RaftDecl('padding-right', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('px-3', 666, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(12, 'px')),
      RaftDecl('padding-right', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('px-3.5', 667, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(14, 'px')),
      RaftDecl('padding-right', CssNum(14, 'px')),
    ]),
  ]),
  RaftUtility('px-4', 668, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(16, 'px')),
      RaftDecl('padding-right', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('px-5', 669, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(20, 'px')),
      RaftDecl('padding-right', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('px-6', 670, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(24, 'px')),
      RaftDecl('padding-right', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('px-[2px]', 671, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(2, 'px')),
      RaftDecl('padding-right', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('px-[5px]', 672, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(5, 'px')),
      RaftDecl('padding-right', CssNum(5, 'px')),
    ]),
  ]),
  RaftUtility('px-[7px]', 673, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-left', CssNum(7, 'px')),
      RaftDecl('padding-right', CssNum(7, 'px')),
    ]),
  ]),
  RaftUtility('py-(--settings-row-inset)', 674, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', _v240),
      RaftDecl('padding-bottom', _v240),
    ]),
  ]),
  RaftUtility('py-0', 675, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(0, 'px')),
      RaftDecl('padding-bottom', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('py-0.5', 676, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(2, 'px')),
      RaftDecl('padding-bottom', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('py-1', 677, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(4, 'px')),
      RaftDecl('padding-bottom', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('py-1.5', 678, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(6, 'px')),
      RaftDecl('padding-bottom', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('py-12', 686, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(48, 'px')),
      RaftDecl('padding-bottom', CssNum(48, 'px')),
    ]),
  ]),
  RaftUtility('py-2', 679, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(8, 'px')),
      RaftDecl('padding-bottom', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('py-2.5', 680, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(10, 'px')),
      RaftDecl('padding-bottom', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('py-3', 681, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(12, 'px')),
      RaftDecl('padding-bottom', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('py-3.5', 682, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(14, 'px')),
      RaftDecl('padding-bottom', CssNum(14, 'px')),
    ]),
  ]),
  RaftUtility('py-4', 683, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(16, 'px')),
      RaftDecl('padding-bottom', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('py-5', 684, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(20, 'px')),
      RaftDecl('padding-bottom', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('py-6', 685, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(24, 'px')),
      RaftDecl('padding-bottom', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('py-[3px]', 687, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(3, 'px')),
      RaftDecl('padding-bottom', CssNum(3, 'px')),
    ]),
  ]),
  RaftUtility('py-[5px]', 688, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(5, 'px')),
      RaftDecl('padding-bottom', CssNum(5, 'px')),
    ]),
  ]),
  RaftUtility('py-[9px]', 689, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(9, 'px')),
      RaftDecl('padding-bottom', CssNum(9, 'px')),
    ]),
  ]),
  RaftUtility(
    'py-[calc((var(--row-height)-20px)/2)]',
    690,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('padding-top', CssCalc(_v634)),
        RaftDecl('padding-bottom', CssCalc(_v634)),
      ]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssNum(7, 'px')),
          RaftDecl('padding-bottom', CssNum(7, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'py-[calc(var(--control-embedded-inset)-1.5px)]',
    691,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('padding-top', CssCalc(_v740)),
        RaftDecl('padding-bottom', CssCalc(_v740)),
      ]),
    ],
  ),
  RaftUtility(
    'py-[calc(var(--section-gap)/2)]',
    692,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('padding-top', CssCalc(_v742)),
        RaftDecl('padding-bottom', CssCalc(_v742)),
      ]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('padding-top', CssCalc(_v744)),
          RaftDecl('padding-bottom', CssCalc(_v744)),
        ],
      ),
    ],
  ),
  RaftUtility('py-option-inset', 693, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssCalc(_v682)),
      RaftDecl('padding-bottom', CssCalc(_v682)),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('padding-top', CssCalc(_v684)),
        RaftDecl('padding-bottom', CssCalc(_v684)),
      ],
    ),
  ]),
  RaftUtility('py-px', 694, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', CssNum(1, 'px')),
      RaftDecl('padding-bottom', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('py-timeline-row', 695, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('padding-top', _v367),
      RaftDecl('padding-bottom', _v367),
    ]),
  ]),
  RaftUtility('relative', 13, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('position', CssKeyword('relative'))]),
  ]),
  RaftUtility('resize-none', 435, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('resize', CssKeyword('none'))]),
  ]),
  RaftUtility('resize-y', 436, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('resize', CssKeyword('vertical'))]),
  ]),
  RaftUtility('right-(--drawer-inset)', 42, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', _v151)]),
  ]),
  RaftUtility('right-0', 43, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(0, 'px'))]),
  ]),
  RaftUtility('right-1.5', 44, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(6, 'px'))]),
  ]),
  RaftUtility('right-3', 45, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(12, 'px'))]),
  ]),
  RaftUtility('right-4', 46, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(16, 'px'))]),
  ]),
  RaftUtility('right-[-3px]', 47, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('right', CssNum(-3, 'px'))]),
  ]),
  RaftUtility(
    'right-[calc(var(--control-embedded-inset)-1px)]',
    48,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('right', CssCalc(_v376))]),
    ],
  ),
  RaftUtility('ring-0', 925, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-ring-shadow', _v18),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('ring-1', 926, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-ring-shadow', _v746),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('ring-[1.5px]', 927, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-ring-shadow', _v135),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('ring-inset', 1099, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-ring-inset', CssKeyword('inset')),
    ]),
  ]),
  RaftUtility('ring-line-hairline', 931, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--tw-ring-color', _v239)]),
  ]),
  RaftUtility('ring-line-seam', 932, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--tw-ring-color', _v299)]),
  ]),
  RaftUtility('ring-sticker-edge', 933, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('--tw-ring-color', _v136)]),
  ]),
  RaftUtility('rotate-45', 420, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('rotate', CssNum(45, 'deg'))]),
  ]),
  RaftUtility('rotate-90', 421, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('rotate', CssNum(90, 'deg'))]),
  ]),
  RaftUtility(
    'rounded-(--bar-button-radius)',
    524,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('border-top-left-radius', _v667),
        RaftDecl('border-top-right-radius', _v667),
        RaftDecl('border-bottom-right-radius', _v667),
        RaftDecl('border-bottom-left-radius', _v667),
      ]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('border-top-left-radius', CssNum(6, 'px')),
          RaftDecl('border-top-right-radius', CssNum(6, 'px')),
          RaftDecl('border-bottom-right-radius', CssNum(6, 'px')),
          RaftDecl('border-bottom-left-radius', CssNum(6, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('rounded-(--control-radius)', 525, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', _v395),
      RaftDecl('border-top-right-radius', _v395),
      RaftDecl('border-bottom-right-radius', _v395),
      RaftDecl('border-bottom-left-radius', _v395),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('border-top-left-radius', CssNum(8, 'px')),
        RaftDecl('border-top-right-radius', CssNum(8, 'px')),
        RaftDecl('border-bottom-right-radius', CssNum(8, 'px')),
        RaftDecl('border-bottom-left-radius', CssNum(8, 'px')),
      ],
    ),
  ]),
  RaftUtility('rounded-[11px]', 529, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(11, 'px')),
      RaftDecl('border-top-right-radius', CssNum(11, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(11, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(11, 'px')),
    ]),
  ]),
  RaftUtility('rounded-[1px]', 526, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(1, 'px')),
      RaftDecl('border-top-right-radius', CssNum(1, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(1, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('rounded-[2px]', 527, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(2, 'px')),
      RaftDecl('border-top-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(2, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('rounded-[3px]', 528, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(3, 'px')),
      RaftDecl('border-top-right-radius', CssNum(3, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(3, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(3, 'px')),
    ]),
  ]),
  RaftUtility('rounded-[inherit]', 530, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssKeyword('inherit')),
      RaftDecl('border-top-right-radius', CssKeyword('inherit')),
      RaftDecl('border-bottom-right-radius', CssKeyword('inherit')),
      RaftDecl('border-bottom-left-radius', CssKeyword('inherit')),
    ]),
  ]),
  RaftUtility('rounded-b-dialog', 544, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-bottom-right-radius', CssNum(16, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('rounded-chip', 531, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(6, 'px')),
      RaftDecl('border-top-right-radius', CssNum(6, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(6, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('rounded-container', 532, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(10, 'px')),
      RaftDecl('border-top-right-radius', CssNum(10, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(10, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('rounded-control', 533, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(8, 'px')),
      RaftDecl('border-top-right-radius', CssNum(8, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(8, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('rounded-dialog', 534, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(16, 'px')),
      RaftDecl('border-top-right-radius', CssNum(16, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(16, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('rounded-e-none', 541, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-right-radius', CssNum(0)),
      RaftDecl('border-bottom-right-radius', CssNum(0)),
    ]),
  ]),
  RaftUtility('rounded-full', 535, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', _v303),
      RaftDecl('border-top-right-radius', _v303),
      RaftDecl('border-bottom-right-radius', _v303),
      RaftDecl('border-bottom-left-radius', _v303),
    ]),
  ]),
  RaftUtility('rounded-md', 536, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(6, 'px')),
      RaftDecl('border-top-right-radius', CssNum(6, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(6, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('rounded-none', 537, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(0)),
      RaftDecl('border-top-right-radius', CssNum(0)),
      RaftDecl('border-bottom-right-radius', CssNum(0)),
      RaftDecl('border-bottom-left-radius', CssNum(0)),
    ]),
  ]),
  RaftUtility('rounded-s-none', 540, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(0)),
      RaftDecl('border-bottom-left-radius', CssNum(0)),
    ]),
  ]),
  RaftUtility('rounded-sm', 538, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(4, 'px')),
      RaftDecl('border-top-right-radius', CssNum(4, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(4, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('rounded-sticker', 539, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(4, 'px')),
      RaftDecl('border-top-right-radius', CssNum(4, 'px')),
      RaftDecl('border-bottom-right-radius', CssNum(4, 'px')),
      RaftDecl('border-bottom-left-radius', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('rounded-t-dialog', 542, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-left-radius', CssNum(16, 'px')),
      RaftDecl('border-top-right-radius', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('rounded-tr-[15%]', 543, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('border-top-right-radius', CssNum(15, '%')),
    ]),
  ]),
  RaftUtility('row-span-2', 98, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-row', _v382)]),
  ]),
  RaftUtility(
    'row-start-(--banner-desc-row,1)',
    99,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('grid-row-start', _v529)]),
    ],
  ),
  RaftUtility('row-start-1', 100, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-row-start', CssNum(1))]),
  ]),
  RaftUtility('row-start-2', 101, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('grid-row-start', CssNum(2))]),
  ]),
  RaftUtility('scroll-pb-(--ta-scroll-pb,0)', 440, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('scroll-padding-bottom', _v747)]),
  ]),
  RaftUtility('scroll-px-6', 437, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('scroll-padding-left', CssNum(24, 'px')),
      RaftDecl('scroll-padding-right', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('scroll-py-1', 438, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('scroll-padding-top', CssNum(4, 'px')),
      RaftDecl('scroll-padding-bottom', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('scroll-py-6', 439, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('scroll-padding-top', CssNum(24, 'px')),
      RaftDecl('scroll-padding-bottom', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('scrollbar-none', 441, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('scrollbar-width', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('select-none', 981, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('-webkit-user-select', CssKeyword('none')),
      RaftDecl('user-select', CssKeyword('none')),
    ]),
  ]),
  RaftUtility('select-none!', 982, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('-webkit-user-select', CssKeyword('none'), true),
      RaftDecl('user-select', CssKeyword('none'), true),
    ]),
  ]),
  RaftUtility('select-text', 983, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('-webkit-user-select', CssKeyword('text')),
      RaftDecl('user-select', CssKeyword('text')),
    ]),
  ]),
  RaftUtility('selection:bg-selection', 1203, RaftUtilityStatus.resolved, [
    RaftLayer('& ::selection', [], 1001, [RaftDecl('background-color', _v748)]),
    RaftLayer('::selection', [], 1001, [RaftDecl('background-color', _v748)]),
  ]),
  RaftUtility('self-center', 508, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('align-self', CssKeyword('center'))]),
  ]),
  RaftUtility('self-end', 509, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('align-self', CssKeyword('flex-end')),
    ]),
  ]),
  RaftUtility('self-start', 510, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('align-self', _v53)]),
  ]),
  RaftUtility('self-stretch', 511, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('align-self', CssKeyword('stretch')),
    ]),
  ]),
  RaftUtility(
    'shadow-[0_0_0_1.5px_var(--line-strong)]',
    918,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-shadow', _v750),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    'shadow-[0_0_0_1.5px_var(--mi-row-fill,transparent),0_0_0_1.5px_var(--layer-canvas)]',
    919,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-shadow', CssList([_v751, _v752])),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    'shadow-[0_0_0_1.5px_var(--sticker-edge),var(--elevation-sticker)]',
    920,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-shadow', CssList([_v754, _v755])),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    'shadow-[0_0_0_1.5px_var(--sticker-edge)]',
    921,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-shadow', _v754),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility(
    'shadow-[0_0_0_2px_var(--layer-canvas)]',
    922,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-shadow', _v756),
        RaftDecl('box-shadow', _v23),
      ]),
    ],
  ),
  RaftUtility('shadow-float', 923, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-shadow', _v413),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('shadow-none', 924, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-shadow', _v24),
      RaftDecl('box-shadow', _v23),
    ]),
  ]),
  RaftUtility('shrink', 398, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-shrink', CssNum(1))]),
  ]),
  RaftUtility('shrink-0', 399, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-shrink', CssNum(0))]),
  ]),
  RaftUtility('shrink-1000', 400, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('flex-shrink', CssNum(1000))]),
  ]),
  RaftUtility('size-(--bar-button-size)', 177, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', _v193),
      RaftDecl('height', _v193),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('width', CssNum(28, 'px')),
        RaftDecl('height', CssNum(28, 'px')),
      ],
    ),
  ]),
  RaftUtility('size-(--frame-item-height)', 178, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', _v199),
      RaftDecl('height', _v199),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('width', CssNum(34, 'px')),
        RaftDecl('height', CssNum(34, 'px')),
      ],
    ),
  ]),
  RaftUtility('size-(--rail-item)', 179, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', _v726),
      RaftDecl('height', _v726),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('width', _v233), RaftDecl('height', _v233)],
    ),
  ]),
  RaftUtility('size-(--spinner-pixel)', 180, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', _v501),
      RaftDecl('height', _v501),
    ]),
  ]),
  RaftUtility('size-0', 181, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(0, 'px')),
      RaftDecl('height', CssNum(0, 'px')),
    ]),
  ]),
  RaftUtility('size-0.5', 182, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(2, 'px')),
      RaftDecl('height', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('size-1', 183, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(4, 'px')),
      RaftDecl('height', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('size-1.5', 184, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(6, 'px')),
      RaftDecl('height', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('size-10', 196, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(40, 'px')),
      RaftDecl('height', CssNum(40, 'px')),
    ]),
  ]),
  RaftUtility('size-11', 197, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(44, 'px')),
      RaftDecl('height', CssNum(44, 'px')),
    ]),
  ]),
  RaftUtility('size-12', 198, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(48, 'px')),
      RaftDecl('height', CssNum(48, 'px')),
    ]),
  ]),
  RaftUtility('size-16', 199, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(64, 'px')),
      RaftDecl('height', CssNum(64, 'px')),
    ]),
  ]),
  RaftUtility('size-2', 185, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(8, 'px')),
      RaftDecl('height', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('size-2.5', 186, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(10, 'px')),
      RaftDecl('height', CssNum(10, 'px')),
    ]),
  ]),
  RaftUtility('size-3', 187, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(12, 'px')),
      RaftDecl('height', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('size-3.5', 188, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(14, 'px')),
      RaftDecl('height', CssNum(14, 'px')),
    ]),
  ]),
  RaftUtility('size-4', 189, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(16, 'px')),
      RaftDecl('height', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('size-4.5', 190, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(18, 'px')),
      RaftDecl('height', CssNum(18, 'px')),
    ]),
  ]),
  RaftUtility('size-5', 191, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(20, 'px')),
      RaftDecl('height', CssNum(20, 'px')),
    ]),
  ]),
  RaftUtility('size-6', 192, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(24, 'px')),
      RaftDecl('height', CssNum(24, 'px')),
    ]),
  ]),
  RaftUtility('size-7', 193, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(28, 'px')),
      RaftDecl('height', CssNum(28, 'px')),
    ]),
  ]),
  RaftUtility('size-8', 194, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(32, 'px')),
      RaftDecl('height', CssNum(32, 'px')),
    ]),
  ]),
  RaftUtility('size-9', 195, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(36, 'px')),
      RaftDecl('height', CssNum(36, 'px')),
    ]),
  ]),
  RaftUtility('size-[11px]', 201, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(11, 'px')),
      RaftDecl('height', CssNum(11, 'px')),
    ]),
  ]),
  RaftUtility('size-[16px]', 202, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(16, 'px')),
      RaftDecl('height', CssNum(16, 'px')),
    ]),
  ]),
  RaftUtility('size-[18px]', 203, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(18, 'px')),
      RaftDecl('height', CssNum(18, 'px')),
    ]),
  ]),
  RaftUtility('size-[19px]', 204, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(19, 'px')),
      RaftDecl('height', CssNum(19, 'px')),
    ]),
  ]),
  RaftUtility('size-[27px]', 205, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(27, 'px')),
      RaftDecl('height', CssNum(27, 'px')),
    ]),
  ]),
  RaftUtility('size-[35px]', 206, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(35, 'px')),
      RaftDecl('height', CssNum(35, 'px')),
    ]),
  ]),
  RaftUtility('size-[51px]', 207, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(51, 'px')),
      RaftDecl('height', CssNum(51, 'px')),
    ]),
  ]),
  RaftUtility('size-[99px]', 208, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(99, 'px')),
      RaftDecl('height', CssNum(99, 'px')),
    ]),
  ]),
  RaftUtility('size-[9px]', 200, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(9, 'px')),
      RaftDecl('height', CssNum(9, 'px')),
    ]),
  ]),
  RaftUtility(
    'size-[calc(var(--control-embedded-size)-4px)]',
    209,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('width', CssCalc(_v757)),
        RaftDecl('height', CssCalc(_v757)),
      ]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('width', CssNum(18, 'px')),
          RaftDecl('height', CssNum(18, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'size-[calc(var(--switch-height)-8px)]',
    210,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('width', CssCalc(_v758)),
        RaftDecl('height', CssCalc(_v758)),
      ]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [
          RaftDecl('width', CssNum(14, 'px')),
          RaftDecl('height', CssNum(14, 'px')),
        ],
      ),
    ],
  ),
  RaftUtility('size-auto', 211, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssKeyword('auto')),
      RaftDecl('height', CssKeyword('auto')),
    ]),
  ]),
  RaftUtility('size-control', 212, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', _v196),
      RaftDecl('height', _v196),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('width', CssNum(34, 'px')),
        RaftDecl('height', CssNum(34, 'px')),
      ],
    ),
  ]),
  RaftUtility('size-control-icon', 213, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', _v105),
      RaftDecl('height', _v105),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [
        RaftDecl('width', CssNum(18, 'px')),
        RaftDecl('height', CssNum(18, 'px')),
      ],
    ),
  ]),
  RaftUtility('size-full', 214, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('width', CssNum(100, '%')),
      RaftDecl('height', CssNum(100, '%')),
    ]),
  ]),
  RaftUtility('sr-only', 10, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('position', CssKeyword('absolute')),
      RaftDecl('width', CssNum(1, 'px')),
      RaftDecl('height', CssNum(1, 'px')),
      RaftDecl('padding-top', CssNum(0)),
      RaftDecl('padding-right', CssNum(0)),
      RaftDecl('padding-bottom', CssNum(0)),
      RaftDecl('padding-left', CssNum(0)),
      RaftDecl('margin-top', CssNum(-1, 'px')),
      RaftDecl('margin-right', CssNum(-1, 'px')),
      RaftDecl('margin-bottom', CssNum(-1, 'px')),
      RaftDecl('margin-left', CssNum(-1, 'px')),
      RaftDecl('overflow-x', CssKeyword('hidden')),
      RaftDecl('overflow-y', CssKeyword('hidden')),
      RaftDecl('clip-path', _v82),
      RaftDecl('white-space', CssKeyword('nowrap')),
      RaftDecl('border-top-width', CssNum(0)),
      RaftDecl('border-right-width', CssNum(0)),
      RaftDecl('border-bottom-width', CssNum(0)),
      RaftDecl('border-left-width', CssNum(0)),
    ]),
  ]),
  RaftUtility('stack-x-[-5px]', 122, RaftUtilityStatus.descendant, [
    RaftLayer(':where(& > * + *)', [], 0, [
      RaftDecl('margin-left', CssNum(-5, 'px')),
    ]),
  ]),
  RaftUtility('stack-y-1', 126, RaftUtilityStatus.descendant, [
    RaftLayer(':where(& > * + *)', [], 0, [
      RaftDecl('margin-top', CssNum(4, 'px')),
    ]),
  ]),
  RaftUtility('stack-y-1.5', 127, RaftUtilityStatus.descendant, [
    RaftLayer(':where(& > * + *)', [], 0, [
      RaftDecl('margin-top', CssNum(6, 'px')),
    ]),
  ]),
  RaftUtility('stack-y-2', 128, RaftUtilityStatus.descendant, [
    RaftLayer(':where(& > * + *)', [], 0, [
      RaftDecl('margin-top', CssNum(8, 'px')),
    ]),
  ]),
  RaftUtility('stack-y-px', 129, RaftUtilityStatus.descendant, [
    RaftLayer(':where(& > * + *)', [], 0, [
      RaftDecl('margin-top', CssNum(1, 'px')),
    ]),
  ]),
  RaftUtility('sticky', 14, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('position', CssKeyword('sticky'))]),
  ]),
  RaftUtility('stroke-current', 644, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('stroke', _v16)]),
  ]),
  RaftUtility(
    'supports-[-webkit-touch-callout:none]:absolute',
    2135,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('position', CssKeyword('absolute')),
      ]),
    ],
  ),
  RaftUtility(
    'supports-[anchor-scope:all]:pointer-coarse:enabled:[anchor-name:--badge]',
    2286,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['enabled', 'pointer-coarse'],
        2000,
        [RaftDecl('anchor-name', CssKeyword('--badge'))],
      ),
    ],
  ),
  RaftUtility(
    'supports-[anchor-scope:all]:pointer-coarse:enabled:[anchor-scope:--badge]',
    2287,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        'self',
        ['enabled', 'pointer-coarse'],
        2000,
        [RaftDecl('anchor-scope', CssKeyword('--badge'))],
      ),
    ],
  ),
  RaftUtility(
    'supports-[anchor-scope:all]:pointer-coarse:enabled:after:[position-anchor:--badge]',
    2292,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['enabled', 'pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('position-anchor', CssKeyword('--badge')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'supports-[anchor-scope:all]:pointer-coarse:enabled:after:absolute',
    2288,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['enabled', 'pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('position', CssKeyword('absolute')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'supports-[anchor-scope:all]:pointer-coarse:enabled:after:content-[\'\']',
    2291,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['enabled', 'pointer-coarse'],
        2001,
        [
          RaftDecl('--tw-content', CssString('')),
          RaftDecl('content', CssVar('--tw-content')),
        ],
      ),
    ],
  ),
  RaftUtility(
    'supports-[anchor-scope:all]:pointer-coarse:enabled:after:inset-x-[min(anchor(inside),anchor(center)-22px)]',
    2289,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['enabled', 'pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('left', _v762),
          RaftDecl('right', _v762),
        ],
      ),
    ],
  ),
  RaftUtility(
    'supports-[anchor-scope:all]:pointer-coarse:enabled:after:inset-y-[calc(anchor(center)-22px)]',
    2290,
    RaftUtilityStatus.resolved,
    [
      RaftLayer(
        '::after',
        ['enabled', 'pointer-coarse'],
        2001,
        [
          RaftDecl('content', CssVar('--tw-content')),
          RaftDecl('top', CssCalc(_v761)),
          RaftDecl('bottom', CssCalc(_v761)),
        ],
      ),
    ],
  ),
  RaftUtility(
    'supports-[overflow-clip-margin:2px]:[content-visibility:auto]',
    2136,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('content-visibility', CssKeyword('auto')),
      ]),
    ],
  ),
  RaftUtility('tabular-nums', 901, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-numeric-spacing', _v763),
      RaftDecl('font-variant-numeric', _v769),
    ]),
  ]),
  RaftUtility(
    'text-(--ig-addon-fg,var(--ig-addon-fg-default,var(--foreground-hint)))',
    858,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('color', _v771)]),
    ],
  ),
  RaftUtility(
    'text-(--ig-text-fg,var(--ig-text-fg-default,var(--foreground-hint)))',
    859,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('color', _v773)]),
    ],
  ),
  RaftUtility('text-(--list-row-ink)', 860, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v774)]),
  ]),
  RaftUtility('text-(--list-row-ink-2)', 861, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v775)]),
  ]),
  RaftUtility('text-(--list-row-ink-3)', 862, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v776)]),
  ]),
  RaftUtility('text-(--list-row-risk-ink)', 863, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v777)]),
  ]),
  RaftUtility(
    'text-(--list-row-risk-ink,var(--list-row-ink-3))',
    864,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('color', _v778)]),
    ],
  ),
  RaftUtility('text-(--meter-value)', 865, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', CssVar('--meter-value'))]),
  ]),
  RaftUtility(
    'text-(--mi-ct-color,transparent)',
    866,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('color', _v779)]),
    ],
  ),
  RaftUtility('text-2xl', 793, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(24, 'px')),
      RaftDecl('line-height', _v114),
    ]),
  ]),
  RaftUtility('text-5xl', 794, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(48, 'px')),
      RaftDecl('line-height', _v780),
    ]),
  ]),
  RaftUtility('text-[0.875em]', 812, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(0.875, 'em'))]),
  ]),
  RaftUtility('text-[1.071em]', 813, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(1.071, 'em'))]),
  ]),
  RaftUtility('text-[1.143em]', 814, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(1.143, 'em'))]),
  ]),
  RaftUtility('text-[1.286em]', 815, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(1.286, 'em'))]),
  ]),
  RaftUtility('text-[10px]', 818, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(10, 'px'))]),
  ]),
  RaftUtility('text-[10px]/3', 795, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(10, 'px')),
      RaftDecl('line-height', CssNum(12, 'px')),
    ]),
  ]),
  RaftUtility('text-[12px]', 819, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(12, 'px'))]),
  ]),
  RaftUtility('text-[15px]', 820, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(15, 'px'))]),
  ]),
  RaftUtility('text-[1em]', 816, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(1, 'em'))]),
  ]),
  RaftUtility('text-[32px]', 821, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(32, 'px'))]),
  ]),
  RaftUtility('text-[40px]', 822, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(40, 'px'))]),
  ]),
  RaftUtility('text-[4px]', 817, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(4, 'px'))]),
  ]),
  RaftUtility('text-[56px]', 823, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('font-size', CssNum(56, 'px'))]),
  ]),
  RaftUtility('text-attention-700', 867, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v781)]),
  ]),
  RaftUtility('text-attention-strong', 868, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v782)]),
  ]),
  RaftUtility('text-balance', 849, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('text-wrap', CssKeyword('balance'))]),
  ]),
  RaftUtility('text-base', 796, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(16, 'px')),
      RaftDecl('line-height', _v124),
    ]),
  ]),
  RaftUtility('text-body', 797, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(16, 'px')),
      RaftDecl('line-height', _v615),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(14, 'px')), RaftDecl('line-height', _v616)],
    ),
  ]),
  RaftUtility('text-brand-strong', 869, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v783)]),
  ]),
  RaftUtility('text-callout', 798, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(14, 'px')),
      RaftDecl('line-height', _v784),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('line-height', _v616)],
    ),
  ]),
  RaftUtility('text-caption', 790, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(12, 'px')),
      RaftDecl('line-height', _v137),
      RaftDecl('font-weight', _v785),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('line-height', _v35)],
    ),
  ]),
  RaftUtility('text-card-title', 799, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', _v786),
      RaftDecl('line-height', _v787),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(14, 'px')), RaftDecl('line-height', _v616)],
    ),
  ]),
  RaftUtility('text-center', 778, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('text-align', CssKeyword('center'))]),
  ]),
  RaftUtility('text-control', 800, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(13, 'px')),
      RaftDecl('line-height', _v35),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(14, 'px')), RaftDecl('line-height', _v616)],
    ),
  ]),
  RaftUtility('text-current', 870, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v16)]),
  ]),
  RaftUtility('text-danger', 871, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v206)]),
  ]),
  RaftUtility('text-danger-strong', 872, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v361)]),
  ]),
  RaftUtility('text-ellipsis', 854, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-overflow', CssKeyword('ellipsis')),
    ]),
  ]),
  RaftUtility('text-field', 801, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', _v788),
      RaftDecl('line-height', _v789),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(14, 'px')), RaftDecl('line-height', _v616)],
    ),
  ]),
  RaftUtility('text-footnote', 802, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(13, 'px')),
      RaftDecl('line-height', _v35),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(12, 'px'))],
    ),
  ]),
  RaftUtility('text-foreground', 873, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v99)]),
  ]),
  RaftUtility('text-foreground-disabled', 874, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v290)]),
  ]),
  RaftUtility('text-foreground-hint', 875, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v36)]),
  ]),
  RaftUtility('text-foreground-inverse', 876, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v790)]),
  ]),
  RaftUtility('text-foreground-link', 877, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v461)]),
  ]),
  RaftUtility('text-foreground-muted', 878, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v100)]),
  ]),
  RaftUtility('text-foreground-on-frame', 879, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v30)]),
  ]),
  RaftUtility('text-foreground-on-hud', 880, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v256)]),
  ]),
  RaftUtility('text-foreground-on-hud/70', 881, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v256)]),
    RaftLayer('self', [], 1000, [RaftDecl('color', _v576)]),
  ]),
  RaftUtility('text-foreground/30', 882, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v99)]),
    RaftLayer('self', [], 1000, [RaftDecl('color', _v792)]),
  ]),
  RaftUtility('text-foreground/45', 883, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v99)]),
    RaftLayer('self', [], 1000, [RaftDecl('color', _v794)]),
  ]),
  RaftUtility('text-headline', 791, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(17, 'px')),
      RaftDecl('line-height', _v616),
      RaftDecl('font-weight', _v795),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(16, 'px')), RaftDecl('line-height', _v615)],
    ),
  ]),
  RaftUtility('text-info-strong', 884, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v796)]),
  ]),
  RaftUtility('text-label', 792, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(11, 'px')),
      RaftDecl('line-height', _v797),
      RaftDecl('font-weight', _v798),
    ]),
  ]),
  RaftUtility('text-layer-card', 885, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v338)]),
  ]),
  RaftUtility('text-left', 779, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('text-align', CssKeyword('left'))]),
  ]),
  RaftUtility('text-lg', 803, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(18, 'px')),
      RaftDecl('line-height', _v123),
    ]),
  ]),
  RaftUtility('text-mono-code', 804, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(13, 'px')),
      RaftDecl('line-height', _v784),
    ]),
  ]),
  RaftUtility('text-mono-meta', 805, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(12, 'px')),
      RaftDecl('line-height', _v137),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('line-height', _v35)],
    ),
  ]),
  RaftUtility('text-pretty', 850, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('text-wrap', CssKeyword('pretty'))]),
  ]),
  RaftUtility('text-right', 780, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('text-align', CssKeyword('right'))]),
  ]),
  RaftUtility('text-sm', 806, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(14, 'px')),
      RaftDecl('line-height', _v800),
    ]),
  ]),
  RaftUtility('text-start', 781, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('text-align', CssKeyword('start'))]),
  ]),
  RaftUtility('text-sticker-ink', 886, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v133)]),
  ]),
  RaftUtility('text-subhead', 807, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(15, 'px')),
      RaftDecl('line-height', _v784),
    ]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('font-size', CssNum(14, 'px')), RaftDecl('line-height', _v616)],
    ),
  ]),
  RaftUtility('text-success', 887, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v207)]),
  ]),
  RaftUtility('text-success-strong', 888, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v801)]),
  ]),
  RaftUtility(
    'text-task-status-closed-strong',
    889,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('color', _v802)]),
    ],
  ),
  RaftUtility('text-task-status-done-strong', 890, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v803)]),
  ]),
  RaftUtility(
    'text-task-status-in-progress-strong',
    891,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('color', _v804)]),
    ],
  ),
  RaftUtility(
    'text-task-status-in-review-strong',
    892,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('color', _v805)]),
    ],
  ),
  RaftUtility('text-task-status-todo-strong', 893, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v806)]),
  ]),
  RaftUtility('text-title', 789, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(22, 'px')),
      RaftDecl('line-height', _v807),
      RaftDecl('letter-spacing', _v808),
      RaftDecl('font-weight', _v795),
    ]),
  ]),
  RaftUtility('text-transparent', 894, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v11)]),
  ]),
  RaftUtility('text-warning', 895, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v203)]),
  ]),
  RaftUtility('text-warning-strong', 896, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v204)]),
  ]),
  RaftUtility('text-white', 897, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v470)]),
  ]),
  RaftUtility('text-white/75', 898, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('color', _v811)]),
    RaftLayer('self', [], 1000, [RaftDecl('color', _v812)]),
  ]),
  RaftUtility('text-xl', 808, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(20, 'px')),
      RaftDecl('line-height', _v121),
    ]),
  ]),
  RaftUtility('text-xs', 809, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('font-size', CssNum(12, 'px')),
      RaftDecl('line-height', _v114),
    ]),
  ]),
  RaftUtility('to-transparent', 636, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-gradient-to', _v11),
      RaftDecl('--tw-gradient-stops', _v494),
    ]),
  ]),
  RaftUtility('top-(--drawer-inset)', 26, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', _v151)]),
  ]),
  RaftUtility('top-0', 27, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(0, 'px'))]),
  ]),
  RaftUtility('top-1.5', 28, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(6, 'px'))]),
  ]),
  RaftUtility('top-1/2', 29, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(50, '%'))]),
  ]),
  RaftUtility('top-3', 30, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(12, 'px'))]),
  ]),
  RaftUtility('top-[-18px]', 31, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(-18, 'px'))]),
  ]),
  RaftUtility(
    'top-[calc((1em-var(--message-reference-em))/4)]',
    32,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('top', CssCalc(_v815))]),
    ],
  ),
  RaftUtility(
    'top-[calc((var(--text-body--line-height)-var(--text-mono-meta--line-height))/2)]',
    33,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('top', CssNum(4, 'px'))]),
      RaftLayer(
        'self',
        ['pointer-fine', 'width>=768'],
        1000,
        [RaftDecl('top', CssNum(2, 'px'))],
      ),
    ],
  ),
  RaftUtility(
    'top-[calc(max(var(--toast-viewport-top,0px),env(safe-area-inset-top))+1rem)]',
    34,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('top', CssCalc(_v819))]),
    ],
  ),
  RaftUtility(
    'top-[calc(var(--control-embedded-inset)-1px)]',
    35,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('top', CssCalc(_v376))]),
    ],
  ),
  RaftUtility('top-auto', 36, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('top', CssKeyword('auto'))]),
  ]),
  RaftUtility('touch-manipulation', 433, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('touch-action', _v820)]),
  ]),
  RaftUtility('touch-none', 434, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('touch-action', CssKeyword('none'))]),
  ]),
  RaftUtility('tracking-[-0.005em]', 847, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-tracking', CssNum(-0.005, 'em')),
      RaftDecl('letter-spacing', CssNum(-0.005, 'em')),
    ]),
  ]),
  RaftUtility('tracking-[-0.01em]', 846, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-tracking', CssNum(-0.01, 'em')),
      RaftDecl('letter-spacing', CssNum(-0.01, 'em')),
    ]),
  ]),
  RaftUtility('tracking-normal', 848, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('--tw-tracking', CssNum(0, 'em')),
      RaftDecl('letter-spacing', CssNum(0, 'em')),
    ]),
  ]),
  RaftUtility(
    'transform-[translate3d(calc(var(--drawer-swipe-x,0px)+var(--drawer-stack-x,0px)),calc(var(--drawer-swipe-y,0px)+var(--drawer-stack-y,0px)),0)_scale(var(--drawer-stack-scale))]',
    422,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transform', CssSeq([_v827, _v828])),
      ]),
    ],
  ),
  RaftUtility(
    'transform-[translateX(var(--toast-swipe-movement-x))_translateY(calc(var(--toast-swipe-movement-y)+(var(--toast-index)*var(--toast-peek)*var(--toast-peek-dir))))_scale(var(--toast-scale))]',
    423,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('transform', _v835)]),
    ],
  ),
  RaftUtility('transform-gpu', 424, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('transform', _v842)]),
  ]),
  RaftUtility(
    'transition-[background-color,box-shadow,color]',
    943,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v843),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[background-color,box-shadow,transform]',
    944,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v844),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[background-color,box-shadow]',
    945,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', CssList([_v3, _v4])),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[background-color,color,border-color,box-shadow,transform]',
    946,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v845),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[background-color,color,box-shadow,transform]',
    947,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v846),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[background-color,color,opacity,box-shadow,transform]',
    948,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v847),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[background-color,color]',
    949,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v848),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[border-color,opacity,box-shadow]',
    950,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v849),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[color,background-color,opacity]',
    951,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v850),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility('transition-[filter,opacity]', 952, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transition-property', _v851),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('transition-[height]', 953, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transition-property', CssKeyword('height')),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility(
    'transition-[opacity,transform]',
    954,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v852),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[transform,height,opacity,filter]',
    955,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v853),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[transform,opacity,height]',
    956,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v854),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[translate,opacity,scale]',
    957,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v855),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility(
    'transition-[width,background-color]',
    958,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('transition-property', _v856),
        RaftDecl('transition-timing-function', _v7),
        RaftDecl('transition-duration', _v8),
      ]),
    ],
  ),
  RaftUtility('transition-all', 959, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transition-property', CssKeyword('all')),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('transition-colors', 960, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transition-property', _v310),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('transition-opacity', 961, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transition-property', CssKeyword('opacity')),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('transition-shadow', 962, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transition-property', _v4),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('transition-transform', 963, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('transition-property', _v37),
      RaftDecl('transition-timing-function', _v7),
      RaftDecl('transition-duration', _v8),
    ]),
  ]),
  RaftUtility('translate-none', 418, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('translate', CssKeyword('none'))]),
  ]),
  RaftUtility(
    'translate-y-[calc(var(--pull-distance)-100%)]',
    417,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [
        RaftDecl('--tw-translate-y', CssCalc(_v858)),
        RaftDecl('translate', CssSeq([_v78, _v79])),
      ]),
    ],
  ),
  RaftUtility('truncate', 514, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-x', CssKeyword('hidden')),
      RaftDecl('overflow-y', CssKeyword('hidden')),
      RaftDecl('text-overflow', CssKeyword('ellipsis')),
      RaftDecl('white-space', CssKeyword('nowrap')),
    ]),
  ]),
  RaftUtility('underline', 903, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-decoration-line', CssKeyword('underline')),
    ]),
  ]),
  RaftUtility('underline-offset-2', 909, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-underline-offset', CssNum(2, 'px')),
    ]),
  ]),
  RaftUtility('underline-offset-[3px]', 910, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('text-underline-offset', CssNum(3, 'px')),
    ]),
  ]),
  RaftUtility('w-(--anchor-width)', 300, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', _v627)]),
  ]),
  RaftUtility(
    'w-(--inbox-item-skeleton-body)',
    301,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', _v859)]),
    ],
  ),
  RaftUtility(
    'w-(--inbox-item-skeleton-context)',
    302,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', _v860)]),
    ],
  ),
  RaftUtility(
    'w-(--inbox-item-skeleton-title)',
    303,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', _v861)]),
    ],
  ),
  RaftUtility(
    'w-(--list-row-skeleton-description)',
    304,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', _v862)]),
    ],
  ),
  RaftUtility(
    'w-(--list-row-skeleton-title)',
    305,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', _v863)]),
    ],
  ),
  RaftUtility('w-(--rail-width)', 306, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', _v724)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('width', _v231)],
    ),
  ]),
  RaftUtility('w-(--switch-width)', 307, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', _v418)]),
    RaftLayer(
      'self',
      ['pointer-fine', 'width>=768'],
      1000,
      [RaftDecl('width', CssNum(38, 'px'))],
    ),
  ]),
  RaftUtility('w-0', 308, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(0, 'px'))]),
  ]),
  RaftUtility('w-10', 317, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(40, 'px'))]),
  ]),
  RaftUtility('w-11', 318, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(44, 'px'))]),
  ]),
  RaftUtility('w-16', 319, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(64, 'px'))]),
  ]),
  RaftUtility('w-2', 309, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(8, 'px'))]),
  ]),
  RaftUtility('w-2.5', 310, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(10, 'px'))]),
  ]),
  RaftUtility('w-22', 320, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(88, 'px'))]),
  ]),
  RaftUtility('w-28', 321, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(112, 'px'))]),
  ]),
  RaftUtility('w-3', 311, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(12, 'px'))]),
  ]),
  RaftUtility('w-44', 322, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(176, 'px'))]),
  ]),
  RaftUtility('w-5', 312, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(20, 'px'))]),
  ]),
  RaftUtility('w-52', 323, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(208, 'px'))]),
  ]),
  RaftUtility('w-56', 324, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(224, 'px'))]),
  ]),
  RaftUtility('w-6', 313, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(24, 'px'))]),
  ]),
  RaftUtility('w-7', 314, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(28, 'px'))]),
  ]),
  RaftUtility('w-8', 315, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(32, 'px'))]),
  ]),
  RaftUtility('w-80', 325, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(320, 'px'))]),
  ]),
  RaftUtility('w-9', 316, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(36, 'px'))]),
  ]),
  RaftUtility('w-[1.5px]', 326, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(1.5, 'px'))]),
  ]),
  RaftUtility('w-[232px]', 328, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(232, 'px'))]),
  ]),
  RaftUtility('w-[300px]', 329, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(300, 'px'))]),
  ]),
  RaftUtility('w-[35px]', 327, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(35, 'px'))]),
  ]),
  RaftUtility('w-[380px]', 330, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(380, 'px'))]),
  ]),
  RaftUtility('w-[400px]', 331, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(400, 'px'))]),
  ]),
  RaftUtility('w-[calc(100%-2rem)]', 332, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssCalc(_v864))]),
  ]),
  RaftUtility(
    'w-[calc(var(--anchor-width)-16px)]',
    333,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', CssCalc(_v865))]),
    ],
  ),
  RaftUtility('w-[clamp(144px,20vw,224px)]', 334, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', _v866)]),
  ]),
  RaftUtility('w-[clamp(360px,32vw,520px)]', 335, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', _v867)]),
  ]),
  RaftUtility(
    'w-[min(24rem,calc(100vw-2rem))]',
    336,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', _v868)]),
    ],
  ),
  RaftUtility(
    'w-[min(var(--available-width,calc(100vw-16px)),480px)]',
    337,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('width', _v871)]),
    ],
  ),
  RaftUtility('w-auto', 338, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssKeyword('auto'))]),
  ]),
  RaftUtility('w-fit', 339, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', _v523)]),
  ]),
  RaftUtility('w-full', 340, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(100, '%'))]),
  ]),
  RaftUtility('w-max', 341, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', _v499)]),
  ]),
  RaftUtility('w-px', 342, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('width', CssNum(1, 'px'))]),
  ]),
  RaftUtility('whitespace-normal', 855, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('white-space', CssKeyword('normal')),
    ]),
  ]),
  RaftUtility('whitespace-nowrap', 856, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('white-space', CssKeyword('nowrap')),
    ]),
  ]),
  RaftUtility('whitespace-pre-wrap', 857, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('white-space', CssKeyword('pre-wrap')),
    ]),
  ]),
  RaftUtility(
    'will-change-[transform,opacity]',
    977,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('will-change', _v872)]),
    ],
  ),
  RaftUtility('will-change-transform', 978, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('will-change', CssKeyword('transform')),
    ]),
  ]),
  RaftUtility('wrap-anywhere', 851, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [
      RaftDecl('overflow-wrap', CssKeyword('anywhere')),
    ]),
  ]),
  RaftUtility('wrap-break-word', 852, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('overflow-wrap', _v97)]),
  ]),
  RaftUtility(
    'z-[calc(var(--z-index-toast)-var(--toast-index))]',
    66,
    RaftUtilityStatus.resolved,
    [
      RaftLayer('self', [], 1000, [RaftDecl('z-index', CssCalc(_v873))]),
    ],
  ),
  RaftUtility('z-base', 67, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(0))]),
  ]),
  RaftUtility('z-below', 68, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(-1))]),
  ]),
  RaftUtility('z-chrome', 69, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(35))]),
  ]),
  RaftUtility('z-control', 70, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(10))]),
  ]),
  RaftUtility('z-cover', 71, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(40))]),
  ]),
  RaftUtility('z-dialog', 72, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(50))]),
  ]),
  RaftUtility('z-dialog-layer', 73, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(60))]),
  ]),
  RaftUtility('z-drag', 74, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(999))]),
  ]),
  RaftUtility('z-float', 75, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(30))]),
  ]),
  RaftUtility('z-lightbox', 76, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(70))]),
  ]),
  RaftUtility('z-popup', 77, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(50))]),
  ]),
  RaftUtility('z-raised', 78, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(1))]),
  ]),
  RaftUtility('z-sticky', 79, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(20))]),
  ]),
  RaftUtility('z-toast', 80, RaftUtilityStatus.resolved, [
    RaftLayer('self', [], 1000, [RaftDecl('z-index', CssNum(80))]),
  ]),
];

/// `@property` registered custom properties (initial values).
const Map<String, CssValue?> raftRecipeRegistered = <String, CssValue?>{
  '--icon-inset': CssNum(0, 'px'),
  '--located-fill': _v11,
  '--message-reference-em': CssNum(0, 'px'),
  '--r-scroll-area-overflow-x-end': CssNum(0, 'px'),
  '--r-scroll-area-overflow-x-start': CssNum(0, 'px'),
  '--r-scroll-area-overflow-y-end': CssNum(0, 'px'),
  '--r-scroll-area-overflow-y-start': CssNum(0, 'px'),
  '--r-scroll-area-padding-left': CssNum(0, 'px'),
  '--r-scroll-area-padding-right': CssNum(0, 'px'),
  '--r-scroll-area-padding-top': CssNum(0, 'px'),
  '--r-scroll-area-rail-inset-bottom': CssNum(0, 'px'),
  '--r-scroll-area-rail-inset-left': CssNum(0, 'px'),
  '--r-scroll-area-rail-inset-right': CssNum(0, 'px'),
  '--r-scroll-area-rail-inset-top': CssNum(0, 'px'),
  '--r-scroll-area-viewport-height': CssNum(100, '%'),
  '--r-scroll-area-viewport-width': CssNum(100, '%'),
  '--row-width': null,
  '--tw-blur': null,
  '--tw-border-style': CssKeyword('solid'),
  '--tw-brightness': null,
  '--tw-content': CssString(''),
  '--tw-contrast': null,
  '--tw-drop-shadow': null,
  '--tw-drop-shadow-alpha': CssNum(100, '%'),
  '--tw-drop-shadow-color': null,
  '--tw-drop-shadow-size': null,
  '--tw-duration': null,
  '--tw-ease': null,
  '--tw-font-weight': null,
  '--tw-gradient-from': CssColor(0x00000000),
  '--tw-gradient-from-position': CssNum(0, '%'),
  '--tw-gradient-position': null,
  '--tw-gradient-stops': null,
  '--tw-gradient-to': CssColor(0x00000000),
  '--tw-gradient-to-position': CssNum(100, '%'),
  '--tw-gradient-via': CssColor(0x00000000),
  '--tw-gradient-via-position': CssNum(50, '%'),
  '--tw-gradient-via-stops': null,
  '--tw-grayscale': null,
  '--tw-hue-rotate': null,
  '--tw-inset-ring-color': null,
  '--tw-inset-ring-shadow': _v24,
  '--tw-inset-shadow': _v24,
  '--tw-inset-shadow-alpha': CssNum(100, '%'),
  '--tw-inset-shadow-color': null,
  '--tw-invert': null,
  '--tw-leading': null,
  '--tw-numeric-figure': null,
  '--tw-numeric-fraction': null,
  '--tw-numeric-spacing': null,
  '--tw-opacity': null,
  '--tw-ordinal': null,
  '--tw-outline-style': CssKeyword('solid'),
  '--tw-ring-color': null,
  '--tw-ring-inset': null,
  '--tw-ring-offset-color': CssColor(0xFFFFFFFF),
  '--tw-ring-offset-shadow': _v24,
  '--tw-ring-offset-width': CssNum(0, 'px'),
  '--tw-ring-shadow': _v24,
  '--tw-rotate-x': null,
  '--tw-rotate-y': null,
  '--tw-rotate-z': null,
  '--tw-saturate': null,
  '--tw-scale-x': CssNum(1),
  '--tw-scale-y': CssNum(1),
  '--tw-scale-z': CssNum(1),
  '--tw-sepia': null,
  '--tw-shadow': _v24,
  '--tw-shadow-alpha': CssNum(100, '%'),
  '--tw-shadow-color': null,
  '--tw-skew-x': null,
  '--tw-skew-y': null,
  '--tw-slashed-zero': null,
  '--tw-tracking': null,
  '--tw-translate-x': CssNum(0),
  '--tw-translate-y': CssNum(0),
  '--tw-translate-z': CssNum(0),
};

const RaftRecipeEngine raftRecipeEngine = RaftRecipeEngine(
  raftRecipeUtilities,
  raftRecipeRegistered,
);

const _v0 = CssVar('--field-font-weight', null, 'fieldFontWeight');
const _v1 = CssKeyword('space-between');
const _v2 = CssVar('--control-embedded-size', null, 'controlEmbeddedSize');
const _v3 = CssKeyword('background-color');
const _v4 = CssKeyword('box-shadow');
const _v5 = CssList([CssKeyword('color'), _v3, _v4]);
const _v6 = CssFunction('cubic-bezier', [
  CssNum(0.4),
  CssNum(0),
  CssNum(0.2),
  CssNum(1),
]);
const _v7 = CssVar('--tw-ease', _v6);
const _v8 = CssVar('--tw-duration', CssNum(150, 'ms'));
const _v9 = CssFunction('cubic-bezier', [
  CssNum(0.16),
  CssNum(1),
  CssNum(0.3),
  CssNum(1),
]);
const _v10 = CssList([
  CssKeyword('opacity'),
  CssKeyword('filter'),
  CssKeyword('scale'),
]);
const _v11 = CssColor(0x00000000, 'transparent');
const _v12 = CssVar('--tw-border-style');
const _v13 = CssVar('--tw-ring-inset', CssSeq([]));
const _v14 = CssVar('--tw-ring-offset-width');
const _v15 = CssOp('+', CssNum(0, 'px'), _v14);
const _v16 = CssKeyword('currentcolor');
const _v17 = CssVar('--tw-ring-color', _v16);
const _v18 = CssSeq([
  _v13,
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssCalc(_v15),
  _v17,
]);
const _v19 = CssVar('--tw-inset-shadow');
const _v20 = CssVar('--tw-inset-ring-shadow');
const _v21 = CssVar('--tw-ring-offset-shadow');
const _v22 = CssVar('--tw-ring-shadow');
const _v23 = CssList([_v19, _v20, _v21, _v22, CssVar('--tw-shadow')]);
const _v24 = CssSeq([CssNum(0), CssNum(0), CssColor(0x00000000)]);
const _v25 = CssVar('--fill-frame-medium', null, 'fillFrameMedium');
const _v26 = CssFunction('linear-gradient', [_v25, _v25]);
const _v27 = CssVar('--layer-frame-active', null, 'layerFrameActive');
const _v28 = CssVar('--line-frame-active', null, 'lineFrameActive');
const _v29 = CssVar(
  '--foreground-on-frame-active',
  null,
  'foregroundOnFrameActive',
);
const _v30 = CssVar('--foreground-on-frame', null, 'foregroundOnFrame');
const _v31 = CssVar(
  '--foreground-on-frame-muted',
  null,
  'foregroundOnFrameMuted',
);
const _v32 = CssKeyword('sans-serif');
const _v33 = CssList([CssKeyword('system-ui'), _v32]);
const _v34 = CssVar('--sans-font', _v33, 'sansFont');
const _v35 = CssVar('--tw-leading', CssNum(18, 'px'));
const _v36 = CssVar('--foreground-hint', null, 'foregroundHint');
const _v37 = CssList([
  CssKeyword('transform'),
  CssKeyword('translate'),
  CssKeyword('scale'),
  CssKeyword('rotate'),
]);
const _v38 = CssKeyword('inline-flex');
const _v39 = CssOp('-', CssNum(1, 'lh'), CssNum(19, 'px'));
const _v40 = CssOp('/', _v39, CssNum(2));
const _v41 = CssVar('--header-air', null, 'headerAir');
const _v42 = CssOp('+', _v41, CssNum(1.5, 'px'));
const _v43 = CssOp('*', _v42, CssNum(-1));
const _v44 = CssOp('-', CssNum(1, 'lh'), CssNum(20, 'px'));
const _v45 = CssOp('/', _v44, CssNum(2));
const _v46 = CssFunction('min', [CssNum(100, '%'), CssNum(384, 'px')]);
const _v47 = CssOp('*', CssVar('--ig-hit'), CssNum(-1));
const _v48 = CssOp('*', CssNum(2), CssVar('--ig-hit'));
const _v49 = CssOp('+', CssNum(100, '%'), _v48);
const _v50 = CssKeyword('inline-block');
const _v51 = CssOp('-', CssNum(0.5, 'lh'), CssNum(50, '%'));
const _v52 = CssSeq([CssNum(0), CssCalc(_v51)]);
const _v53 = CssKeyword('flex-start');
const _v54 = CssOp('-', CssNum(1, 'lh'), CssVar('--lead-dot'));
const _v55 = CssOp('/', _v54, CssNum(2));
const _v56 = CssOp('+', CssNum(50, '%'), CssNum(6, 'px'));
const _v57 = CssVar('--switch-height', null, 'switchHeight');
const _v58 = CssOp('-', CssNum(1, 'lh'), _v57);
const _v59 = CssOp('/', _v58, CssNum(2));
const _v60 = CssOp('-', CssNum(1, 'lh'), CssNum(22, 'px'));
const _v61 = CssOp('/', _v60, CssNum(2));
const _v62 = CssKeyword('safe-area-inset-right');
const _v63 = CssFunction('env', [_v62, CssNum(0, 'px')]);
const _v64 = CssOp('+', CssNum(16, 'px'), _v63);
const _v65 = CssKeyword('safe-area-inset-top');
const _v66 = CssFunction('env', [_v65, CssNum(0, 'px')]);
const _v67 = CssOp('+', CssNum(16, 'px'), _v66);
const _v68 = CssVar('--inbox-item-aside-room', CssNum(0, 'px'));
const _v69 = CssVar('--inbox-item-reveal-aside', CssNum(0));
const _v70 = CssVar('--inbox-item-revealed', CssNum(0));
const _v71 = CssOp('-', CssNum(1), CssOp('*', _v69, _v70));
const _v72 = CssOp('*', CssVar('--icon-inset'), CssNum(-1));
const _v73 = CssVar('--title-trigger-inset');
const _v74 = CssOp('*', _v73, CssNum(-1));
const _v75 = CssOp('-', CssNum(32, 'px'), CssNum(1, 'lh'));
const _v76 = CssOp('/', _v75, CssNum(2));
const _v77 = CssOp('*', _v76, CssNum(-1));
const _v78 = CssVar('--tw-translate-x');
const _v79 = CssVar('--tw-translate-y');
const _v80 = CssKeyword('inline-size');
const _v81 = CssKeyword('announcement');
const _v82 = CssFunction('inset', [CssNum(50, '%')]);
const _v83 = CssVar('--segment-size');
const _v84 = CssSeq([CssKeyword('span'), CssNum(2)]);
const _v85 = CssVar('--banner-text-col', CssNum(1));
const _v86 = CssOp('+', _v85, CssNum(1));
const _v87 = CssVar('--banner-last-row', CssNum(1));
const _v88 = CssVar('--toast-title-only-min-h', CssNum(36, 'px'));
const _v89 = CssVar('--toast-title-only-min-w', CssNum(112, 'px'));
const _v90 = CssVar('--toast-title-only-px', CssNum(12, 'px'));
const _v91 = CssVar('--toast-title-only-py', CssNum(8, 'px'));
const _v92 = CssVar('--control-embedded-inset', null, 'controlEmbeddedInset');
const _v93 = CssOp('-', _v92, CssNum(12, 'px'));
const _v94 = CssOp('-', _v93, CssNum(1, 'px'));
const _v95 = CssOp('+', CssNum(100, '%'), CssNum(7, 'px'));
const _v96 = CssOp('+', CssNum(100, '%'), CssNum(6, 'px'));
const _v97 = CssKeyword('break-word');
const _v98 = CssVar('--fill-medium', null, 'fillMedium');
const _v99 = CssVar('--foreground', null, 'foreground');
const _v100 = CssVar('--foreground-muted', null, 'foregroundMuted');
const _v101 = CssOp('-', CssNum(1, 'lh'), CssNum(14, 'px'));
const _v102 = CssOp('/', _v101, CssNum(2));
const _v103 = CssOp('-', CssNum(1, 'lh'), CssNum(16, 'px'));
const _v104 = CssOp('/', _v103, CssNum(2));
const _v105 = CssVar('--control-icon-size', null, 'controlIconSize');
const _v106 = CssVar('--read-mark', null, 'readMark');
const _v107 = CssVar('--fill-subtle', null, 'fillSubtle');
const _v108 = CssFunction('translatey', [CssNum(120, '%')]);
const _v109 = CssFunction('scale', [CssNum(0.98)]);
const _v110 = CssFunction('minmax', [CssNum(0), CssNum(1, 'fr')]);
const _v111 = CssSeq([CssKeyword('auto'), _v110, CssKeyword('auto')]);
const _v112 = CssSeq([CssNum(1), CssSlash(), CssNum(-1)]);
const _v113 = CssNum(1.3333333333333333);
const _v114 = CssVar('--tw-leading', _v113);
const _v115 = CssVar('--mi-avatar', CssNum(35, 'px'));
const _v116 = CssFunction('cubic-bezier', [
  CssNum(0),
  CssNum(0),
  CssNum(0.2),
  CssNum(1),
]);
const _v117 = CssKeyword('safe-area-inset-bottom');
const _v118 = CssFunction('env', [_v117, CssNum(0, 'px')]);
const _v119 = CssFunction('max', [CssNum(16, 'px'), CssCalc(_v118)]);
const _v120 = CssVar('--focus-ring', null, 'focusRing');
const _v121 = CssVar('--tw-leading', CssNum(1.4));
const _v122 = CssNum(1.5555555555555556);
const _v123 = CssVar('--tw-leading', _v122);
const _v124 = CssVar('--tw-leading', CssNum(1.5));
const _v125 = CssVar('--tw-inset-ring-color', _v16);
const _v126 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(2, 'px'),
  _v125,
]);
const _v127 = CssVar('--shiki-light', _v16);
const _v128 = CssVar('--attention-400', null, 'attention400');
const _v129 = CssKeyword('ui-monospace');
const _v130 = CssList([_v129, CssKeyword('monospace')]);
const _v131 = CssVar('--mono-font', _v130, 'monoFont');
const _v132 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1.5, 'px'),
  _v125,
]);
const _v133 = CssVar('--sticker-ink', null, 'stickerInk');
const _v134 = CssOp('+', CssNum(1.5, 'px'), _v14);
const _v135 = CssSeq([
  _v13,
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssCalc(_v134),
  _v17,
]);
const _v136 = CssVar('--sticker-edge', null, 'stickerEdge');
const _v137 = CssVar('--tw-leading', CssNum(16, 'px'));
const _v138 = CssKeyword('non-scaling-stroke');
const _v139 = CssVar('--badge-ring-light');
const _v140 = CssVar('--cell-inset-x');
const _v141 = CssVar('--scrollbar-size', CssNum(0, 'px'));
const _v142 = CssOp('-', _v140, _v141);
const _v143 = CssFunction('max', [CssNum(0, 'px'), CssCalc(_v142)]);
const _v144 = CssVar('--drawer-exit-x', CssNum(0, 'px'));
const _v145 = CssVar('--drawer-exit-y', CssNum(0, 'px'));
const _v146 = CssFunction('translate3d', [_v144, _v145, CssNum(0)]);
const _v147 = CssOp('*', CssNum(2), _v92);
const _v148 = CssOp('-', CssNum(32, 'px'), _v147);
const _v149 = CssVar('--drawer-height', CssKeyword('auto'));
const _v150 = CssFunction('cubic-bezier', [
  CssNum(0.32),
  CssNum(0.72),
  CssNum(0),
  CssNum(1),
]);
const _v151 = CssVar('--drawer-inset');
const _v152 = CssOp('-', CssNum(-100, '%'), _v151);
const _v153 = CssOp('-', _v152, CssNum(2, 'px'));
const _v154 = CssOp('+', CssNum(100, '%'), _v151);
const _v155 = CssOp('+', _v154, CssNum(2, 'px'));
const _v156 = CssVar('--nested-drawers');
const _v157 = CssVar('--drawer-stack-progress');
const _v158 = CssOp('-', _v156, _v157);
const _v159 = CssVar('--drawer-stack-peek');
const _v160 = CssOp('*', _v158, _v159);
const _v161 = CssFunction('max', [CssNum(0, 'px'), CssCalc(_v160)]);
const _v162 = CssVar('--drawer-swipe-progress');
const _v163 = CssFunction('clamp', [CssNum(0), CssCalc(_v162), CssNum(1)]);
const _v164 = CssVar('--drawer-stack-step');
const _v165 = CssOp('*', _v156, _v164);
const _v166 = CssOp('-', CssNum(1), _v165);
const _v167 = CssFunction('max', [CssNum(0), CssCalc(_v166)]);
const _v168 = CssVar('--drawer-stack-scale-base');
const _v169 = CssOp('*', _v164, _v157);
const _v170 = CssOp('+', _v168, _v169);
const _v171 = CssFunction('clamp', [CssNum(0), CssCalc(_v170), CssNum(1)]);
const _v172 = CssVar('--drawer-stack-shrink');
const _v173 = CssVar('--drawer-stack-size');
const _v174 = CssOp('*', _v172, _v173);
const _v175 = CssVar('--drawer-stack-scale');
const _v176 = CssOp('-', CssNum(1), _v175);
const _v177 = CssVar('--drawer-height');
const _v178 = CssVar('--drawer-frontmost-height', _v177);
const _v179 = CssFunction('max', [CssNum(0, 'px'), CssCalc(_v178)]);
const _v180 = CssVar('--drawer-stack-offset');
const _v181 = CssOp('-', CssNum(0, 'px'), _v180);
const _v182 = CssVar('--drawer-stack-shrink-offset');
const _v183 = CssOp('-', _v181, _v182);
const _v184 = CssOp('+', _v180, _v182);
const _v185 = CssVar('--drawer-swipe-movement-x');
const _v186 = CssVar('--drawer-snap-point-offset', CssNum(0, 'px'));
const _v187 = CssVar('--drawer-swipe-movement-y');
const _v188 = CssOp('+', _v186, _v187);
const _v189 = CssSeq([CssNum(0, '%'), CssNum(50, '%')]);
const _v190 = CssSeq([CssNum(100, '%'), CssNum(50, '%')]);
const _v191 = CssSeq([CssNum(50, '%'), CssNum(0, '%')]);
const _v192 = CssSeq([CssNum(50, '%'), CssNum(100, '%')]);
const _v193 = CssVar('--bar-button-size', null, 'barButtonSize');
const _v194 = CssOp('-', _v193, _v105);
const _v195 = CssOp('/', _v194, CssNum(2));
const _v196 = CssVar('--control-height', null, 'controlHeight');
const _v197 = CssOp('-', _v196, _v105);
const _v198 = CssOp('/', _v197, CssNum(2));
const _v199 = CssVar('--frame-item-height', null, 'frameItemHeight');
const _v200 = CssOp('-', _v199, CssNum(20, 'px'));
const _v201 = CssOp('/', _v200, CssNum(2));
const _v202 = CssVar('--info', null, 'info');
const _v203 = CssVar('--warning', null, 'warning');
const _v204 = CssVar('--warning-strong', null, 'warningStrong');
const _v205 = CssVar('--located-fill');
const _v206 = CssVar('--danger', null, 'danger');
const _v207 = CssVar('--success', null, 'success');
const _v208 = CssVar('--progress-color');
const _v209 = CssVar('--fill-muted', null, 'fillMuted');
const _v210 = CssVar('--header-height', null, 'headerHeight');
const _v211 = CssVar('--palette-stone-400', null, 'paletteStone400');
const _v212 = CssVar('--presence-busy', null, 'presenceBusy');
const _v213 = CssVar('--presence-offline', null, 'presenceOffline');
const _v214 = CssOp('*', CssVar('--toast-index'), CssNum(0.04));
const _v215 = CssOp('-', CssNum(1), _v214);
const _v216 = CssFunction('max', [CssNum(0.84), CssCalc(_v215)]);
const _v217 = CssVar('--toast-height');
const _v218 = CssVar('--toast-frontmost-height', _v217);
const _v219 = CssVar('--toast-offset-y');
const _v220 = CssOp('*', _v219, CssNum(-1));
const _v221 = CssOp('*', CssVar('--toast-index'), CssVar('--toast-gap'));
const _v222 = CssOp('-', _v220, _v221);
const _v223 = CssVar('--toast-swipe-movement-y');
const _v224 = CssOp('+', _v222, _v223);
const _v225 = CssFunction('linear-gradient', [_v107, _v107]);
const _v226 = CssVar('--header-height-short', null, 'headerHeightShort');
const _v227 = CssVar('--control-air', null, 'controlAir');
const _v228 = CssOp('*', CssNum(2), _v227);
const _v229 = CssOp('+', CssNum(28, 'px'), _v228);
const _v230 = CssVar('--raft-frame-inset-start', CssNum(0, 'px'));
const _v231 = CssVar('--rail-width-short', null, 'railWidthShort');
const _v232 = CssOp('-', _v231, CssNum(1, 'px'));
const _v233 = CssVar('--rail-item-short', null, 'railItemShort');
const _v234 = CssOp('-', _v232, _v233);
const _v235 = CssOp('/', _v234, CssNum(2));
const _v236 = CssOp('+', _v230, _v235);
const _v237 = CssOp('-', _v92, CssNum(8, 'px'));
const _v238 = CssOp('-', _v237, CssNum(1, 'px'));
const _v239 = CssVar('--line-hairline', null, 'lineHairline');
const _v240 = CssVar('--settings-row-inset', null, 'settingsRowInset');
const _v241 = CssFunction('translatey', [CssNum(-120, '%')]);
const _v242 = CssVar('--brand-400', null, 'brand400');
const _v243 = CssFunction('linear-gradient', [_v98, _v98]);
const _v244 = CssVar('--ca-overlay-border', CssNum(2, 'px'));
const _v245 = CssSeq([CssKeyword('auto'), CssNum(1, 'lh')]);
const _v246 = CssVar('--inbox-item-content-display', CssKeyword('block'));
const _v247 = CssVar('--inbox-item-time-display', CssKeyword('none'));
const _v248 = CssFunction('max', [CssNum(0, 'px'), CssCalc(_v45)]);
const _v249 = CssOp('+', _v248, CssNum(4, 'px'));
const _v250 = CssOp('*', _v249, CssNum(-1));
const _v251 = CssOp('+', _v248, CssNum(5.5, 'px'));
const _v252 = CssOp('*', _v251, CssNum(-1));
const _v253 = CssVar('--mi-toolbar-pe', CssKeyword('none'));
const _v254 = CssKeyword('alphabetic');
const _v255 = CssSeq([CssKeyword('trim-both'), CssKeyword('cap'), _v254]);
const _v256 = CssVar('--foreground-on-hud', null, 'foregroundOnHud');
const _v257 = CssSeq([CssKeyword('in'), CssKeyword('oklab')]);
const _v258 = CssSeq([_v256, CssNum(15, '%')]);
const _v259 = CssFunction('color-mix', [_v257, _v258, _v11]);
const _v260 = CssVar('--brand-soft', null, 'brandSoft');
const _v261 = CssVar('--sticker-medium', null, 'stickerMedium');
const _v262 = CssFunction('linear-gradient', [_v261, _v261]);
const _v263 = CssOp('-', CssNum(44, 'px'), _v199);
const _v264 = CssOp('/', _v263, CssNum(2));
const _v265 = CssOp('+', _v264, CssNum(1.5, 'px'));
const _v266 = CssOp('*', _v265, CssNum(-1));
const _v267 = CssVar('--control-hit-inset', null, 'controlHitInset');
const _v268 = CssOp('*', CssNum(2), _v267);
const _v269 = CssOp('+', _v196, _v268);
const _v270 = CssOp('-', _v269, _v193);
const _v271 = CssOp('/', _v270, CssNum(2));
const _v272 = CssOp('+', _v271, CssNum(1.5, 'px'));
const _v273 = CssOp('*', _v272, CssNum(-1));
const _v274 = CssOp('+', _v267, CssNum(1.5, 'px'));
const _v275 = CssOp('*', _v274, CssNum(-1));
const _v276 = CssOp('-', CssNum(44, 'px'), _v57);
const _v277 = CssOp('/', _v276, CssNum(2));
const _v278 = CssOp('+', _v277, CssNum(1.5, 'px'));
const _v279 = CssOp('*', _v278, CssNum(-1));
const _v280 = CssVar('--frame-decor-rail', CssKeyword('none'));
const _v281 = CssSeq([CssKeyword('center'), CssKeyword('bottom')]);
const _v282 = CssOp('-', CssNum(100, '%'), CssNum(44, 'px'));
const _v283 = CssOp('/', _v282, CssNum(2));
const _v284 = CssFunction('min', [CssNum(0, 'px'), CssCalc(_v283)]);
const _v285 = CssKeyword('raft-toast-timeout-progress');
const _v286 = CssVar('--toast-progress-duration');
const _v287 = CssSeq([
  _v285,
  _v286,
  CssKeyword('linear'),
  CssKeyword('forwards'),
]);
const _v288 = CssFunction('cubic-bezier', [
  CssNum(0.4),
  CssNum(0),
  CssNum(0.6),
  CssNum(1),
]);
const _v289 = CssSeq([
  CssKeyword('pulse'),
  CssNum(2000, 'ms'),
  _v288,
  CssKeyword('infinite'),
]);
const _v290 = CssVar('--foreground-disabled', null, 'foregroundDisabled');
const _v291 = CssKeyword('not-allowed');
const _v292 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(0, 'px'),
  _v125,
]);
const _v293 = CssVar('--selected', null, 'selected');
const _v294 = CssVar('--info-soft', null, 'infoSoft');
const _v295 = CssSeq([CssNum(16), CssSlash(), CssNum(9)]);
const _v296 = CssKeyword('min-content');
const _v297 = CssVar('--fit-scroll-basis', CssNum(0, 'px'));
const _v298 = CssVar('--inactive', null, 'inactive');
const _v299 = CssVar('--line-seam', null, 'lineSeam');
const _v300 = CssOp('+', CssVar('--toast-gap'), CssNum(3, 'px'));
const _v301 = CssVar('--list-row-rule-start');
const _v302 = CssVar('--cell-inset-end');
const _v303 = CssNum(3.4028234663852886e+38, 'px');
const _v304 = CssKeyword('border-color');
const _v305 = CssKeyword('outline-color');
const _v306 = CssKeyword('text-decoration-color');
const _v307 = CssKeyword('--tw-gradient-from');
const _v308 = CssKeyword('--tw-gradient-via');
const _v309 = CssKeyword('--tw-gradient-to');
const _v310 = CssList([
  CssKeyword('color'),
  _v3,
  _v304,
  _v305,
  _v306,
  CssKeyword('fill'),
  CssKeyword('stroke'),
  _v307,
  _v308,
  _v309,
]);
const _v311 = CssVar('--meter-indicator');
const _v312 = CssVar('--progress-indicator');
const _v313 = CssVar('--progress-track');
const _v314 = CssVar('--split-action-main-tint', _v11);
const _v315 = CssVar('--split-action-menu-tint', _v11);
const _v316 = CssVar('--status-color');
const _v317 = CssFunction('linear-gradient', [_v294, _v294]);
const _v318 = CssVar('--mi-row-fill', _v11);
const _v319 = CssFunction('linear-gradient', [_v318, _v318]);
const _v320 = CssVar('--attention-soft', null, 'attentionSoft');
const _v321 = CssColor(0xFF000000, 'oklch(0 0 0)');
const _v322 = CssKeyword('padding-box');
const _v323 = CssVar('--danger-soft', null, 'dangerSoft');
const _v324 = CssSeq([_v256, CssNum(40, '%')]);
const _v325 = CssFunction('color-mix', [_v257, _v324, _v11]);
const _v326 = CssSeq([_v99, CssNum(10, '%')]);
const _v327 = CssFunction('color-mix', [_v257, _v326, _v11]);
const _v328 = CssSeq([_v99, CssNum(15, '%')]);
const _v329 = CssFunction('color-mix', [_v257, _v328, _v11]);
const _v330 = CssSeq([_v99, CssNum(25, '%')]);
const _v331 = CssFunction('color-mix', [_v257, _v330, _v11]);
const _v332 = CssSeq([_v99, CssNum(40, '%')]);
const _v333 = CssFunction('color-mix', [_v257, _v332, _v11]);
const _v334 = CssVar('--inactive-soft', null, 'inactiveSoft');
const _v335 = CssVar('--layer-backdrop', null, 'layerBackdrop');
const _v336 = CssVar('--layer-backdrop-nested', null, 'layerBackdropNested');
const _v337 = CssVar('--layer-canvas', null, 'layerCanvas');
const _v338 = CssVar('--layer-card', null, 'layerCard');
const _v339 = CssVar('--layer-code', null, 'layerCode');
const _v340 = CssVar('--layer-frame', null, 'layerFrame');
const _v341 = CssVar('--layer-hud', null, 'layerHud');
const _v342 = CssVar('--layer-popover', null, 'layerPopover');
const _v343 = CssVar('--layer-sidebar', null, 'layerSidebar');
const _v344 = CssVar('--layer-veil', null, 'layerVeil');
const _v345 = CssSeq([CssKeyword('to'), CssKeyword('top')]);
const _v346 = CssVar('--tw-gradient-stops');
const _v347 = CssFunction('linear-gradient', [_v346]);
const _v348 = CssSeq([
  CssKeyword('to'),
  CssKeyword('top'),
  CssKeyword('in'),
  CssKeyword('oklab'),
]);
const _v349 = CssVar('--palette-lavender-400', null, 'paletteLavender400');
const _v350 = CssVar('--presence-busy-soft', null, 'presenceBusySoft');
const _v351 = CssVar('--presence-online', null, 'presenceOnline');
const _v352 = CssVar('--sticker-paper', null, 'stickerPaper');
const _v353 = CssVar('--success-soft', null, 'successSoft');
const _v354 = CssVar('--task-status-closed-soft', null, 'taskStatusClosedSoft');
const _v355 = CssVar('--task-status-done-soft', null, 'taskStatusDoneSoft');
const _v356 = CssVar(
  '--task-status-in-progress-soft',
  null,
  'taskStatusInProgressSoft',
);
const _v357 = CssVar(
  '--task-status-in-review-soft',
  null,
  'taskStatusInReviewSoft',
);
const _v358 = CssVar('--task-status-todo-soft', null, 'taskStatusTodoSoft');
const _v359 = CssVar('--warning-soft', null, 'warningSoft');
const _v360 = CssVar('--you', null, 'you');
const _v361 = CssVar('--danger-strong', null, 'dangerStrong');
const _v362 = CssVar('--line-field', null, 'lineField');
const _v363 = CssVar('--line-strong', null, 'lineStrong');
const _v364 = CssSeq([_v352, CssNum(40, '%')]);
const _v365 = CssFunction('color-mix', [_v257, _v364, _v11]);
const _v366 = CssVar('--timeline-gap-message', null, 'timelineGapMessage');
const _v367 = CssVar('--timeline-row-inset', null, 'timelineRowInset');
const _v368 = CssOp('*', CssNum(2), _v367);
const _v369 = CssOp('-', _v366, _v368);
const _v370 = CssVar('--message-list-bottom-inset', CssNum(0, 'px'));
const _v371 = CssOp('+', CssNum(12, 'px'), _v370);
const _v372 = CssVar('--toast-viewport-bottom', CssNum(0, 'px'));
const _v373 = CssFunction('env', [_v117]);
const _v374 = CssFunction('max', [CssCalc(_v372), CssCalc(_v373)]);
const _v375 = CssOp('+', _v374, CssNum(16, 'px'));
const _v376 = CssOp('-', _v92, CssNum(1, 'px'));
const _v377 = CssKeyword('border-box');
const _v378 = CssKeyword('inline-end');
const _v379 = CssSeq([CssNum(-2), CssSlash(), CssNum(-1)]);
const _v380 = CssVar('--banner-action-end', CssNum(-1));
const _v381 = CssVar('--inbox-item-content-end');
const _v382 = CssSeq([
  CssKeyword('span'),
  CssNum(2),
  CssSlash(),
  CssKeyword('span'),
  CssNum(2),
]);
const _v383 = CssVar('--card-text-col', CssNum(1));
const _v384 = CssVar('--card-trailing-col', CssNum(2));
const _v385 = CssVar('--shiki-dark', _v16);
const _v386 = CssVar('--badge-ring-dark');
const _v387 = CssVar('--tw-shadow-color', _v318);
const _v388 = CssSeq([CssNum(0), CssNum(0), CssNum(0), CssNum(3, 'px'), _v387]);
const _v389 = CssVar('--tw-shadow-color', _v337);
const _v390 = CssSeq([CssNum(0), CssNum(0), CssNum(0), CssNum(3, 'px'), _v389]);
const _v391 = CssVar('--fill-cell-selected', null, 'fillCellSelected');
const _v392 = CssVar('--opacity-dimmed', null, 'opacityDimmed');
const _v393 = CssSeq([CssVar('--tw-scale-x'), CssVar('--tw-scale-y')]);
const _v394 = CssFunction('repeat', [CssNum(3), _v110]);
const _v395 = CssVar('--control-radius', null, 'controlRadius');
const _v396 = CssFunction('blur', [CssNum(1, 'px')]);
const _v397 = CssVar('--tw-blur', CssSeq([]));
const _v398 = CssVar('--tw-brightness', CssSeq([]));
const _v399 = CssVar('--tw-contrast', CssSeq([]));
const _v400 = CssVar('--tw-grayscale', CssSeq([]));
const _v401 = CssVar('--tw-hue-rotate', CssSeq([]));
const _v402 = CssVar('--tw-invert', CssSeq([]));
const _v403 = CssVar('--tw-saturate', CssSeq([]));
const _v404 = CssVar('--tw-sepia', CssSeq([]));
const _v405 = CssVar('--tw-drop-shadow', CssSeq([]));
const _v406 = CssSeq([
  _v397,
  _v398,
  _v399,
  _v400,
  _v401,
  _v402,
  _v403,
  _v404,
  _v405,
]);
const _v407 = CssVar('--tw-shadow-color', _v99);
const _v408 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(3.5, 'px'),
  _v407,
]);
const _v409 = CssSeq([
  CssKeyword('inset'),
  CssNum(-2, 'px'),
  CssNum(0),
  CssNum(0),
  _v407,
]);
const _v410 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(-2, 'px'),
  CssNum(0),
  _v407,
]);
const _v411 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(2, 'px'),
  CssNum(0),
  _v407,
]);
const _v412 = CssSeq([
  CssKeyword('inset'),
  CssNum(2, 'px'),
  CssNum(0),
  CssNum(0),
  _v407,
]);
const _v413 = CssVar('--elevation-float', null, 'elevationFloat');
const _v414 = CssVar('--tw-shadow-color', _v290);
const _v415 = CssSeq([
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1.5, 'px'),
  _v414,
]);
const _v416 = CssVar('--tw-shadow-color', _v133);
const _v417 = CssSeq([
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1.5, 'px'),
  _v416,
]);
const _v418 = CssVar('--switch-width', null, 'switchWidth');
const _v419 = CssCalc(CssOp('-', _v418, _v57));
const _v420 = CssFunction('grayscale', [CssNum(100, '%')]);
const _v421 = CssFunction('blur', [CssVar('--drawer-blur')]);
const _v422 = CssOp('+', _v223, CssNum(120, '%'));
const _v423 = CssFunction('translatey', [CssCalc(_v422)]);
const _v424 = CssVar('--toast-swipe-movement-x');
const _v425 = CssOp('-', _v424, CssNum(120, '%'));
const _v426 = CssFunction('translatex', [CssCalc(_v425)]);
const _v427 = CssFunction('translatey', [CssVar('--toast-y')]);
const _v428 = CssOp('+', _v424, CssNum(120, '%'));
const _v429 = CssFunction('translatex', [CssCalc(_v428)]);
const _v430 = CssOp('-', _v223, CssNum(120, '%'));
const _v431 = CssFunction('translatey', [CssCalc(_v430)]);
const _v432 = CssVar('--drawer-swipe-strength', CssNum(1));
const _v433 = CssOp('*', _v432, CssNum(180, 'ms'));
const _v434 = CssVar('--closed-transform');
const _v435 = CssFunction('scale', [CssNum(0.99)]);
const _v436 = CssFunction('translatex', [_v424]);
const _v437 = CssFunction('scale', [CssNum(1)]);
const _v438 = CssSeq([_v436, _v427, _v437]);
const _v439 = CssSeq([_v110, CssKeyword('auto')]);
const _v440 = CssSeq([CssKeyword('auto'), _v110]);
const _v441 = CssKeyword('raft-progress-indeterminate');
const _v442 = CssKeyword('ease-in-out');
const _v443 = CssSeq([
  _v441,
  CssNum(1400, 'ms'),
  _v442,
  CssKeyword('infinite'),
]);
const _v444 = CssSeq([CssKeyword('in'), CssKeyword('oklch')]);
const _v445 = CssSeq([_v206, CssNum(60, '%')]);
const _v446 = CssFunction('color-mix', [_v444, _v445, _v11]);
const _v447 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1, 'px'),
  _v125,
]);
const _v448 = CssVar('--drawer-frontmost-height');
const _v449 = CssOp('-', CssNum(24, 'px'), _v196);
const _v450 = CssOp('/', _v449, CssNum(2));
const _v451 = CssVar('--dialog-visible-height');
const _v452 = CssOp('-', CssOp('-', _v451, _v66), _v210);
const _v453 = CssOp('-', _v452, CssNum(16, 'px'));
const _v454 = CssVar('--dialog-visible-top');
const _v455 = CssOp('+', CssOp('+', _v454, _v66), _v210);
const _v456 = CssKeyword('column-reverse');
const _v457 = CssFunction('repeat', [CssNum(1), _v110]);
const _v458 = CssFunction('scale', [CssNum(0.97)]);
const _v459 = CssVar('--fade-edge', null, 'fadeEdge');
const _v460 = CssFunction('linear-gradient', [
  _v345,
  _v11,
  CssSeq([_v321, _v459]),
]);
const _v461 = CssVar('--foreground-link', null, 'foregroundLink');
const _v462 = CssSeq([_v461, CssNum(40, '%')]);
const _v463 = CssFunction('color-mix', [_v257, _v462, _v11]);
const _v464 = CssFunction('cubic-bezier', [
  CssNum(0.22),
  CssNum(1),
  CssNum(0.36),
  CssNum(1),
]);
const _v465 = CssSeq([CssNum(0), CssNum(1)]);
const _v466 = CssVar('--mi-owner-flex', _v465);
const _v467 = CssVar('--mi-owner-basis', CssKeyword('auto'));
const _v468 = CssKeyword('wrap-reverse');
const _v469 = CssVar('--tw-outline-style');
const _v470 = CssColor(0xFFFFFFFF, 'oklch(1 0 0)');
const _v471 = CssVar('--tw-ring-offset-color');
const _v472 = CssSeq([_v13, CssNum(0), CssNum(0), CssNum(0), _v14, _v471]);
const _v473 = CssSeq([CssKeyword('to'), CssKeyword('left')]);
const _v474 = CssVar('--mi-toolbar-width');
const _v475 = CssOp('+', _v474, CssNum(8, 'px'));
const _v476 = CssSeq([_v11, CssCalc(_v475)]);
const _v477 = CssColor(0xFF000000, 'black');
const _v478 = CssOp('+', _v474, CssNum(20, 'px'));
const _v479 = CssSeq([_v477, CssCalc(_v478)]);
const _v480 = CssFunction('linear-gradient', [_v473, _v476, _v479]);
const _v481 = CssVar('--card-title-font-weight', null, 'cardTitleFontWeight');
const _v482 = CssVar('--heading-font', _v33, 'headingFont');
const _v483 = CssVar('--frame-decor-top-end', CssNum(72, 'px'));
const _v484 = CssVar('--raft-frame-inset-end', CssNum(0, 'px'));
const _v485 = CssOp('+', _v483, _v484);
const _v486 = CssSeq([
  CssKeyword('right'),
  CssCalc(_v485),
  CssKeyword('center'),
]);
const _v487 = CssVar('--frame-decor-top', CssKeyword('none'));
const _v488 = CssVar('--tw-gradient-position');
const _v489 = CssVar('--tw-gradient-from');
const _v490 = CssVar('--tw-gradient-from-position');
const _v491 = CssVar('--tw-gradient-to');
const _v492 = CssVar('--tw-gradient-to-position');
const _v493 = CssList([
  _v488,
  CssSeq([_v489, _v490]),
  CssSeq([_v491, _v492]),
]);
const _v494 = CssVar('--tw-gradient-via-stops', _v493);
const _v495 = CssVar('--field-gap', null, 'fieldGap');
const _v496 = CssFunction('repeat', [CssNum(2), _v110]);
const _v497 = CssSeq([CssNum(1, 'fr'), CssKeyword('auto'), CssNum(1, 'fr')]);
const _v498 = CssSeq([_v110, CssKeyword('auto'), _v110]);
const _v499 = CssKeyword('max-content');
const _v500 = CssFunction('minmax', [CssNum(88, 'px'), _v499]);
const _v501 = CssVar('--spinner-pixel');
const _v502 = CssFunction('repeat', [CssNum(2), _v501]);
const _v503 = CssSeq([_v336, CssNum(70, '%')]);
const _v504 = CssFunction('color-mix', [_v257, _v503, _v11]);
const _v505 = CssSeq([_v99, CssNum(20, '%')]);
const _v506 = CssFunction('color-mix', [_v257, _v505, _v11]);
const _v507 = CssVar('--fit-scroll-grow', CssNum(1));
const _v508 = CssVar('--code-block-header-height');
const _v509 = CssVar('--collapsible-panel-height');
const _v510 = CssVar('--drawer-content-height');
const _v511 = CssVar('--option-height', null, 'optionHeight');
const _v512 = CssVar('--row-height', null, 'rowHeight');
const _v513 = CssVar('--shell-header-height', _v210);
const _v514 = CssVar('--task-dnd-placeholder-height', CssNum(72, 'px'));
const _v515 = CssVar('--toast-stack-height');
const _v516 = CssOp('-', CssNum(100, '%'), CssNum(1, 'lh'));
const _v517 = CssOp('*', CssNum(2), _v41);
const _v518 = CssOp('+', _v199, _v517);
const _v519 = CssCalc(CssOp('+', _v210, _v66));
const _v520 = CssOp('-', CssNum(100, 'dvh'), CssNum(32, 'px'));
const _v521 = CssFunction('min', [CssNum(760, 'px'), CssCalc(_v520)]);
const _v522 = CssVar('--control-height-cta', null, 'controlHeightCta');
const _v523 = CssKeyword('fit-content');
const _v524 = CssVar('--timeline-gap-section', null, 'timelineGapSection');
const _v525 = CssVar('--banner-button');
const _v526 = CssOp('-', _v525, CssNum(1, 'lh'));
const _v527 = CssOp('/', _v526, CssNum(2));
const _v528 = CssOp('+', _v527, CssNum(4, 'px'));
const _v529 = CssVar('--banner-desc-row', CssNum(1));
const _v530 = CssVar('--inbox-item-actions-room', CssNum(0, 'px'));
const _v531 = CssSeq([CssNum(16, 'px'), _v110]);
const _v532 = CssSeq([CssNum(20, 'px'), _v110]);
const _v533 = CssKeyword('inbox-item-row');
const _v534 = CssSeq([
  CssKeyword('auto'),
  CssKeyword('auto'),
  _v110,
  CssKeyword('auto'),
]);
const _v535 = CssSeq([CssNum(1), CssNum(0)]);
const _v536 = CssVar('--ink-8', null, 'ink8');
const _v537 = CssSeq([_v352, CssNum(80, '%')]);
const _v538 = CssFunction('color-mix', [_v257, _v537, _v11]);
const _v539 = CssSeq([_v461, CssNum(80, '%')]);
const _v540 = CssFunction('color-mix', [_v257, _v539, _v99]);
const _v541 = CssColor(
  0x1F141111,
  'oklch(0.1813 0.00497 17.62 / 0.12)',
  Color.from(alpha: 0.121409, red: 0.051103, green: 0.051103, blue: 0.049304),
);
const _v542 = CssColor(
  0x1AFFFFFF,
  'oklch(1 0 0 / 0.1)',
  Color.from(alpha: 0.100429, red: 0.994815, green: 0.999979, blue: 0.998796),
);
const _v543 = CssFunction('light-dark', [_v541, _v542]);
const _v544 = CssColor(0xFF1D1D1D, 'oklch(0.23 0 0)');
const _v545 = CssFunction('light-dark', [_v470, _v544]);
const _v546 = CssVar('--checker-cell');
const _v547 = CssSeq([_v546, CssNum(25, '%')]);
const _v548 = CssSeq([_v11, CssNum(25, '%')]);
const _v549 = CssFunction('linear-gradient', [CssNum(45, 'deg'), _v547, _v548]);
const _v550 = CssFunction('linear-gradient', [
  CssNum(-45, 'deg'),
  _v547,
  _v548,
]);
const _v551 = CssSeq([_v11, CssNum(75, '%')]);
const _v552 = CssSeq([_v546, CssNum(75, '%')]);
const _v553 = CssFunction('linear-gradient', [CssNum(45, 'deg'), _v551, _v552]);
const _v554 = CssFunction('linear-gradient', [
  CssNum(-45, 'deg'),
  _v551,
  _v552,
]);
const _v555 = CssList([_v549, _v550, _v553, _v554]);
const _v556 = CssSeq([CssNum(0), CssNum(0)]);
const _v557 = CssSeq([CssNum(0), CssNum(8, 'px')]);
const _v558 = CssSeq([CssNum(8, 'px'), CssNum(-8, 'px')]);
const _v559 = CssSeq([CssNum(-8, 'px'), CssNum(0)]);
const _v560 = CssList([_v556, _v557, _v558, _v559]);
const _v561 = CssSeq([CssNum(16, 'px'), CssNum(16, 'px')]);
const _v562 = CssColor(0x1F141111, 'rgba(20, 17, 17, 0.12)');
const _v563 = CssSeq([_v562, CssNum(25, '%')]);
const _v564 = CssFunction('linear-gradient', [CssNum(45, 'deg'), _v563, _v548]);
const _v565 = CssFunction('linear-gradient', [
  CssNum(-45, 'deg'),
  _v563,
  _v548,
]);
const _v566 = CssSeq([_v562, CssNum(75, '%')]);
const _v567 = CssFunction('linear-gradient', [CssNum(45, 'deg'), _v551, _v566]);
const _v568 = CssFunction('linear-gradient', [
  CssNum(-45, 'deg'),
  _v551,
  _v566,
]);
const _v569 = CssList([_v564, _v565, _v567, _v568]);
const _v570 = CssVar('--tw-shadow-color', _v256);
const _v571 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1, 'px'),
  _v570,
]);
const _v572 = CssSeq([_v256, CssNum(70, '%')]);
const _v573 = CssFunction('color-mix', [_v444, _v572, _v11]);
const _v574 = CssVar('--tw-shadow-color', _v573);
const _v575 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1, 'px'),
  _v574,
]);
const _v576 = CssFunction('color-mix', [_v257, _v572, _v11]);
const _v577 = CssVar('--pull-progress');
const _v578 = CssOp('+', _v219, _v221);
const _v579 = CssOp('+', _v578, _v223);
const _v580 = CssKeyword('inline-grid');
const _v581 = CssSeq([
  CssKeyword('inset'),
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(2, 'px'),
  _v407,
]);
const _v582 = CssVar('--chip-line-height', CssNum(22, 'px'));
const _v583 = CssVar('--chip-line-height', CssNum(20, 'px'));
const _v584 = CssKeyword('-webkit-box');
const _v585 = CssVar('--ellipsis-lines');
const _v586 = CssKeyword('horizontal');
const _v587 = CssKeyword('raft-located');
const _v588 = CssVar('--located-animation', _v587);
const _v589 = CssSeq([_v588, CssNum(2000, 'ms'), CssKeyword('linear')]);
const _v590 = CssFunction('linear-gradient', [_v205, _v205]);
const _v591 = CssKeyword('raft-located-still');
const _v592 = CssSeq([
  _v591,
  CssNum(1000, 'ms'),
  CssKeyword('linear'),
  CssKeyword('infinite'),
]);
const _v593 = CssVar('--mi-header-mask', CssKeyword('none'));
const _v594 = CssVar('--fade-content', null, 'fadeContent');
const _v595 = CssFunction('linear-gradient', [
  _v345,
  _v11,
  CssSeq([_v321, _v594]),
]);
const _v596 = CssSeq([CssKeyword('to'), CssKeyword('right')]);
const _v597 = CssFunction('linear-gradient', [
  _v596,
  _v11,
  CssSeq([_v321, _v459]),
]);
const _v598 = CssFunction('linear-gradient', [
  _v473,
  _v11,
  CssSeq([_v321, _v459]),
]);
const _v599 = CssOp('-', CssNum(100, '%'), _v459);
const _v600 = CssSeq([_v321, CssCalc(_v599)]);
const _v601 = CssFunction('linear-gradient', [
  _v596,
  _v11,
  CssSeq([_v321, _v459]),
  _v600,
  _v11,
]);
const _v602 = CssVar('--available-height');
const _v603 = CssFunction('min', [CssNum(240, 'px'), CssCalc(_v602)]);
const _v604 = CssVar('--mobile-nav-server-popover-floor', CssNum(0, 'px'));
const _v605 = CssFunction('max', [CssNum(60, 'dvh'), CssCalc(_v604)]);
const _v606 = CssCalc(CssOp('-', _v602, _v66));
const _v607 = CssFunction('min', [CssCalc(_v605), _v606]);
const _v608 = CssOp('-', _v269, CssNum(1, 'lh'));
const _v609 = CssOp('/', _v608, CssNum(2));
const _v610 = CssOp('*', _v609, CssNum(-1));
const _v611 = CssOp('-', CssNum(44, 'px'), CssNum(1, 'lh'));
const _v612 = CssOp('/', _v611, CssNum(2));
const _v613 = CssOp('*', _v612, CssNum(-1));
const _v614 = CssOp('+', _v373, CssNum(8, 'px'));
const _v615 = CssVar('--tw-leading', CssNum(24, 'px'));
const _v616 = CssVar('--tw-leading', CssNum(22, 'px'));
const _v617 = CssVar('--available-width');
const _v618 = CssOp('-', CssNum(100, '%'), CssNum(24, 'px'));
const _v619 = CssOp('-', CssNum(100, 'vw'), CssNum(48, 'px'));
const _v620 = CssFunction('min', [CssNum(100, '%'), CssNum(24, 'em')]);
const _v621 = CssVar('--available-width', CssNum(320, 'px'));
const _v622 = CssFunction('min', [CssNum(320, 'px'), CssCalc(_v621)]);
const _v623 = CssOp('-', CssNum(100, 'vw'), CssNum(32, 'px'));
const _v624 = CssVar('--available-width', CssCalc(_v623));
const _v625 = CssFunction('min', [CssNum(384, 'px'), CssCalc(_v624)]);
const _v626 = CssFunction('min', [CssNum(360, 'px'), CssNum(100, '%')]);
const _v627 = CssVar('--anchor-width');
const _v628 = CssFunction('max', [CssCalc(_v627), CssNum(384, 'px')]);
const _v629 = CssFunction('min', [CssCalc(_v617), CssCalc(_v628)]);
const _v630 = CssOp('-', _v92, CssNum(9, 'px'));
const _v631 = CssOp('-', _v367, CssNum(6, 'px'));
const _v632 = CssOp('-', _v367, CssNum(5, 'px'));
const _v633 = CssOp('-', _v512, CssNum(20, 'px'));
const _v634 = CssOp('/', _v633, CssNum(2));
const _v635 = CssVar('--dialog-top', CssNum(8, 'vh'));
const _v636 = CssOp('-', CssNum(100, 'dvh'), _v635);
const _v637 = CssOp('-', _v636, CssNum(16, 'px'));
const _v638 = CssOp('-', _v210, CssNum(1, 'px'));
const _v639 = CssOp('-', _v638, _v196);
const _v640 = CssOp('/', _v639, CssNum(2));
const _v641 = CssOp('-', _v638, CssNum(34, 'px'));
const _v642 = CssOp('/', _v641, CssNum(2));
const _v643 = CssVar('--page-inset', null, 'pageInset');
const _v644 = CssOp('-', _v193, CssNum(18, 'px'));
const _v645 = CssOp('/', _v644, CssNum(2));
const _v646 = CssOp('*', _v645, CssNum(-1));
const _v647 = CssOp('-', _v643, _v140);
const _v648 = CssOp('-', CssNum(16, 'px'), _v140);
const _v649 = CssOp('-', _v196, _v147);
const _v650 = CssOp('-', CssNum(34, 'px'), _v147);
const _v651 = CssOp('-', _v196, CssNum(18, 'px'));
const _v652 = CssOp('/', _v651, CssNum(2));
const _v653 = CssOp('*', CssNum(-2), _v267);
const _v654 = CssOp('-', _v653, CssNum(1.5, 'px'));
const _v655 = CssOp('-', _v105, _v193);
const _v656 = CssOp('/', _v655, CssNum(2));
const _v657 = CssOp('+', _v643, CssNum(24, 'px'));
const _v658 = CssOp('-', CssNum(8, 'px'), _v141);
const _v659 = CssFunction('max', [CssNum(0, 'px'), CssCalc(_v658)]);
const _v660 = CssOp('+', _v659, CssNum(10, 'px'));
const _v661 = CssOp('-', _v194, CssNum(3, 'px'));
const _v662 = CssOp('/', _v661, CssNum(2));
const _v663 = CssOp('-', _v210, _v196);
const _v664 = CssOp('/', _v663, CssNum(2));
const _v665 = CssOp('-', _v210, CssNum(34, 'px'));
const _v666 = CssOp('/', _v665, CssNum(2));
const _v667 = CssVar('--bar-button-radius', null, 'barButtonRadius');
const _v668 = CssOp('+', _v196, CssNum(8, 'px'));
const _v669 = CssOp('*', CssNum(-1), _v668);
const _v670 = CssOp('/', _v669, CssNum(2));
const _v671 = CssVar('--card-title-line-height', null, 'cardTitleLineHeight');
const _v672 = CssVar('--field-line-height', null, 'fieldLineHeight');
const _v673 = CssOp('*', _v672, CssNum(3));
const _v674 = CssOp('+', _v673, CssNum(24, 'px'));
const _v675 = CssOp('+', _v511, CssNum(16, 'px'));
const _v676 = CssOp('+', _v675, CssNum(8, 'px'));
const _v677 = CssVar('--fit-search-min');
const _v678 = CssFunction('max', [CssCalc(_v627), CssNum(220, 'px')]);
const _v679 = CssOp('-', CssNum(27, 'px'), CssNum(1, 'lh'));
const _v680 = CssOp('/', _v679, CssNum(2));
const _v681 = CssOp('-', _v511, CssNum(1, 'lh'));
const _v682 = CssOp('/', _v681, CssNum(2));
const _v683 = CssOp('-', CssNum(34, 'px'), CssNum(1, 'lh'));
const _v684 = CssOp('/', _v683, CssNum(2));
const _v685 = CssKeyword('narrow-dialog-enter');
const _v686 = CssSeq([_v685, CssNum(280, 'ms'), _v150]);
const _v687 = CssVar('--fill-cell-hover', null, 'fillCellHover');
const _v688 = CssVar('--fill-cell-press', null, 'fillCellPress');
const _v689 = CssVar('--badge-fill-text');
const _v690 = CssSeq([CssNum(1), CssSlash(), CssNum(2)]);
const _v691 = CssVar('--mi-toolbar-opacity', CssNum(0));
const _v692 = CssVar('--drawer-overlay-min-opacity', CssNum(0));
const _v693 = CssOp('-', CssNum(1), _v162);
const _v694 = CssFunction('max', [CssCalc(_v692), CssCalc(_v693)]);
const _v695 = CssVar('--drawer-transform-origin');
const _v696 = CssVar('--transform-origin');
const _v697 = CssVar('--sidebar-content-bottom', CssNum(8, 'px'));
const _v698 = CssOp('+', CssNum(12, 'px'), _v373);
const _v699 = CssOp('+', CssNum(1, 'px'), CssNum(0.0275, 'em'));
const _v700 = CssOp('+', CssNum(16, 'px'), _v118);
const _v701 = CssOp('+', CssNum(8, 'px'), _v118);
const _v702 = CssOp('+', _v373, CssNum(16, 'px'));
const _v703 = CssOp('-', _v366, _v367);
const _v704 = CssOp('-', _v524, _v703);
const _v705 = CssOp('-', _v704, CssNum(8, 'px'));
const _v706 = CssOp('-', _v704, CssNum(9, 'px'));
const _v707 = CssFunction('min', [CssCalc(_v118), CssNum(34, 'px')]);
const _v708 = CssFunction('max', [CssNum(8, 'px'), CssCalc(_v707)]);
const _v709 = CssOp('-', _v524, _v367);
const _v710 = CssOp('+', _v484, CssNum(16, 'px'));
const _v711 = CssOp('+', _v484, CssNum(20, 'px'));
const _v712 = CssKeyword('safe-area-inset-left');
const _v713 = CssFunction('env', [_v712, CssNum(0, 'px')]);
const _v714 = CssOp('+', CssNum(16, 'px'), _v713);
const _v715 = CssOp('+', _v713, CssNum(16, 'px'));
const _v716 = CssOp('+', _v140, CssVar('--cell-pad-x'));
const _v717 = CssOp('-', CssNum(44, 'px'), CssNum(100, '%'));
const _v718 = CssOp('*', _v717, CssNum(-1));
const _v719 = CssVar('--ig-control-pr', CssNum(12, 'px'));
const _v720 = CssVar('--ta-pr', CssNum(12, 'px'));
const _v721 = CssOp('+', _v63, CssNum(16, 'px'));
const _v722 = CssOp('+', _v659, CssNum(12, 'px'));
const _v723 = CssOp('+', _v302, CssVar('--cell-pad-x'));
const _v724 = CssVar('--rail-width', null, 'railWidth');
const _v725 = CssOp('-', _v724, CssNum(1, 'px'));
const _v726 = CssVar('--rail-item', null, 'railItem');
const _v727 = CssOp('-', _v725, _v726);
const _v728 = CssOp('/', _v727, CssNum(2));
const _v729 = CssOp('+', _v230, _v728);
const _v730 = CssVar('--dialog-body-top');
const _v731 = CssVar('--page-top', null, 'pageTop');
const _v732 = CssOp('-', CssNum(1, 'px'), CssNum(0.0275, 'em'));
const _v733 = CssOp('+', _v66, CssNum(12, 'px'));
const _v734 = CssOp('-', _v703, CssNum(6, 'px'));
const _v735 = CssOp('-', _v703, CssNum(5, 'px'));
const _v736 = CssOp('-', _v709, CssNum(8, 'px'));
const _v737 = CssOp('-', _v709, CssNum(9, 'px'));
const _v738 = CssOp('-', _v524, _v366);
const _v739 = CssOp('+', _v738, _v367);
const _v740 = CssOp('-', _v92, CssNum(1.5, 'px'));
const _v741 = CssVar('--section-gap', null, 'sectionGap');
const _v742 = CssOp('/', _v741, CssNum(2));
const _v743 = CssOp('*', CssNum(2), _v495);
const _v744 = CssOp('/', _v743, CssNum(2));
const _v745 = CssOp('+', CssNum(1, 'px'), _v14);
const _v746 = CssSeq([
  _v13,
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssCalc(_v745),
  _v17,
]);
const _v747 = CssVar('--ta-scroll-pb', CssNum(0));
const _v748 = CssVar('--selection', null, 'selection');
const _v749 = CssVar('--tw-shadow-color', _v363);
const _v750 = CssSeq([
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1.5, 'px'),
  _v749,
]);
const _v751 = CssSeq([
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1.5, 'px'),
  _v387,
]);
const _v752 = CssSeq([
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1.5, 'px'),
  _v389,
]);
const _v753 = CssVar('--tw-shadow-color', _v136);
const _v754 = CssSeq([
  CssNum(0),
  CssNum(0),
  CssNum(0),
  CssNum(1.5, 'px'),
  _v753,
]);
const _v755 = CssVar('--elevation-sticker', null, 'elevationSticker');
const _v756 = CssSeq([CssNum(0), CssNum(0), CssNum(0), CssNum(2, 'px'), _v389]);
const _v757 = CssOp('-', _v2, CssNum(4, 'px'));
const _v758 = CssOp('-', _v57, CssNum(8, 'px'));
const _v759 = CssFunction('anchor', [CssKeyword('inside')]);
const _v760 = CssFunction('anchor', [CssKeyword('center')]);
const _v761 = CssOp('-', _v760, CssNum(22, 'px'));
const _v762 = CssFunction('min', [CssCalc(_v759), CssCalc(_v761)]);
const _v763 = CssKeyword('tabular-nums');
const _v764 = CssVar('--tw-ordinal', CssSeq([]));
const _v765 = CssVar('--tw-slashed-zero', CssSeq([]));
const _v766 = CssVar('--tw-numeric-figure', CssSeq([]));
const _v767 = CssVar('--tw-numeric-spacing', CssSeq([]));
const _v768 = CssVar('--tw-numeric-fraction', CssSeq([]));
const _v769 = CssSeq([_v764, _v765, _v766, _v767, _v768]);
const _v770 = CssVar('--ig-addon-fg-default', _v36);
const _v771 = CssVar('--ig-addon-fg', _v770);
const _v772 = CssVar('--ig-text-fg-default', _v36);
const _v773 = CssVar('--ig-text-fg', _v772);
const _v774 = CssVar('--list-row-ink');
const _v775 = CssVar('--list-row-ink-2');
const _v776 = CssVar('--list-row-ink-3');
const _v777 = CssVar('--list-row-risk-ink');
const _v778 = CssVar('--list-row-risk-ink', _v776);
const _v779 = CssVar('--mi-ct-color', _v11);
const _v780 = CssVar('--tw-leading', CssNum(1));
const _v781 = CssVar('--attention-700', null, 'attention700');
const _v782 = CssVar('--attention-strong', null, 'attentionStrong');
const _v783 = CssVar('--brand-strong', null, 'brandStrong');
const _v784 = CssVar('--tw-leading', CssNum(20, 'px'));
const _v785 = CssVar('--tw-font-weight', CssNum(500));
const _v786 = CssVar('--card-title-font-size', null, 'cardTitleFontSize');
const _v787 = CssVar('--tw-leading', _v671);
const _v788 = CssVar('--field-font-size', null, 'fieldFontSize');
const _v789 = CssVar('--tw-leading', _v672);
const _v790 = CssVar('--foreground-inverse', null, 'foregroundInverse');
const _v791 = CssSeq([_v99, CssNum(30, '%')]);
const _v792 = CssFunction('color-mix', [_v257, _v791, _v11]);
const _v793 = CssSeq([_v99, CssNum(45, '%')]);
const _v794 = CssFunction('color-mix', [_v257, _v793, _v11]);
const _v795 = CssVar('--tw-font-weight', CssNum(700));
const _v796 = CssVar('--info-strong', null, 'infoStrong');
const _v797 = CssVar('--tw-leading', CssNum(13, 'px'));
const _v798 = CssVar('--tw-font-weight', CssNum(600));
const _v799 = CssNum(1.4285714285714286);
const _v800 = CssVar('--tw-leading', _v799);
const _v801 = CssVar('--success-strong', null, 'successStrong');
const _v802 = CssVar(
  '--task-status-closed-strong',
  null,
  'taskStatusClosedStrong',
);
const _v803 = CssVar('--task-status-done-strong', null, 'taskStatusDoneStrong');
const _v804 = CssVar(
  '--task-status-in-progress-strong',
  null,
  'taskStatusInProgressStrong',
);
const _v805 = CssVar(
  '--task-status-in-review-strong',
  null,
  'taskStatusInReviewStrong',
);
const _v806 = CssVar('--task-status-todo-strong', null, 'taskStatusTodoStrong');
const _v807 = CssVar('--tw-leading', CssNum(28, 'px'));
const _v808 = CssVar('--tw-tracking', CssNum(-0.01, 'em'));
const _v809 = CssSeq([CssKeyword('in'), CssKeyword('srgb')]);
const _v810 = CssSeq([_v470, CssNum(75, '%')]);
const _v811 = CssFunction('color-mix', [_v809, _v810, _v11]);
const _v812 = CssColor(
  0xBFFFFFFF,
  'color-mix(in oklab, oklch(1 0 0) 75%, transparent)',
  Color.from(alpha: 0.750980, red: 0.998418, green: 0.999726, blue: 0.999706),
);
const _v813 = CssVar('--message-reference-em');
const _v814 = CssOp('-', CssNum(1, 'em'), _v813);
const _v815 = CssOp('/', _v814, CssNum(4));
const _v816 = CssVar('--toast-viewport-top', CssNum(0, 'px'));
const _v817 = CssFunction('env', [_v65]);
const _v818 = CssFunction('max', [CssCalc(_v816), CssCalc(_v817)]);
const _v819 = CssOp('+', _v818, CssNum(16, 'px'));
const _v820 = CssKeyword('manipulation');
const _v821 = CssVar('--drawer-swipe-x', CssNum(0, 'px'));
const _v822 = CssVar('--drawer-stack-x', CssNum(0, 'px'));
const _v823 = CssOp('+', _v821, _v822);
const _v824 = CssVar('--drawer-swipe-y', CssNum(0, 'px'));
const _v825 = CssVar('--drawer-stack-y', CssNum(0, 'px'));
const _v826 = CssOp('+', _v824, _v825);
const _v827 = CssFunction('translate3d', [
  CssCalc(_v823),
  CssCalc(_v826),
  CssNum(0),
]);
const _v828 = CssFunction('scale', [_v175]);
const _v829 = CssOp('*', CssVar('--toast-index'), CssVar('--toast-peek'));
const _v830 = CssVar('--toast-peek-dir');
const _v831 = CssOp('*', _v829, _v830);
const _v832 = CssOp('+', _v223, _v831);
const _v833 = CssFunction('translatey', [CssCalc(_v832)]);
const _v834 = CssFunction('scale', [CssVar('--toast-scale')]);
const _v835 = CssSeq([_v436, _v833, _v834]);
const _v836 = CssFunction('translatez', [CssNum(0)]);
const _v837 = CssVar('--tw-rotate-x', CssSeq([]));
const _v838 = CssVar('--tw-rotate-y', CssSeq([]));
const _v839 = CssVar('--tw-rotate-z', CssSeq([]));
const _v840 = CssVar('--tw-skew-x', CssSeq([]));
const _v841 = CssVar('--tw-skew-y', CssSeq([]));
const _v842 = CssSeq([_v836, _v837, _v838, _v839, _v840, _v841]);
const _v843 = CssList([_v3, _v4, CssKeyword('color')]);
const _v844 = CssList([_v3, _v4, CssKeyword('transform')]);
const _v845 = CssList([
  _v3,
  CssKeyword('color'),
  _v304,
  _v4,
  CssKeyword('transform'),
]);
const _v846 = CssList([_v3, CssKeyword('color'), _v4, CssKeyword('transform')]);
const _v847 = CssList([
  _v3,
  CssKeyword('color'),
  CssKeyword('opacity'),
  _v4,
  CssKeyword('transform'),
]);
const _v848 = CssList([_v3, CssKeyword('color')]);
const _v849 = CssList([_v304, CssKeyword('opacity'), _v4]);
const _v850 = CssList([CssKeyword('color'), _v3, CssKeyword('opacity')]);
const _v851 = CssList([CssKeyword('filter'), CssKeyword('opacity')]);
const _v852 = CssList([CssKeyword('opacity'), CssKeyword('transform')]);
const _v853 = CssList([
  CssKeyword('transform'),
  CssKeyword('height'),
  CssKeyword('opacity'),
  CssKeyword('filter'),
]);
const _v854 = CssList([
  CssKeyword('transform'),
  CssKeyword('opacity'),
  CssKeyword('height'),
]);
const _v855 = CssList([
  CssKeyword('translate'),
  CssKeyword('opacity'),
  CssKeyword('scale'),
]);
const _v856 = CssList([CssKeyword('width'), _v3]);
const _v857 = CssVar('--pull-distance');
const _v858 = CssOp('-', _v857, CssNum(100, '%'));
const _v859 = CssVar('--inbox-item-skeleton-body');
const _v860 = CssVar('--inbox-item-skeleton-context');
const _v861 = CssVar('--inbox-item-skeleton-title');
const _v862 = CssVar('--list-row-skeleton-description');
const _v863 = CssVar('--list-row-skeleton-title');
const _v864 = CssOp('-', CssNum(100, '%'), CssNum(32, 'px'));
const _v865 = CssOp('-', _v627, CssNum(16, 'px'));
const _v866 = CssFunction('clamp', [
  CssNum(144, 'px'),
  CssNum(20, 'vw'),
  CssNum(224, 'px'),
]);
const _v867 = CssFunction('clamp', [
  CssNum(360, 'px'),
  CssNum(32, 'vw'),
  CssNum(520, 'px'),
]);
const _v868 = CssFunction('min', [CssNum(384, 'px'), CssCalc(_v623)]);
const _v869 = CssOp('-', CssNum(100, 'vw'), CssNum(16, 'px'));
const _v870 = CssVar('--available-width', CssCalc(_v869));
const _v871 = CssFunction('min', [CssCalc(_v870), CssNum(480, 'px')]);
const _v872 = CssList([CssKeyword('transform'), CssKeyword('opacity')]);
const _v873 = CssOp('-', CssNum(80), CssVar('--toast-index'));
