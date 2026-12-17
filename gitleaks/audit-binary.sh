#!/usr/bin/env bash
# Vulnerability audit of the built gitleaks binary with a pinned Trivy (AR-373-02/03).
# HIGH and CRITICAL fail the job. No ignore file, no --ignore-unfixed. Any scanner
# or database error also fails (set -e), so the audit cannot pass by not running.
# Logs scanner and database identity and the audited binary hash (AR-373-03).
# Usage: audit-binary.sh <work dir> <gitleaks binary>
set -euo pipefail
WORK="${1:?work directory}"
BIN="${2:?binary to audit}"
TRIVY_VERSION=0.77.0
TRIVY_SHA256=c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6
test -f "$BIN" || { echo "::error::binary to audit not found: $BIN"; exit 1; }
mkdir -p "$WORK/trivy-bin" "$WORK/audit-target" "$WORK/trivy-cache" && cd "$WORK"
curl -fsSLo trivy.tgz "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz"
echo "${TRIVY_SHA256}  trivy.tgz" | sha256sum -c -
tar -xzf trivy.tgz -C trivy-bin trivy
cp "$BIN" audit-target/gitleaks
echo "audited binary sha256: $(sha256sum audit-target/gitleaks | cut -d' ' -f1)"
./trivy-bin/trivy --version
./trivy-bin/trivy --cache-dir "$WORK/trivy-cache" rootfs --scanners vuln --severity HIGH,CRITICAL --exit-code 1 \
  --no-progress --format table audit-target
echo "trivy vulnerability DB metadata:"
cat "$WORK/trivy-cache/db/metadata.json"
echo
echo "trivy audit: no HIGH or CRITICAL findings"
