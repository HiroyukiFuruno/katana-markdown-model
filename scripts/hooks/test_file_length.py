"""200行ゲートが変更対象を検出し、境界値を許容することを検証する。"""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

GUARD = Path(__file__).with_name("file_length.py").resolve()


class FileLengthTest(unittest.TestCase):
    def test_worktree_and_base_detect_over_limit(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)

            def git(*args):
                subprocess.run(["git", *args], cwd=root, check=True, stdout=subprocess.DEVNULL)

            def check(*args):
                return subprocess.run([sys.executable, str(GUARD), *args], cwd=root, capture_output=True, text=True)

            git("init", "-q")
            git("config", "user.name", "Fixture")
            git("config", "user.email", "fixture@example.invalid")
            git("config", "commit.gpgsign", "false")
            (root / "README.md").write_text("base\n")
            git("add", ".")
            git("commit", "-qm", "base")
            source = root / "src" / "long.rs"
            source.parent.mkdir()
            source.write_text("x\n" * 201)
            git("add", ".")
            self.assertEqual(check("--staged").returncode, 1)
            self.assertEqual(check("--worktree").returncode, 1)
            git("commit", "-qm", "candidate")
            result = check("--base", "HEAD^")
            self.assertEqual(result.returncode, 1)
            self.assertIn("src/long.rs: 201 lines", result.stderr)

    def test_exact_limit_passes(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            subprocess.run(["git", "init", "-q"], cwd=root, check=True)
            (root / "exact.py").write_text("x\n" * 200)
            result = subprocess.run([sys.executable, str(GUARD), "--all"], cwd=root)
            self.assertEqual(result.returncode, 0)


if __name__ == "__main__":
    unittest.main()
