#!/usr/bin/env bash
# Build gitleaks from pinned source with a patched Go toolchain (THE-326, option 1).
# Pinned: Go tarball checksum, gitleaks commit, committed go.mod/go.sum patch, output binary checksum.
# Modules come only from the committed gitleaks.go.mod/gitleaks.go.sum (checked by -mod=readonly);
# there is no `go get` here. Any mismatch fails the job.
# Usage: bash build-gitleaks.sh <absolute output dir>
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:?output directory}"
GO_VERSION=1.26.12
GO_SHA256=625e6b3f7170876645a980a9c5813c1bba8b3182ba2d06f002b8dcbb599b9f1f
GL_COMMIT=83d9cd684c87d95d656c1458ef04895a7f1cbd8e # gitleaks v8.30.1
PATCH_SHA256="$(cd "$HERE" && sha256sum gitleaks.go.mod gitleaks.go.sum | sha256sum | cut -d' ' -f1)"
EXPECTED_PATCH_SHA256=4c59a9c723ffc6f388759fdcbe89fc2e9f87ad65219b42ccb25dbee5fce26b5a
BIN_SHA256=5b8c58bf9c97da26ac759f1a1dffc11051e650652814621421d97ac47619d1ba
test "$PATCH_SHA256" = "$EXPECTED_PATCH_SHA256" || { echo "patch checksum mismatch: $PATCH_SHA256"; exit 1; }
mkdir -p "$OUT" && cd "$OUT"
curl -fsSLo go.tgz "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz"
echo "${GO_SHA256}  go.tgz" | sha256sum -c -
tar -xzf go.tgz
git clone --quiet https://github.com/gitleaks/gitleaks.git src
cd src
git checkout --quiet "$GL_COMMIT"
test "$(git rev-parse HEAD)" = "$GL_COMMIT"
cp "$HERE/gitleaks.go.mod" go.mod
cp "$HERE/gitleaks.go.sum" go.sum
export PATH="$OUT/go/bin:$PATH" GOTOOLCHAIN=local CGO_ENABLED=0 GOFLAGS=-mod=readonly
go version
go build -trimpath -o "$OUT/gitleaks" .
echo "${BIN_SHA256}  $OUT/gitleaks" | sha256sum -c -
"$OUT/gitleaks" version
