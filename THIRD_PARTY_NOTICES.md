# Third-party notices

Raft protocol behavior, theme mapping and SyncCore compatibility ports reference `botiverse/raft-source` commit `db5e399f017d584e49597e3a28757645d6807893`, copyright 2026 Botiverse, Inc. The source license is preserved in [docs/licenses/raft-source-FSL-1.1-ALv2.txt](docs/licenses/raft-source-FSL-1.1-ALv2.txt). Source provenance and local test-fixture patches are recorded in [docs/source-reference.json](docs/source-reference.json).

Bundled Space Grotesk and Space Mono (the Raft Design System faces, raft-ui 0.7.1; copyright 2020 The Space Grotesk Project Authors and 2016 The Space Mono Project Authors; unmodified from google/fonts, see [docs/space-font-provenance.json](docs/space-font-provenance.json)), Geist, Geist Mono, Hanken Grotesk and Inter fonts carry their respective SIL Open Font License notices beside the font assets in `packages/raft_ui/assets/fonts/` and in `docs/licenses/` for packaged distribution.

The dependency versions are fixed in `pubspec.lock`. Flutter includes package license notices in its generated native assets; dependency source and licenses remain in the package cache. Native Mermaid rendering uses `mermaid_flutter` and its Dart dependencies; it does not bundle the Web Mermaid JavaScript runtime.

TeX formulas in Markdown (`$…$`, `$$…$$`) render with flutter_math_fork 0.7.4 (Apache-2.0, copyright simpleclub GmbH and the flutter_math authors), a Dart port of KaTeX; it bundles the KaTeX fonts (MIT, copyright 2018 Khan Academy; license in the package's `lib/katex_fonts/LICENSE`). It does not bundle the KaTeX JavaScript runtime. The CJK character table in `packages/raft_ui/lib/src/markdown_cjk_ranges.dart` is generated (`tool/gen-cjk-ranges.mjs`) from get-east-asian-width 1.6.0 (MIT, copyright Sindre Sorhus) with the rule of micromark-extension-cjk-friendly-util 3.0.1 (MIT, copyright Tatsunori Uchino).

Desktop playback uses [media_kit 1.2.6](https://pub.dev/packages/media_kit/versions/1.2.6) (MIT). The build verifies the published archive and applies Raft’s startup patch. The archive’s original license is included through Flutter’s package notices.

The Windows host uses the system's Windows.UI.Notifications Toast API. It does not bundle Microsoft.WindowsAppSDK or require Windows App Runtime.

Exact icon geometry from the pinned Web dependency lucide-react 1.55.0 (also imported by raft-ui 0.5.52) carries its ISC and Feather MIT notices in `docs/licenses/lucide-1.55.0-ISC.txt` and `packages/raft_ui/LICENSE-LUCIDE`.

Liberation Sans (diagram-only): unchanged fonts from fonts-liberation 1:2.1.5-3build1, copyright Google Corporation and Red Hat, Inc.; SIL OFL 1.1. See docs/licenses/LiberationSans-OFL.txt and docs/diagram-font-provenance.json.

Design-token sources vendored for `tool/gen-tokens` live in `tool/design-source/` (hashes in `manifest.json`): raft-ui 0.5.52 `dist/foundation.css`, `dist/styles.css`, `dist/fonts.css` (MIT, per the npm package metadata), tailwindcss 4.3.3 `theme.css` (MIT, license copied beside it), and @botiverse/raft-ui 0.7.1 `dist/tokens.json`, `dist/styles.css`, `dist/foundation.css` in `raft-ui-0.7.1/` (MIT, copyright 2026 Botiverse; the unmodified [license](tool/design-source/raft-ui-0.7.1/LICENSE) is copied beside them), and raft-source a98ae00 `packages/web/src/index.css` (covered by the raft-source license above). See docs/design-tokens.md.

Runtime alternate icons use a locally modified flutter_dynamic_icon_plus 1.4.1 (MIT), copyright 2024 chandrabezzo. The original [license](packages/flutter_dynamic_icon_plus/LICENSE), [upstream provenance](packages/flutter_dynamic_icon_plus/UPSTREAM.json) and [local changes](packages/flutter_dynamic_icon_plus/RAFT_PATCHES.md) are preserved with the vendored source.

Linux file drops use a locally modified desktop_drop 0.8.4 (Apache-2.0), copyright 2021 Mixin. The original [license](packages/desktop_drop/LICENSE), [upstream provenance](packages/desktop_drop/UPSTREAM.json) and [local changes](packages/desktop_drop/RAFT_PATCHES.md) are preserved with the vendored source.

macOS Dock unread badges use app_badge_plus 1.3.5 (MIT), copyright 2024 LioLin. The unmodified [license](docs/licenses/app_badge_plus-1.3.5-MIT.txt) is preserved for distribution.

The Linux runner vendors `apps/raft_flutter/linux/runner/flutter_embedder.h` unchanged from Flutter 3.47.6 (BSD-3-Clause, copyright The Flutter Authors) to add the vsync callback the GTK embedder omits (`vsync_driver.cc`).

In-app updates use Sparkle 2.10.0 on macOS (MIT with bundled third-party notices; fetched as a Swift package, embedded in `Raft.app/Contents/Frameworks/Sparkle.framework`) and WinSparkle 0.9.4 on Windows (MIT, includes Expat; downloaded and pinned by SHA-256 in `packages/raft_updater/windows/CMakeLists.txt`, `WinSparkle.dll` bundled). Their unmodified licenses are preserved in [docs/licenses/Sparkle-2.10.0-LICENSE.txt](docs/licenses/Sparkle-2.10.0-LICENSE.txt) and [docs/licenses/WinSparkle-0.9.4-COPYING.txt](docs/licenses/WinSparkle-0.9.4-COPYING.txt) and copied into the distributed archives. See [docs/auto-update.md](docs/auto-update.md).

Linux HTML previews load the operating system's WebKitGTK 4.1 (GTK 3 and libsoup 3) when needed. Linux distribution packages own the WebKit engine, its helper processes and GTK/GLib/media libraries. Raft does not build or bundle WPE WebKit or another browser engine. Linux media playback likewise loads the distribution's libmpv and codecs on demand. WebKit and media are optional attachment dependencies; their real app-owned backend plugins remain in the package. The distribution packages and packaging boundary are recorded in [docs/linux-media-runtime.md](docs/linux-media-runtime.md) and [docs/release-ci.md](docs/release-ci.md).

The Artifact frame spike (WP-ART0) bundles `@botiverse/porthole` 0.23.0 (Apache-2.0, copyright Botiverse) into `apps/raft_flutter/assets/artifacts/porthole_host.js` with `tool/artifact-porthole-host`; the bundle keeps the package's legal comments and its unmodified [license](docs/licenses/porthole-0.23.0-Apache-2.0.txt) is preserved for distribution. The page theme names come from raft-source `packages/shared/src/artifactPageTheme.ts` (covered by the raft-source license above).
