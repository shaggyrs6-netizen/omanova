"""Exercise the real journal watcher and asynchronous patch export offscreen."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
PYTHON = ROOT / ".venv/bin/python"
LOG = ROOT / "observatory/observing-log/observing_log.py"


@unittest.skipUnless(PYTHON.exists() and shutil.which("qs") and shutil.which("magick"),
                     "Requires the local runtime, Quickshell and ImageMagick")
class UniverseDesktop(unittest.TestCase):
    def test_first_sighting_updates_without_restart(self):
        self.exercise(existing=False)

    def test_earned_patch_contains_visible_artwork(self):
        self.exercise(existing=True)

    def exercise(self, existing):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            log = home / "missing" / "observing-log"
            catalogue = home / "passport.json"
            env = dict(PATH=os.environ["PATH"], HOME=tmp, XDG_RUNTIME_DIR=tmp,
                       QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
                       QT_QUICK_CONTROLS_STYLE="Basic", OPENBLAS_NUM_THREADS="1",
                       PYTHONDONTWRITEBYTECODE="1", OMASKY_LOG_STATE=str(log),
                       OMASKY_LOG_TOOL=str(ROOT), OMANOVA_PASSPORT=str(catalogue))
            catalogue.write_bytes(subprocess.check_output(
                [PYTHON, ROOT / "observatory/universe/sample.py", "--catalogue-only"], env=env))
            entry = dict(seen="M31", place="Test", observed="2026-12-19T21:00+00:00")
            def add_sighting():
                subprocess.run([PYTHON, LOG, log, "add"], env=env, check=True,
                               input=json.dumps(entry)+"\n", text=True, capture_output=True)
            if existing:
                add_sighting()
                env["TEST_EXISTING"] = "1"
            # Quickshell confines QML imports to the configuration directory.
            for module in ("observatory/universe", "observatory/moon", "qml/Omanova", "mission-control/src"):
                shutil.copytree(ROOT / module, home / module)
            harness = home / "shell.qml"
            harness.write_text((ROOT / "tests/universe-desktop.qml").read_text().replace(
                '"../observatory/universe"', '"./observatory/universe"'))
            trace = home / "trace"
            with trace.open("wb") as out, subprocess.Popen(
                ["qs", "--no-color", "-n", "-p", harness],
                env=env, stdout=out, stderr=out) as app:
                try:
                    def wait_for(marker):
                        until = time.monotonic() + 10
                        while time.monotonic() < until:
                            if marker in trace.read_text():
                                return
                            if app.poll() is not None:
                                break
                            time.sleep(.05)
                        self.fail(marker + " missing\n" + trace.read_text()[-1400:])
                    if not existing:
                        wait_for("JOURNAL_OPEN")
                        self.assertEqual(json.loads((log / "observations.json").read_text())["entries"], [])
                        add_sighting()
                        wait_for("FIRST_LIGHT")
                        return
                    wait_for("EXPORTED")
                finally:
                    if app.poll() is None:
                        app.kill()
            patch = log / "First-Light.png"
            values = subprocess.check_output(
                ["magick", str(patch), "-background", "black", "-alpha", "remove",
                 "-format", "%w %h %k", "info:"], text=True, env=env)
            width, height, colours = map(int, values.split())
            self.assertEqual((width, height), (306, 306))
            self.assertGreater(colours, 100, "Blank or transparent mission patch")
            # The gallery cell is rectangular. Preserve the original square artwork.
            bounds = subprocess.check_output(
                ["magick", str(patch), "-alpha", "extract", "-threshold", "50%",
                 "-bordercolor", "black", "-border", "1", "-trim", "-format", "%w %h", "info:"],
                text=True, env=env)
            self.assertEqual(bounds, "306 306", "Patch was letterboxed or stretched")
