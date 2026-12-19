# Build the development-only manual harness
harness-check:
    set -euo pipefail; \
    target_dir="$(mktemp -d "${TMPDIR:-/tmp}/kmm-manual-harness-target.XXXXXX")"; \
    cleanup() { status=$?; rm -rf "$target_dir"; return "$status"; }; \
    trap cleanup EXIT; trap 'exit 130' INT; trap 'exit 143' TERM; \
    CARGO_TARGET_DIR="$target_dir" CARGO_BUILD_BUILD_DIR="$target_dir/build" {{CARGO}} check --manifest-path tools/manual-harness/Cargo.toml --locked

# Open the development-only manual harness for release-before inspection
[positional-arguments]
harness-up *args:
    set -euo pipefail; \
    target_dir="$(mktemp -d "${TMPDIR:-/tmp}/kmm-manual-harness-target.XXXXXX")"; \
    run_dir=""; \
    output_path=""; \
    cleanup() { \
        status=$?; \
        rm -rf "$target_dir"; \
        if [ -n "$run_dir" ] && { [ "$status" -ne 0 ] || [ ! -s "$output_path" ]; }; then rm -rf "$run_dir"; fi; \
        return "$status"; \
    }; \
    trap cleanup EXIT; trap 'exit 130' INT; trap 'exit 143' TERM; \
    output_root="${KMM_MANUAL_HARNESS_OUTPUT_ROOT:-tmp/manual-harness}"; \
    mkdir -p "$output_root"; \
    run_dir="$(mktemp -d "$output_root/run.XXXXXX")"; \
    output_path="$run_dir/index.html"; \
    if [ "$#" -gt 1 ]; then \
        echo "harness-up accepts zero or one Markdown path" >&2; exit 2; \
    elif [ "$#" -eq 1 ]; then \
        KMM_MANUAL_HARNESS_OUTPUT="$output_path" CARGO_TARGET_DIR="$target_dir" CARGO_BUILD_BUILD_DIR="$target_dir/build" {{CARGO}} run --manifest-path tools/manual-harness/Cargo.toml --locked -- "$1"; \
    else \
        KMM_MANUAL_HARNESS_OUTPUT="$output_path" CARGO_TARGET_DIR="$target_dir" CARGO_BUILD_BUILD_DIR="$target_dir/build" {{CARGO}} run --manifest-path tools/manual-harness/Cargo.toml --locked; \
    fi

# Automatically exercise concurrent, failed, and interrupted harness runs.
harness-contract-check:
    bash scripts/manual-harness/test-contract.sh
