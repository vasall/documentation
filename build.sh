#!/usr/bin/env bash
# Sync all repos and build the site into ./site
# Usage:  DOCS_TOKEN=github_pat_... ./build.sh          (build)
#         DOCS_TOKEN=github_pat_... ./build.sh serve    (live preview on http://localhost:8000)
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -d .venv ]; then
  python3 -m venv .venv
  .venv/bin/pip install -q -r requirements.txt
fi

.venv/bin/python scripts/sync.py
if [ "${1:-}" = "serve" ]; then
  .venv/bin/zensical serve -f zensical.generated.toml
else
  .venv/bin/zensical build --clean -f zensical.generated.toml
fi
