"""変更対象の実装ファイルが200行以内であることを検査する。"""
import argparse
import os
from pathlib import Path
import subprocess
import sys

LIMIT = 200
EXTENSIONS = {".rs", ".py", ".sh", ".bash", ".ps1", ".js", ".ts", ".tsx", ".jsx", ".just", ".html", ".css"}


def git(*args: str) -> bytes:
    return subprocess.check_output(["git", *args])


def implementation(path: str) -> bool:
    return Path(path).suffix.lower() in EXTENSIONS or path in {"Justfile", "scripts/openspec"}


def main() -> int:
    parser = argparse.ArgumentParser()
    scope = parser.add_mutually_exclusive_group(required=True)
    scope.add_argument("--staged", action="store_true")
    scope.add_argument("--base")
    scope.add_argument("--all", action="store_true")
    scope.add_argument("--worktree", action="store_true")
    args = parser.parse_args()
    if args.all:
        names = git("ls-files", "-z", "--cached", "--others", "--exclude-standard")
    elif args.worktree:
        names = git("diff", "--no-renames", "--name-only", "-z", "--diff-filter=AMT", "HEAD", "--")
        names += git("ls-files", "-z", "--others", "--exclude-standard")
    else:
        revisions = ["--cached"] if args.staged else [f"{args.base}...HEAD"]
        names = git("diff", "--no-renames", "--name-only", "-z", "--diff-filter=AMT", *revisions, "--")
    revision = "HEAD" if args.base else ""
    failures = 0
    for path in os.fsdecode(names).split("\0"):
        if not path or not implementation(path):
            continue
        file = Path(path)
        if args.all or args.worktree:
            if file.is_symlink() or not file.exists():
                continue
            source = file.read_bytes()
        else:
            source = git("cat-file", "blob", f"{revision}:{path}")
        count = len(source.splitlines())
        if count > LIMIT:
            print(f"{path}: {count} lines (limit {LIMIT})", file=sys.stderr)
            failures += 1
    return int(failures > 0)


if __name__ == "__main__":
    sys.exit(main())
