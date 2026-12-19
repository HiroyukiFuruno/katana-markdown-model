#!/usr/bin/env bash
set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
output_root="$(mktemp -d "${TMPDIR:-/tmp}/kmm-harness-contract.XXXXXX")"
trap 'rm -rf "$output_root"' EXIT
export TMPDIR="$output_root/builds"
mkdir -p "$TMPDIR"

target_count() {
  find "${TMPDIR:-/tmp}" -maxdepth 1 -type d -name 'kmm-manual-harness-target.*' | wc -l | tr -d ' '
}

before_targets="$(target_count)"
(
  cd "$repo_root"
  KMM_MANUAL_HARNESS_OUTPUT_ROOT="$output_root" just harness-up tests/fixtures/alerts.md >"$output_root/alerts.log" 2>&1
) & first=$!
(
  cd "$repo_root"
  KMM_MANUAL_HARNESS_OUTPUT_ROOT="$output_root" just harness-up tests/fixtures/description_list.md >"$output_root/description.log" 2>&1
) & second=$!
wait "$first"
wait "$second"
mapfile -t html_files < <(find "$output_root" -type f -name index.html | sort)
(( ${#html_files[@]} == 2 ))
[[ "$(grep -lF 'tests/fixtures/alerts.md' "${html_files[@]}" | wc -l | tr -d ' ')" -eq 1 ]]
[[ "$(grep -lF 'tests/fixtures/description_list.md' "${html_files[@]}" | wc -l | tr -d ' ')" -eq 1 ]]

before_runs="$(find "$output_root" -mindepth 1 -maxdepth 1 -type d -name 'run.*' | sort)"
if (
  cd "$repo_root"
  KMM_MANUAL_HARNESS_OUTPUT_ROOT="$output_root" just harness-up /definitely/missing/fixture.md >"$output_root/failure.log" 2>&1
); then
  echo "failure case unexpectedly passed" >&2
  exit 1
fi
after_runs="$(find "$output_root" -mindepth 1 -maxdepth 1 -type d -name 'run.*' | sort)"
[[ "$before_runs" == "$after_runs" ]]

blocked_root="$output_root/blocked-output"
printf '%s\n' blocked >"$blocked_root"
if (
  cd "$repo_root"
  KMM_MANUAL_HARNESS_OUTPUT_ROOT="$blocked_root" just harness-up tests/fixtures/alerts.md >"$output_root/blocked.log" 2>&1
); then
  echo "blocked output case unexpectedly passed" >&2
  exit 1
fi
[[ "$(target_count)" -eq "$before_targets" ]]

KMM_MANUAL_HARNESS_OUTPUT_ROOT="$output_root" python3 scripts/manual-harness/test-interrupt.py
[[ "$(target_count)" -eq "$before_targets" ]]
[[ "$(find "$output_root" -mindepth 1 -maxdepth 1 -type d -name 'run.*' | wc -l | tr -d ' ')" -eq 2 ]]

(
  cd "$repo_root"
  just harness-check >/dev/null
  just harness-check >/dev/null
)
[[ "$(target_count)" -eq "$before_targets" ]]
echo "manual harness contract passed"
