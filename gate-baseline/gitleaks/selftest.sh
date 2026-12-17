#!/usr/bin/env bash
# Fixture, clean-control and error-path tests for the built gitleaks binary (AR-373-02).
# Detection is asserted as: exit code 42 (configured via --exit-code) AND a JSON report
# with exactly one finding for the intended rule. Any other nonzero exit is an operational
# error and fails the test. The fake token is assembled at run time so this file never
# contains a token-shaped string.
# Usage: bash selftest.sh <path to gitleaks binary>
set -euo pipefail
BIN="$(realpath "${1:?gitleaks binary}")"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
FAKE="ghp_$(printf 'a1B2c3D4e5F6g7H8i9J0k1L2m3N4o5P6q7R8')"
DETECT=42
R="$T/report.json"

# scan <git|dir> <path>: prints the exit code, writes the redacted JSON report to $R.
scan() { rm -f "$R"; local rc=0; "$BIN" "$1" "$2" --redact --no-banner --exit-code "$DETECT" -f json -r "$R" >"$T/scan.log" 2>&1 || rc=$?; echo "$rc"; }
expect_clean() { local rc; rc="$(scan "$1" "$2")"
  [ "$rc" = 0 ] || { echo "FAIL: $3 (exit $rc, want 0)"; cat "$T/scan.log"; exit 1; }
  [ "$(grep -c '"RuleID"' "$R" || true)" = 0 ] || { echo "FAIL: $3 (report has findings)"; exit 1; }; }
expect_leak() { local rc; rc="$(scan "$1" "$2")"
  [ "$rc" = "$DETECT" ] || { echo "FAIL: $3 (exit $rc, want $DETECT; operational error is not a detection)"; cat "$T/scan.log"; exit 1; }
  [ "$(grep -c '"RuleID": "github-pat"' "$R" || true)" = 1 ] || { echo "FAIL: $3 (want exactly one github-pat finding)"; exit 1; }
  ! grep -q "$FAKE" "$R" || { echo "FAIL: $3 (report not redacted)"; exit 1; }; }

mkdir "$T/repo" && cd "$T/repo" && git init -q . && git config user.email t@example.invalid && git config user.name t
echo clean > a.txt && git add a.txt && git commit -qm clean
expect_clean git . "clean history flagged"
expect_clean dir . "clean tree flagged"
echo "token=$FAKE" > leak.txt && git add leak.txt && git commit -qm fixture
expect_leak git . "history fixture not detected"
expect_leak dir . "tree fixture not detected"
git rm -q leak.txt && git commit -qm remove
expect_clean dir . "removed tree still flagged"
expect_leak git . "removed-but-in-history fixture not detected"
mkdir out && echo "x=$FAKE" > out/bundle.js
expect_leak dir out "build-output fixture not detected"

# Error-path controls: operational errors must NOT look like a detection or a clean pass.
rc="$(scan dir "$T/does-not-exist")"
[ "$rc" != 0 ] && [ "$rc" != "$DETECT" ] || { echo "FAIL: missing path gave exit $rc"; exit 1; }
printf 'not = [valid' > "$T/bad.toml"; rm -f "$R"; rc=0
"$BIN" dir . --config "$T/bad.toml" --no-banner --exit-code "$DETECT" >/dev/null 2>&1 || rc=$?
[ "$rc" != 0 ] && [ "$rc" != "$DETECT" ] || { echo "FAIL: invalid config gave exit $rc"; exit 1; }
echo "selftest ok: clean controls pass; 4 fixtures give exit $DETECT with one redacted github-pat finding; operational errors are not detections"
