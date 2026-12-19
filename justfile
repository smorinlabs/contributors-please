default:
    @just --list

# Run the full local verification script (requires ../contributors-please-action when present)
[group('workflow')]
check:
    npm run check

# CP-LIB-001: schema tests
[group('ci')]
test-schema:
    npm test -- test/schemas.test.ts test/engine/config.test.ts

# CP-LIB-001: verify generated schema TypeScript types are up to date
[group('ci')]
schema-codegen:
    npm run schema:codegen
    git diff --exit-code -- src/types

# CP-LIB-002: classifier tests
[group('ci')]
test-classifier:
    npm test -- test/engine/path-classifier.test.ts

# CP-LIB-003: state tests
[group('ci')]
test-state:
    npm test -- test/engine/state.test.ts test/engine/contributors.test.ts

# CP-LIB-004/013/014/015/016: render tests
[group('ci')]
test-rendering:
    npm test -- test/engine/render.test.ts

# CP-LIB-005: discovery identity tests
[group('ci')]
test-discovery-identity:
    npm test -- test/engine/git.test.ts test/engine/identity-join.test.ts test/engine/contributors.test.ts

# CP-LIB-006: selection tests
[group('ci')]
test-selection:
    npm test -- test/engine/contributors.test.ts

# CP-LIB-007: engine idempotency tests
[group('ci')]
test-engine-idempotency:
    npm test -- test/engine/contributors.test.ts

# CP-LIB-008: CLI tests
[group('ci')]
test-cli:
    npm test -- test/cli.test.ts

# CP-LIB-009: GitHub client tests
[group('ci')]
test-github-client:
    npm test -- test/engine/github.test.ts test/engine/identity-join.test.ts

# CP-LIB-010: public API tests and typecheck
[group('ci')]
test-public-api:
    npm test -- test/public-api.test.ts test/public-api-snapshot.test.ts
    npm run test:public-api

# CP-LIB-011: package metadata, version, and publish workflow tests
[group('ci')]
test-package-dist:
    npm test -- test/package-metadata.test.ts test/version.test.ts test/publish-workflow.test.ts

# CP-LIB-011: build package, validate CLI dist, and dry-run npm pack
[group('ci')]
package-dist:
    npm run build
    npm run check:dist-cli
    npm run check:pack

# CP-LIB-011: verify committed dist is in sync
[group('ci')]
check-dist-sync:
    git diff --exit-code -- dist

# CP-LIB-012: run result contract tests
[group('ci')]
test-run-result-contract:
    npm test -- test/action-outputs.test.ts test/engine/contributors.test.ts

# Check action outputs when sibling ../contributors-please-action checkout exists
[group('ci')]
check-action-outputs:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ ! -d ../contributors-please-action ]; then
        echo "[ci-local] SKIP (sibling ../contributors-please-action absent): check:action-outputs"
        exit 0
    fi
    npm run check:action-outputs

# Run local CI parity checks for the current OS (override via LOCAL_CI_OS_OVERRIDE=Linux|Darwin; pass --dry-run to preview)
[group('workflow')]
[positional-arguments]
ci-local *args:
    #!/usr/bin/env bash
    set -euo pipefail
    dry_run=0
    for arg in "$@"; do
        case "$arg" in
            --dry-run) dry_run=1 ;;
            *) echo "Unknown option for ci-local: $arg (supported: --dry-run)" >&2; exit 2 ;;
        esac
    done
    raw_os="${LOCAL_CI_OS_OVERRIDE:-$(uname -s)}"
    case "$raw_os" in
        Darwin|darwin|macOS|macos) target_os="macos" ;;
        Linux|linux)               target_os="linux" ;;
        *) echo "Unsupported OS for ci-local: ${raw_os}" >&2; exit 1 ;;
    esac

    for tool in node npm git; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "Missing prerequisite: $tool (install Node >=24 and git)" >&2
            exit 1
        fi
    done
    if [ "$dry_run" -eq 0 ] && [ ! -d node_modules ]; then
        echo "Missing node_modules; run: npm ci" >&2
        exit 1
    fi

    echo "[ci-local] target_os=${target_os} (portable suite)"
    steps=(
        "just test-schema"
        "just schema-codegen"
        "just test-classifier"
        "just test-state"
        "just test-rendering"
        "just test-discovery-identity"
        "just test-selection"
        "just test-engine-idempotency"
        "just test-cli"
        "just test-github-client"
        "just test-public-api"
        "just test-package-dist"
        "just package-dist"
        "just check-dist-sync"
        "just test-run-result-contract"
        "just check-action-outputs"
    )
    for step in "${steps[@]}"; do
        echo "+ $step"
        if [ "$dry_run" -eq 0 ]; then
            eval "$step"
        fi
    done
