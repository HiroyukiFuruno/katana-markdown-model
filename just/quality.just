# Apply rustfmt
fmt:
    {{CARGO}} fmt --all

# Check rustfmt output
fmt-check:
    {{CARGO}} fmt --all -- --check

# Enforce the shared 200-line implementation limit on changed worktree files
file-length:
    python3 scripts/hooks/file_length.py --worktree

# Run Clippy with zero warnings
lint:
    {{CARGO}} clippy -j {{JOBS}} --workspace --all-targets --all-features --locked -- -D warnings

# Run repository AST lint through the shared KAL crate
ast-lint:
    {{CARGO}} test -j {{JOBS}} --test repository_ast_lint --locked -- --nocapture

# Run unit and integration tests
test:
    {{CARGO}} test --workspace --locked

# Validate active OpenSpec changes
openspec-check:
    @for change_dir in openspec/changes/*; do \
        [ -d "$change_dir" ] || continue; \
        change="$(basename "$change_dir")"; \
        [ "$change" = "archive" ] && continue; \
        scripts/openspec validate "$change" --strict; \
    done

# Validate hook and release cleanup contracts and regression cases
contract-checks:
    bash scripts/hooks/test-validate-issue-and-dependency-contract.sh
    python3 scripts/hooks/test_file_length.py
    bash scripts/release/test-cleanup-after-release.sh
    just harness-contract-check

# Local quality gate
check: fmt-check file-length lint ast-lint test openspec-check
    @echo "All checks passed"

# Release readiness gate without publishing
release-check: check
    {{CARGO}} package --locked --allow-dirty
    {{CARGO}} publish --dry-run --locked --allow-dirty
