#!/bin/bash
# Formats the docs, the test checklist's scripts and pages, and the YAML with Prettier.
# Swift is not Prettier's; what it leaves alone is listed in .prettierignore.
# Needs Node.js. Pass --check to only report files that need it (CI does this).
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "${1:-}" = "--check" ]; then
  npx --yes prettier@3.9.10 --check .
else
  npx --yes prettier@3.9.10 --write .
fi
