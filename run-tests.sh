#!/usr/bin/env bash
# Runs the ascii-crush checks: capability audit (zero grants),
# crush-test suite, CLI fixture tests, crush-pkg check.
# Expects a crush 0.13.0 toolchain (or set CRUSH_BIN) and a
# crush-test checkout (or set CRUSH_TEST_SRC).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
CRUSH_BIN="${CRUSH_BIN:-$HOME/workspace/crush-bin/crush-0.13.0-x86_64-unknown-linux-gnu}"
CRUSH_RUN="${CRUSH_RUN:-$CRUSH_BIN/crush-run}"
CRUSH_PKG="${CRUSH_PKG:-$CRUSH_BIN/crush-pkg}"
CRUSH_TEST_SRC="${CRUSH_TEST_SRC:-$HOME/workspace/crush-test/src}"
FIXTURES="$ROOT/tests/fixtures"

fail() { echo "FAIL: $*" >&2; exit 1; }

run_cli() {
    "$CRUSH_RUN" run -L "$ROOT/src" --max-steps 50000000 "$ROOT/src/cli.crush" -- "$@" < /dev/null
}

run_cli_stdin() {
    local stdin_file="$1"; shift
    "$CRUSH_RUN" run -L "$ROOT/src" --max-steps 50000000 "$ROOT/src/cli.crush" -- "$@" < "$stdin_file"
}

check_cli() {
    local expected="$1"; shift
    run_cli "$@" > /tmp/ascii-out.txt
    if ! diff -u "$FIXTURES/$expected" /tmp/ascii-out.txt > /tmp/ascii-diff.txt; then
        echo "--- diff (cli $* vs $expected):" >&2
        cat /tmp/ascii-diff.txt >&2
        fail "cli $* output differs from $expected"
    fi
    echo "OK: cli $*"
}

check_cli_stdin() {
    local stdin_file="$1" expected="$2"; shift 2
    run_cli_stdin "$stdin_file" "$@" > /tmp/ascii-out.txt
    if ! diff -u "$FIXTURES/$expected" /tmp/ascii-out.txt > /tmp/ascii-diff.txt; then
        echo "--- diff (cli $* < $stdin_file vs $expected):" >&2
        cat /tmp/ascii-diff.txt >&2
        fail "cli $* output differs from $expected"
    fi
    echo "OK: cli $* < $(basename "$stdin_file")"
}

# Expect a CLI invocation to exit 1 with a message containing $1.
expect_error() {
    local want="$1"; shift
    if run_cli "$@" > /tmp/ascii-out.txt 2>&1; then
        fail "cli $* must exit 1"
    fi
    grep -qF -- "$want" /tmp/ascii-out.txt || fail "cli $* must say '$want' (got: $(cat /tmp/ascii-out.txt))"
    echo "OK: cli $* exits 1 ($want)"
}

echo "=== 1. Capability audit: zero grants ==="
for f in src/ascii.crush src/cli.crush; do
    CAPS_OUT="$("$CRUSH_RUN" caps -L "$ROOT/src" "$ROOT/$f")"
    echo "$CAPS_OUT"
    echo "$CAPS_OUT" | grep -qF "needs no grants" \
        || fail "$f must need no grants"
    if echo "$CAPS_OUT" | grep -qE "^[[:space:]]+--"; then
        fail "$f must not list any grant flag"
    fi
    echo "OK: $f needs no grants"
done

echo ""
echo "=== 2. Running tests/test_ascii.crush (powered by crush-test) ==="
"$CRUSH_RUN" run -L "$ROOT/src" -L "$CRUSH_TEST_SRC" --max-steps 50000000 "$ROOT/tests/test_ascii.crush" < /dev/null

echo ""
echo "=== 3. CLI fixture tests ==="
check_cli banner-block.expected banner HI NIX
check_cli banner-mini.expected banner --font mini "Hi, nix!"
check_cli_stdin "$FIXTURES/box.txt" box-ascii.expected box
check_cli_stdin "$FIXTURES/box.txt" box-rounded.expected box --style rounded
check_cli_stdin "$FIXTURES/box.txt" box-double.expected box --style=double
check_cli_stdin "$FIXTURES/box.txt" box-heavy.expected box --style heavy
check_cli rule.expected rule 24 gate
check_cli rule-plain.expected rule 10
check_cli art-cat.expected art cat
check_cli art-list.expected art --list

OUT="$(run_cli --help)"
echo "$OUT" | grep -qF "usage: cli.crush" || fail "--help must print usage"
echo "OK: --help exits 0"

expect_error "error: unknown font: nope" banner --font nope HI
expect_error "error: banner needs text" banner
expect_error "error: --font needs a value" banner --font
expect_error "error: unknown option: --bogus" banner --bogus HI
expect_error "error: width must be a non-negative integer: abc" rule abc
expect_error "error: rule needs a width" rule
expect_error "error: unknown art: nope" art nope
expect_error "error: art takes one name" art cat dog
expect_error "error: unknown command: nope" nope

if run_cli > /tmp/ascii-out.txt 2>&1; then
    fail "no arguments must exit 1"
fi
grep -qF "usage: cli.crush" /tmp/ascii-out.txt || fail "no arguments must print usage"
echo "OK: no arguments exits 1 with usage"

if printf 'hi\n' | run_cli_stdin /dev/stdin box --style nope > /tmp/ascii-out.txt 2>&1; then
    fail "box --style nope must exit 1"
fi
grep -qF "error: unknown style: nope" /tmp/ascii-out.txt || fail "box --style nope must say so"
echo "OK: box --style nope exits 1"

echo ""
echo "=== 4. crush-pkg check ==="
(cd "$ROOT" && "$CRUSH_PKG" check)

echo ""
echo "ALL ASCII-CRUSH CHECKS PASSED."
