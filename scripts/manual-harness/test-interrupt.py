"""一時領域が作られた後に実際のジョブ全体を中断する。"""
import os
from pathlib import Path
import signal
import subprocess
import time


def interrupt():
    root = Path(os.environ["KMM_MANUAL_HARNESS_OUTPUT_ROOT"])
    previous = set(root.glob("run.*"))
    with (root / "interrupted.log").open("w") as log:
        child = subprocess.Popen(
            ["just", "harness-up", "tests/fixtures/alerts.md"],
            start_new_session=True, stdout=log, stderr=subprocess.STDOUT,
        )
        try:
            deadline = time.monotonic() + 15
            while not set(root.glob("run.*")) - previous:
                if child.poll() is not None or time.monotonic() >= deadline:
                    raise RuntimeError("harness did not start")
                time.sleep(0.02)
            os.killpg(child.pid, signal.SIGTERM)
            status = child.wait(timeout=15)
            if status not in (-signal.SIGTERM, 128 + signal.SIGTERM):
                raise RuntimeError(f"unexpected interrupt status {status}")
            while set(root.glob("run.*")) != previous or list(
                Path(os.environ["TMPDIR"]).glob("kmm-manual-harness-target.*")
            ):
                if time.monotonic() >= deadline:
                    raise RuntimeError("interrupted run left output behind")
                time.sleep(0.02)
        finally:
            if child.poll() is None:
                os.killpg(child.pid, signal.SIGTERM)
                child.wait()


if __name__ == "__main__":
    interrupt()
