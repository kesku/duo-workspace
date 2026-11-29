#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source Scripts/build-environment.sh
exec /usr/bin/python3 Scripts/local_signing.py ensure \
  --state-dir "${DUO_SIGNING_DIR:-$PWD/.secrets}" \
  --app "${1:-$DUO_BUILD_ROOT/mac/Build/Products/Debug/DuoWorkspaceHost.app}"
