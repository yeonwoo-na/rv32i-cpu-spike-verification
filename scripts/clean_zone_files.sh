#!/usr/bin/env bash
set -euo pipefail

ROOT="${1:-.}"

echo "[preview]"
find "$ROOT" -type f \( -name '*:Zone*' -o -name '*Zone.Identifier*' \) -print || true

echo
read -r -p "Delete these files? [y/N] " ans

if [[ "$ans" =~ ^[Yy]$ ]]; then
  find "$ROOT" -type f \( -name '*:Zone*' -o -name '*Zone.Identifier*' \) -delete
  echo "done"
else
  echo "cancelled"
fi
