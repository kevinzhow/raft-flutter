"""Exercise the production titlebar channel and real Flutter/AppKit input routing."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

try:
    from .test_macos_multiwindow_lifecycle import native_plugin_sources
except ImportError:  # Also support running this file directly.
    from test_macos_multiwindow_lifecycle import native_plugin_sources

ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(sys.platform == 'darwin', 'Requires macOS AppKit')
class MacOSTitlebarTests(unittest.TestCase):
    def test_integrated_titlebar_native(self):
        version = json.loads((ROOT / '.fvmrc').read_text())['flutter']
        candidates = [Path(os.environ['RAFT_FLUTTER_BIN'])] if os.environ.get('RAFT_FLUTTER_BIN') else [
            ROOT / '.fvm/flutter_sdk/bin/flutter',
            Path.home() / 'fvm/versions' / version / 'bin/flutter',
        ]
        executable = next((p.resolve() for p in candidates if p.is_file()), None)
        if executable is None:
            self.skipTest('Install the pinned Flutter SDK')
        framework = executable.parent.parent / 'bin/cache/artifacts/engine/darwin-x64/FlutterMacOS.xcframework/macos-arm64_x86_64'
        self.assertTrue((framework / 'FlutterMacOS.framework').is_dir())
        with tempfile.TemporaryDirectory(prefix='raft-titlebar-') as temporary:
            directory = Path(temporary)
            common = ['-F', str(framework), '-framework', 'FlutterMacOS', '-framework', 'Cocoa',
                      '-module-cache-path', str(directory / 'module-cache')]
            registry = directory / 'Registry.swift'
            registry.write_text(
                'import FlutterMacOS\nimport desktop_drop\n'
                'func RegisterGeneratedPlugins(registry: FlutterPluginRegistry) {\n'
                '  DesktopDropPlugin.register(with: registry.registrar(forPlugin: "DesktopDropPlugin"))\n'
                '}\n'
                'func RegisterRaftChildPlugins(registry: FlutterPluginRegistry) {}\n')
            # Every plugin module the Runner sources import (AppDelegate: app_links;
            # MainFlutterWindow: desktop_multi_window), as the lifecycle tests build them.
            plugins = native_plugin_sources()
            for name, sources in plugins.items():
                self.assertTrue(sources, f'Run pub get to install {name}')
            plugin_link = ['-I', str(directory), '-L', str(directory), *(f'-l{name}' for name in plugins)]
            binary = directory / 'titlebar-tests'
            commands = [
                ['xcrun', 'swiftc', '-parse-as-library', '-emit-library', '-emit-module',
                 '-module-name', name, *map(str, sources),
                 '-emit-module-path', str(directory / f'{name}.swiftmodule'),
                 *common, '-o', str(directory / f'lib{name}.dylib')]
                for name, sources in plugins.items()
            ] + [
                ['xcrun', 'swiftc', '-parse-as-library', '-emit-library', '-emit-module',
                 '-enable-testing', '-module-name', 'RaftMacTitleBar',
                 str(ROOT / 'apps/raft_flutter/macos/Runner/AppDelegate.swift'),
                 str(ROOT / 'apps/raft_flutter/macos/Runner/MainFlutterWindow.swift'),
                 str(ROOT / 'apps/raft_flutter/macos/Runner/DesktopBrowserView.swift'),
                 str(ROOT / 'apps/raft_flutter/macos/Runner/AttachmentFilesChannel.swift'),
                 str(ROOT / 'apps/raft_flutter/macos/Runner/AttachmentFileWriter.swift'), str(registry),
                 '-emit-module-path', str(directory / 'RaftMacTitleBar.swiftmodule'),
                 *plugin_link, *common, '-o', str(directory / 'libRaftMacTitleBar.dylib')],
                ['xcrun', 'swiftc', '-I', str(directory), '-L', str(directory), '-lRaftMacTitleBar',
                 *plugin_link, *common, str(ROOT / 'tool/tests/macos_titlebar.swift'), '-o', str(binary),
                 '-Xlinker', '-rpath', '-Xlinker', str(directory),
                 '-Xlinker', '-rpath', '-Xlinker', str(framework)],
                [str(binary)],
            ]
            for command in commands:
                result = subprocess.run(command, capture_output=True, text=True, timeout=120)
                if command == [str(binary)] and os.environ.get('RAFT_MACOS_TITLEBAR_LOG'):
                    with Path(os.environ['RAFT_MACOS_TITLEBAR_LOG']).open('x') as log:
                        log.write(f'Native runtime exit: {result.returncode}\n')
                        log.write(result.stdout + result.stderr)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                if command == [str(binary)]:
                    self.assertIn('12 cases, 0 failed assertions', result.stdout)


if __name__ == '__main__':
    unittest.main()
