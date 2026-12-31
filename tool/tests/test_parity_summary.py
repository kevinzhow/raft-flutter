"""Summaries preserve variant identity without re-reading the manifest per row."""
import importlib.machinery
import importlib.util
import json
import sys
from pathlib import Path
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tool'))
loader = importlib.machinery.SourceFileLoader('parity_summary_test_adapter', str(ROOT / 'tool/parity'))
parity = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
loader.exec_module(parity)


class SummaryManifestTest(unittest.TestCase):
    def test_manifest_read_once_and_exact_variant_identity_preserved(self):
        with tempfile.TemporaryDirectory() as temp:
            results = Path(temp)
            (results / 'diff').mkdir()
            rows = [
                {'id': 'a', 'status': 'same', 'baselineImage': 'a.png', 'currentImage': 'a2.png',
                 'metrics': {'pixelPerfectSimilarity': 1.0}},
                {'id': 'b', 'status': 'different', 'baselineImage': 'b.png', 'currentImage': 'b2.png',
                 'metrics': {'pixelPerfectSimilarity': 0.6124284511784511}},
                {'id': 'gap', 'status': 'missing'},
                # A diff row the manifest does not declare as a comparison
                # case: a reference-only case, which carries no parity gate.
                {'id': 'reference-only', 'status': 'missing'},
            ]
            (results / 'diff' / f'{parity.PAIR}.json').write_text(json.dumps({'results': rows}))
            (results / 'android-case-map.json').write_text(json.dumps({
                key: {'status': 'mapped'} for key in ('a', 'b')
            }))
            manifest = [
                {'id': 'a', 'variants': [{'id': 'chosen-a'}]},
                {'id': 'b', 'variants': [{'id': 'chosen-b'}]},
                {'id': 'gap', 'variants': [{'id': 'chosen-gap'}]},
                # Match the original first-match behavior even for a duplicate.
                {'id': 'a', 'variants': [{'id': 'later-a'}]},
            ]
            with mock.patch.object(parity, 'RESULTS', results), \
                    mock.patch.object(parity, 'OUT', results), \
                    mock.patch.object(parity, 'manifest_cases', return_value=manifest) as read_manifest, \
                    mock.patch.object(parity, 'git', return_value='test-head'):
                summary = parity.summarize()
            self.assertEqual([row['id'] for row in summary['cases']], ['a', 'b', 'gap'])
            self.assertEqual([row['variant'] for row in summary['cases']],
                             ['chosen-a', 'chosen-b', 'chosen-gap'])
            self.assertEqual([row['verdict'] for row in summary['cases']], ['passing', 'failing', 'not-covered'])
            self.assertEqual(summary['cases'][1]['pixelPerfectSimilarity'], 0.6124284511784511)
            self.assertEqual(summary['totals']['passing'], 1)
            self.assertEqual(summary['totals']['total'], 3)
            self.assertEqual(read_manifest.call_count, 1)


class ReactCaptureFailureTest(unittest.TestCase):
    def test_failed_web_capture_keeps_other_captures_and_marks_missing(self):
        from types import SimpleNamespace
        with tempfile.TemporaryDirectory() as temp:
            base = Path(temp)
            results, out, source, vt, gen = (base / name for name in ('results', 'out', 'source', 'vt', 'gen'))
            (results / 'react').mkdir(parents=True)
            out.mkdir()
            (vt / 'tests').mkdir(parents=True)
            (vt / 'tests/react-provider.spec.ts').write_text('')
            gen.mkdir()
            # A stale image from an earlier run must never pass for a failed capture.
            for name in ('a', 'b'):
                (results / 'react' / f'{name}.png').write_bytes(b'stale')

            def runner(cmd, **kwargs):
                (results / 'react' / 'b.png').write_bytes(b'fresh')
                (results / 'react' / 'b.metadata.json').write_text('{}')
                return SimpleNamespace(returncode=1)

            with mock.patch.object(parity, 'RESULTS', results), \
                    mock.patch.object(parity, 'OUT', out), \
                    mock.patch.object(parity, 'RAFT_SOURCE', source), \
                    mock.patch.object(parity, 'VT', vt), \
                    mock.patch.object(parity, 'SHARED', base / 'shared'), \
                    mock.patch.object(parity, 'REACT_GEN', gen), \
                    mock.patch.object(parity, 'FONT_CACHE', base / 'fonts'), \
                    mock.patch.object(parity, 'repair_definition_for', return_value={'cases': []}), \
                    mock.patch.object(parity, 'git', return_value='abc'), \
                    mock.patch.object(parity, 'self_hosted_fonts', return_value=True), \
                    mock.patch.object(parity, 'prepare_react_provider', return_value=gen / 'pw.ts'), \
                    mock.patch.object(parity, 'node_env', return_value={}), \
                    mock.patch.object(parity, 'playwright_command', return_value=['node', 'pw']), \
                    mock.patch.object(parity.subprocess, 'run', side_effect=runner):
                failed = parity.react_capture([{'id': 'a'}, {'id': 'b'}], refresh=True)
            self.assertTrue(failed, 'a failed Web capture is reported to the caller')
            self.assertFalse((results / 'react/a.png').exists(), 'failed capture has no stale image')
            self.assertTrue((results / 'react/b.png').exists(), 'the captured case is kept')
            self.assertTrue((out / 'react-source.json').is_file())


