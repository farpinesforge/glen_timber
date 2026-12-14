"""Run real runner fault cases without putting broken scripts in game/tests."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

GODOT = os.environ.get("GODOT_BIN") or "/Applications/Godot.app/Contents/MacOS/Godot"
TESTS = Path(__file__).resolve().parents[1] / "game/tests"


class GodotRunnerTest(unittest.TestCase):
    def run_fixture(self, body, should_pass=False):
        with tempfile.TemporaryDirectory() as folder:
            project = Path(folder)
            (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="RunnerCheck"\n')
            tests = project / "tests"
            tests.mkdir()
            for name in ("case.gd", "run_tests.gd"):
                shutil.copyfile(TESTS / name, tests / name)
            if body is not None:
                (tests / "test_probe.gd").write_text(
                    'extends "res://tests/case.gd"\nfunc test_probe():\n\t' + body + '\n'
                )
            result = subprocess.run(
                [GODOT, "--headless", "--path", folder, "--script", "res://tests/run_tests.gd"],
                env=dict(os.environ, HOME=folder), timeout=15, text=True,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            )
            self.assertEqual(result.returncode, 0 if should_pass else 1, result.stdout)
            self.assertIn("TESTS PASSED" if should_pass else "TESTS FAILED", result.stdout)
            if not should_pass:
                self.assertNotIn("TESTS PASSED", result.stdout)
            return result.stdout

    def test_runtime_error_after_passing_assertion(self):
        output = self.run_fixture('assert_true(true, "setup")\n\tawait physics_frames()\n\tvar missing = null\n\tmissing.invalid_call()')
        self.assertIn("SCRIPT ERROR", output)
        self.assertIn("FAIL  test_probe.gd::test_probe", output)

    def test_empty_discovery(self):
        self.run_fixture(None)

    def test_no_assertion(self):
        self.run_fixture("pass")

    def test_invalid_script(self):
        self.run_fixture("var x =")

    def test_warning_is_allowed(self):
        self.run_fixture('push_warning("expected")\n\tassert_eq(2, 2, "baseline")', True)


if __name__ == "__main__":
    unittest.main()
