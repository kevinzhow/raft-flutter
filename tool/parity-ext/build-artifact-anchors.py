#!/usr/bin/env python3
"""Capture the Artifact comment list's place lines (#404): every anchor kind, a lost one, a long quote."""

import json
from pathlib import Path

from builders import manifest_path

PREFIX = "components.artifact-anchors."
THEMES = {"light": "raft-light", "dark": "raft-dark"}
# Tall enough that the list shows every thread without scrolling.
SIZES = {"desktop": (1280, 1700), "phone": (390, 2000)}
FIXTURE = Path(__file__).parent / "fixtures" / "artifact-anchors.json"


def test_id(name):
    return f'[data-testid="{name}"]'


def case(device, suffix, theme, clock):
    width, height = SIZES[device]
    phone = device == "phone"
    panel = test_id("artifact-comments-panel")
    # With comments, Web's phone page opens the list from its talk bar's "Comments (N)".
    steps = ["artifact-phone-talk-comments"] if phone else ["artifact-viewer-comments-toggle"]
    lost = f'{test_id("artifact-comment-anchor")}[data-found="false"]'
    selector = f"body:has({panel} {lost})"
    return {
        "id": f"{PREFIX}{device}.{suffix}",
        "title": f"Artifact comment places {device} ({theme})",
        "captureType": "component-fixture",
        "surface": "artifact-anchors",
        "category": "extension/artifact-discussion",
        "suite": "raft-flutter-extension",
        "viewport": {"width": width, "height": height, "density": 1, "touch": phone},
        "theme": theme,
        "locale": "en",
        "variants": [{"id": "default", "name": "Default", "props": {
            "extFixture": "artifact-anchors", "extKind": "artifact-anchors",
            "parityTheme": theme, "clockIso": clock,
            "platform": "mobile" if phone else "desktop",
        }}],
        "capture": {
            "selector": selector, "crop": "viewport", "contract": "viewport-with-portal",
            "interactions": [{"type": "click", "target": test_id(step)} for step in steps],
            "androidInteractions": [],
        },
        "reactPathHint": "apps/artifacts/ArtifactCommentThreadCard.tsx → ArtifactActorParts.tsx AnchorMeta",
        "androidCaseHint": "test/parity/cases/ext_artifact_anchors.dart",
        "tolerance": {"pixelRatio": 0.04, "layoutDp": 1, "ignoreAntialiasing": False},
    }


if __name__ == "__main__":
    path = manifest_path()
    manifest = json.loads(path.read_text())
    clock = json.loads(FIXTURE.read_text())["clockIso"]
    manifest["cases"] = [
        row for row in manifest["cases"] if not row["id"].startswith(PREFIX)
    ] + [
        case(device, suffix, theme, clock)
        for device in SIZES
        for suffix, theme in THEMES.items()
    ]
    path.write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