class CaptureStatusTest(unittest.TestCase):
    def run_capture(self, failed_shards=0, *, missing=False, react_failed=False):
        from argparse import Namespace
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            (out / 'summary.json').write_text('{}')
            (out / 'summary.md').write_text('report')
            summary = {'cases': [{'id': 'sample', 'react': True, 'flutter': not missing,
                                  'verdict': 'flutter-capture-failed' if missing else 'failing'}]}
            args = Namespace(cases='sample', frozen=None, refresh_react=False, react_fonts='production',
                             react_text_render='android', skip_flutter=False, shards=1)
            with mock.patch.object(parity, 'OUT', out), \
                 mock.patch.object(parity, 'SITE', out / 'site'), \
                 mock.patch.object(parity, 'manifest_cases', return_value=[{'id': 'sample'}]), \
                 mock.patch.object(parity, 'select', side_effect=lambda rows, _: rows), \
                 mock.patch.object(parity, 'react_capture', return_value=react_failed), \
                 mock.patch.object(parity, 'flutter_capture', return_value=failed_shards), \
                 mock.patch.object(parity, 'cli', side_effect=lambda *a, **k: (out / 'site').mkdir(exist_ok=True)), \
                 mock.patch.object(parity, 'summarize', return_value=summary), \
                 mock.patch.object(parity, 'git', return_value='fixture'), \
                 mock.patch.object(parity, 'admitted_defects', return_value={}), \
                 mock.patch.object(parity, 'repair_definition_for', return_value={}), \
                 mock.patch.object(parity, 'repair_annotations', return_value={}), \
                 mock.patch.object(parity, 'annotate_site'):
                try:
                    return parity.cmd_run(args)
                finally:
                    self.assertTrue((out / 'site/flutter-parity-summary.json').is_file())

    def test_failing_shard_cannot_succeed_even_if_all_images_exist(self):
        with self.assertRaises(SystemExit) as error:
            self.run_capture(1)
        self.assertEqual(error.exception.code, 1)

    def test_failed_web_capture_still_scores_the_rest_and_exits_nonzero(self):
        with self.assertRaises(SystemExit) as error:
            self.run_capture(react_failed=True)
        self.assertEqual(error.exception.code, 1)

    def test_missing_selected_image_cannot_succeed(self):
        with self.assertRaises(SystemExit) as error:
            self.run_capture(missing=True)
        self.assertEqual(error.exception.code, 1)

    def test_pixel_difference_remains_reportable_after_complete_capture(self):
        self.assertEqual(self.run_capture()['cases'][0]['verdict'], 'failing')

    def test_child_test_exit_status_is_returned(self):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            with mock.patch.object(parity, 'OUT', out), \
                 mock.patch.object(parity, 'RESULTS', out / 'results'), \
                 mock.patch.object(parity, 'git', return_value='fixture'), \
                 mock.patch.object(parity.parity_case_map, 'write'), \
                 mock.patch.object(parity.subprocess, 'Popen') as popen:
                popen.return_value.wait.return_value = 1
                self.assertEqual(parity.flutter_capture([{'id': 'sample'}], 'sample', 1), 1)

    def test_parallel_shards_serialize_build_startup_then_run_concurrently(self):
        import threading
        import time

        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            events = []
            release_all = threading.Event()

            class FakeProc:
                def __init__(self, idx, stdout):
                    self.idx = idx
                    self._done = threading.Event()
                    events.append(('spawn', idx))

                    def run():
                        # Emit ready marker only after a short build-prep window.
                        time.sleep(0.03)
                        events.append(('ready', idx))
                        stdout.write('00:00 +0: loading parity_capture_test.dart\n00:00 +0: (setUpAll)\n')
                        stdout.flush()
                        release_all.wait(timeout=5.0)
                        self._done.set()

                    self._thread = threading.Thread(target=run, daemon=True)
                    self._thread.start()

                def poll(self):
                    return 0 if self._done.is_set() else None

                def wait(self):
                    release_all.set()
                    self._thread.join(timeout=5.0)
                    return 0

            idx = {'n': 0}

            def fake_popen(_cmd, *, cwd, env, stdout, stderr):
                cur = idx['n']
                idx['n'] += 1
                return FakeProc(cur, stdout)

            with mock.patch.object(parity, 'OUT', out), \
                 mock.patch.object(parity, 'RESULTS', out / 'results'), \
                 mock.patch.object(parity, 'git', return_value='fixture'), \
                 mock.patch.object(parity.parity_case_map, 'write'), \
                 mock.patch.object(parity.subprocess, 'Popen', side_effect=fake_popen):
                failed = parity.flutter_capture([{'id': 'sample'}], 'sample', 3)

            self.assertEqual(failed, 0)
            # Shard 1 must not spawn until shard 0 reached (setUpAll); shard 2 waits for shard 1.
            self.assertLess(events.index(('ready', 0)), events.index(('spawn', 1)))
            self.assertLess(events.index(('ready', 1)), events.index(('spawn', 2)))

    def test_shard_startup_wait_returns_immediately_on_early_exit(self):
        with tempfile.TemporaryDirectory() as temp:
            log_path = Path(temp) / 'shard0.log'
            log_path.write_text('compile error\n')
            proc = mock.Mock()
            proc.poll.return_value = 1
            self.assertTrue(parity._wait_for_flutter_shard_ready(proc, log_path, timeout=5.0, poll=0.05))


