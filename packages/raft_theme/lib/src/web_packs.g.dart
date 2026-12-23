// GENERATED - do not edit. Regenerate with
// `python3 tool/theme-adapters/build_web_theme_packs.py`.
//
// The Web v1.71.2 theme packs (Raft UI 0.118.0 themes.css) as compile-time
// constants so the first frame can be themed synchronously. Each pack
// extends `raft` and overrides only the colours themes.css sets.
//
// ignore_for_file: lines_longer_than_80_chars
library;

/// Theme ids in the Web picker order (`RAFT_THEME_IDS` without `raft`).
const List<String> webThemePackIds = <String>[
  'boring',
  'bots',
  'critters',
  'space',
  'desk',
  'food',
  'quest',
  'weather',
  'plants',
  'spooky',
];

const Map<String, String> webThemePacksJson = <String, String>{
  'boring': r'''{
  "format": "raft-theme/1",
  "id": "boring",
  "name": {
    "en": "Boring Gray",
    "zh": "无聊灰"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "brand-400": "#e6e6e6",
        "brand-edge": "rgba(0 0 0 / 0)",
        "brand-glow": "#e6e6e6",
        "brand-soft": "#eeeeee",
        "brand-strong": "#3a3a3a",
        "fill-frame-medium": "rgba(0 0 0 / 0.06)",
        "foreground-on-frame": "#161616",
        "foreground-on-frame-active": "#161616",
        "foreground-on-frame-muted": "#555555",
        "layer-frame": "#f7f7f7",
        "layer-frame-active": "#e4e4e4",
        "layer-sidebar": "#f7f7f7",
        "line-frame-active": "rgba(0 0 0 / 0)",
        "selection": "#cacaca"
      }
    },
    "dark": {
      "colors": {
        "brand-400": "#d1d1d1",
        "brand-edge": "rgba(0 0 0 / 0)",
        "brand-glow": "#d1d1d1",
        "brand-soft": "rgba(255 255 255 / 0.12)",
        "brand-strong": "#d1d1d1",
        "fill-frame-medium": "rgba(255 255 255 / 0.07)",
        "foreground-on-frame": "#e8e8e8",
        "foreground-on-frame-active": "#f2f2f2",
        "foreground-on-frame-muted": "#9e9e9e",
        "layer-canvas": "#1e1e1e",
        "layer-card": "#242424",
        "layer-frame": "#141414",
        "layer-frame-active": "#333333",
        "layer-popover": "#292929",
        "layer-sidebar": "#141414",
        "line-frame-active": "rgba(0 0 0 / 0)",
        "selection": "rgba(255 255 255 / 0.2)"
      }
    }
  }
}
''',
  'bots': r'''{
  "format": "raft-theme/1",
  "id": "bots",
  "name": {
    "en": "Bots",
    "zh": "机器人"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(20 17 17 / 0.1)",
        "foreground-on-frame": "#141111",
        "foreground-on-frame-active": "#141111",
        "foreground-on-frame-muted": "#544b54",
        "layer-frame": "#aec8dc",
        "layer-frame-active": "#ffffff",
        "layer-sidebar": "#f3fbff"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#151f27",
        "layer-card": "#1c272e",
        "layer-frame": "#1d3343",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#222d34",
        "layer-sidebar": "#0e1920"
      }
    }
  }
}
''',
  'critters': r'''{
  "format": "raft-theme/1",
  "id": "critters",
  "name": {
    "en": "Critters",
    "zh": "小动物"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(20 17 17 / 0.1)",
        "foreground-on-frame": "#141111",
        "foreground-on-frame-active": "#141111",
        "foreground-on-frame-muted": "#634e49",
        "layer-frame": "#f7caa6",
        "layer-frame-active": "#ffffff",
        "layer-sidebar": "#fff8f2"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#251c15",
        "layer-card": "#2d231b",
        "layer-frame": "#412b18",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#332921",
        "layer-sidebar": "#1f150d"
      }
    }
  }
}
''',
  'space': r'''{
  "format": "raft-theme/1",
  "id": "space",
  "name": {
    "en": "Space",
    "zh": "太空"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-frame": "#31205a",
        "layer-frame-active": "#ffd440",
        "layer-sidebar": "#faf9ff"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#1f1b2d",
        "layer-card": "#262235",
        "layer-frame": "#2e2151",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#2c283b",
        "layer-sidebar": "#181327"
      }
    }
  }
}
''',
  'desk': r'''{
  "format": "raft-theme/1",
  "id": "desk",
  "name": {
    "en": "Desk",
    "zh": "工位"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(20 17 17 / 0.1)",
        "foreground-on-frame": "#141111",
        "foreground-on-frame-active": "#141111",
        "foreground-on-frame-muted": "#5c4b45",
        "layer-frame": "#dfc29c",
        "layer-frame-active": "#ffffff",
        "layer-sidebar": "#fff9f1"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#241d13",
        "layer-card": "#2b241a",
        "layer-frame": "#3c2d18",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#312a20",
        "layer-sidebar": "#1d160c"
      }
    }
  }
}
''',
  'food': r'''{
  "format": "raft-theme/1",
  "id": "food",
  "name": {
    "en": "Food",
    "zh": "食物"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(20 17 17 / 0.1)",
        "foreground-on-frame": "#141111",
        "foreground-on-frame-active": "#141111",
        "foreground-on-frame-muted": "#634e51",
        "layer-frame": "#fcc6da",
        "layer-frame-active": "#ffffff",
        "layer-sidebar": "#fff7fa"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#28191f",
        "layer-card": "#2f2026",
        "layer-frame": "#462432",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#36262c",
        "layer-sidebar": "#211218"
      }
    }
  }
}
''',
  'quest': r'''{
  "format": "raft-theme/1",
  "id": "quest",
  "name": {
    "en": "Quest",
    "zh": "冒险"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-frame": "#7c2524",
        "layer-frame-active": "#ffd440",
        "layer-sidebar": "#fff7f6"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#2b1817",
        "layer-card": "#32201e",
        "layer-frame": "#521d1b",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#392624",
        "layer-sidebar": "#24110f"
      }
    }
  }
}
''',
  'weather': r'''{
  "format": "raft-theme/1",
  "id": "weather",
  "name": {
    "en": "Weather",
    "zh": "天气"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(20 17 17 / 0.1)",
        "foreground-on-frame": "#141111",
        "foreground-on-frame-active": "#141111",
        "foreground-on-frame-muted": "#5b4c5f",
        "layer-frame": "#90def9",
        "layer-frame-active": "#ffffff",
        "layer-sidebar": "#f2fcff"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#12202b",
        "layer-card": "#192733",
        "layer-frame": "#133047",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#1f2d39",
        "layer-sidebar": "#091925"
      }
    }
  }
}
''',
  'plants': r'''{
  "format": "raft-theme/1",
  "id": "plants",
  "name": {
    "en": "Plants",
    "zh": "植物"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(20 17 17 / 0.1)",
        "foreground-on-frame": "#141111",
        "foreground-on-frame-active": "#141111",
        "foreground-on-frame-muted": "#574939",
        "layer-frame": "#95cdab",
        "layer-frame-active": "#ffffff",
        "layer-sidebar": "#f4fdf7"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#14221a",
        "layer-card": "#1b2921",
        "layer-frame": "#153524",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#212f27",
        "layer-sidebar": "#0b1b12"
      }
    }
  }
}
''',
  'spooky': r'''{
  "format": "raft-theme/1",
  "id": "spooky",
  "name": {
    "en": "Spooky",
    "zh": "怪谈"
  },
  "version": "0.118.0",
  "extends": "raft",
  "builtIn": true,
  "author": "Raft Design System",
  "source": {
    "themes": "tool/design-source/raft-ui-0.118.0/themes.css",
    "themesVersion": "0.118.0"
  },
  "modes": {
    "light": {
      "colors": {
        "fill-frame-medium": "rgba(20 17 17 / 0.1)",
        "foreground-on-frame": "#141111",
        "foreground-on-frame-active": "#141111",
        "foreground-on-frame-muted": "#643d36",
        "layer-frame": "#fa995a",
        "layer-frame-active": "#ffffff",
        "layer-sidebar": "#fff8f3"
      }
    },
    "dark": {
      "colors": {
        "fill-frame-medium": "rgba(255 255 255 / 0.1)",
        "foreground-on-frame": "#f4f2ea",
        "foreground-on-frame-muted": "#c3bdb0",
        "layer-canvas": "#201b2a",
        "layer-card": "#272232",
        "layer-frame": "#2b1f3f",
        "layer-frame-active": "#ffd440",
        "layer-popover": "#2d2838",
        "layer-sidebar": "#191424"
      }
    }
  }
}
''',
};
