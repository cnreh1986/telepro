#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

# Full portable package: universal binary, deploymentBundle/, zip, dist/, desktop toggle.
exec "$ROOT/scripts/package-deployment-bundle.sh" "$@"