class PlaywrightRetriesConfigTest(unittest.TestCase):
    def test_prepare_react_provider_enables_configurable_playwright_retries(self):
        import os
        import subprocess

        with tempfile.TemporaryDirectory() as temp:
            tmp = Path(temp)
            source = tmp / 'raft-source'
            vt = source / 'packages/visual-testing'
            web = source / 'packages/web'
            (vt / 'tests').mkdir(parents=True)
            web.mkdir(parents=True)
            (vt / 'package.json').write_text(json.dumps({'type': 'module'}))
            (vt / 'tests/react-provider.spec.ts').write_text(
                'function visualFontFile(pathname: string) { return pathname; }\n'
                'const require = createRequire(import.meta.url);\n'
                'const packageRoot = resolve(testDir, "..");\n'
                'async function assertVisualFontsReady(page: Page, visualFonts: VisualFontRouteState) {\n'
                '  expect(visualFonts.unexpectedExternalUrls).toEqual([]);\n'
                '    if (pathname.endsWith("/auth/me")) { return; }\n'
                '      if (alignAuditEnabled) test.setTimeout(180_000);\n'
                '    await expect(target).toBeVisible();\n'
                '      writeFileSync(\n'
                '        resolve(outputDir, `${visualCase.id}.metadata.json`),\n'
                '            capturedAt: new Date().toISOString(),\n'
                '      );\n'
                'a.screenshot({ path: imagePath });\n'
                'b.screenshot({ path: imagePath });\n'
                'c.screenshot({ path: imagePath });\n'
                'd.screenshot({ path: imagePath });\n'
            )
            (web / 'playwright.visual-testing.config.ts').write_text(
                'const require = createRequire(import.meta.url);\n'
                'const fixtureLocale = require("../visual-testing/shared/fixtureData.json").locale;\n'
                'export default defineConfig({\n'
                '  testDir: "../visual-testing/tests",\n'
                '  timeout: 30_000,\n'
                '  workers: 1,\n'
                '  retries: 0,\n'
                '  use: {\n'
                '    launchOptions: { args: ["--font-render-hinting=none", "--force-device-scale-factor=3"] },\n'
                '  },\n'
                '  webServer: {\n'
                '    command: `pnpm exec vite --host 127.0.0.1 --port ${port}`,\n'
                '    url: `http://127.0.0.1:${port}`,\n'
                '  },\n'
                '});\n'
            )
            out = tmp / 'out'
            with mock.patch.object(parity, 'RAFT_SOURCE', source), \
                 mock.patch.object(parity, 'VT', vt), \
                 mock.patch.object(parity, 'SHARED', vt / 'shared'), \
                 mock.patch.object(parity, 'OUT', out), \
                 mock.patch.object(parity, 'REACT_GEN', out / 'react-provider'), \
                 mock.patch.object(parity, 'prepare_cases'), \
                 mock.patch.object(parity, 'git', return_value='abc123'):
                config_path = parity.prepare_react_provider()

            config_text = config_path.read_text()
            spec_text = (out / 'react-provider' / 'react-provider.spec.ts').read_text()
            self.assertIn('components.home.titlebar.states") test.setTimeout(90_000)', spec_text)
            self.assertIn('PARITY_PLAYWRIGHT_RETRIES', config_text)
            self.assertNotIn('retries: 0,', config_text)
            # Extract the retries expression and evaluate it with node for default, "0", "", and "3".
            line = next(ln for ln in config_text.splitlines() if 'retries:' in ln)
            expr = line.split('retries:', 1)[1].strip().rstrip(',')
            for env_val, expected in [(None, '2'), ('', '2'), ('0', '0'), ('3', '3')]:
                env = {k: v for k, v in os.environ.items() if k != 'PARITY_PLAYWRIGHT_RETRIES'}
                if env_val is not None:
                    env['PARITY_PLAYWRIGHT_RETRIES'] = env_val
                out_val = subprocess.check_output(
                    ['node', '-e', f'console.log({expr})'], env=env, text=True).strip()
                self.assertEqual(out_val, expected)


if __name__ == '__main__':
    unittest.main()
