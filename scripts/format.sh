#!/bin/bash
# Formats the repository.
#   Swift: swift-format with .swift-format, every tracked .swift file except those in
#          .swift-format-skip. Needs swift-format (it comes with Xcode and the Swift toolchain).
#   Docs:  Prettier for the Markdown, the test checklist's scripts and pages, and the YAML; what it
#          leaves alone is in .prettierignore. Needs Node.js.
# Usage: scripts/format.sh [--check] [swift|docs]   (no part: both)
#   --check only reports files that need formatting, and fails if any do (CI does this).
set -euo pipefail
cd "$(dirname "$0")/.."

check=false
if [ "${1:-}" = "--check" ]; then check=true; shift; fi
part="${1:-all}"

swift_format() {
  if command -v swift-format >/dev/null 2>&1; then swift-format "$@"
  elif command -v xcrun >/dev/null 2>&1; then xcrun swift-format "$@"
  else echo "swift-format not found (install Xcode or the Swift toolchain)" >&2; exit 1
  fi
}

format_swift() {
  local files=() f
  while IFS= read -r f; do
    grep -qxF "$f" <(grep -v '^#' .swift-format-skip) || files+=("$f")
  done < <(git ls-files '*.swift')
  if $check; then
    local bad=0
    for f in "${files[@]}"; do
      if ! swift_format format --configuration .swift-format "$f" | cmp -s - "$f"; then
        echo "needs formatting: $f"; bad=1
      fi
    done
    [ "$bad" = 0 ] && echo "All ${#files[@]} Swift files are formatted." || return 1
  else
    swift_format format --configuration .swift-format --in-place --parallel "${files[@]}"
    echo "Formatted ${#files[@]} Swift files."
  fi
}

format_docs() {
  if $check; then npx --yes prettier@3.9.10 --check .; else npx --yes prettier@3.9.10 --write .; fi
}

case "$part" in
  swift) format_swift ;;
  docs) format_docs ;;
  all) format_swift; format_docs ;;
  *) echo "usage: scripts/format.sh [--check] [swift|docs]" >&2; exit 2 ;;
esac
