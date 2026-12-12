"""Guard test ensuring Windows-capable workflows install unzip before flutter-action."""
from pathlib import Path
import re
import unittest


WORKFLOWS_DIR = Path(__file__).resolve().parents[2] / '.github/workflows'


def _jobs_in_workflow(text: str) -> dict[str, str]:
    match = re.search(r'(?m)^jobs:\s*$', text)
    if not match:
        return {}
    body = text[match.end():]
    headers = list(re.finditer(r'(?m)^  ([A-Za-z0-9_-]+):\s*$', body))
    jobs: dict[str, str] = {}
    for index, header in enumerate(headers):
        start = header.end()
        end = headers[index + 1].start() if index + 1 < len(headers) else len(body)
        jobs[header.group(1)] = body[start:end]
    return jobs


def _can_run_on_windows(runs_on: str) -> bool:
    lowered = runs_on.lower()
    if 'windows' in lowered:
        return True
    if '${{' not in lowered:
        return False
    # Dynamic runner expressions that only choose between macOS and Ubuntu cannot run on Windows.
    literals = re.findall(r"'([^']+)'", lowered)
    if literals and all(lit.startswith(('macos', 'ubuntu')) for lit in literals):
        return False
    return True


class WindowsUnzipWorkflowGuardTests(unittest.TestCase):
    def test_windows_flutter_action_jobs_ensure_unzip_first(self):
        checked: list[tuple[str, str]] = []
        for path in sorted(WORKFLOWS_DIR.glob('*.yml')):
            text = path.read_text()
            for job_name, job_body in _jobs_in_workflow(text).items():
                if 'subosito/flutter-action' not in job_body:
                    continue
                runs_on_match = re.search(r'(?m)^    runs-on:\s*(.+)$', job_body)
                self.assertIsNotNone(runs_on_match, f'{path.name}:{job_name} missing runs-on')
                if not _can_run_on_windows(runs_on_match.group(1).strip()):
                    continue
                checked.append((path.name, job_name))
                flutter_pos = job_body.index('subosito/flutter-action')
                prefix = job_body[:flutter_pos]
                self.assertIn(
                    'name: Ensure unzip is available on Windows',
                    prefix,
                    f'{path.name}:{job_name} must ensure unzip before subosito/flutter-action',
                )
                step = prefix[prefix.rindex('name: Ensure unzip is available on Windows'):]
                self.assertIn("if: runner.os == 'Windows'", step)
                self.assertIn('shell: bash', step)
                self.assertIn('command -v unzip', step)
                self.assertIn('choco install unzip -y --no-progress', step)

        self.assertIn(('release-platform.yml', 'build'), checked)
        self.assertIn(('signpath-test.yml', 'test-runner'), checked)


if __name__ == '__main__':
    unittest.main()
