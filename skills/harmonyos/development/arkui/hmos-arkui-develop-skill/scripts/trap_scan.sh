#!/usr/bin/env bash
# Deterministic pre-build trap scan runner.
# Picks the first available runtime: node -> DevEco bundled node -> python3.
# Exit codes: 0 clean, 1 findings, 2 no runtime (run core-traps D manually).
set -u

SRC=${BASH_SOURCE[0]}
case "$SRC" in
  */*) DIR=${SRC%/*} ;;
  *)   DIR=. ;;
esac
DIR=$(cd -- "$DIR" && pwd)

if command -v node >/dev/null 2>&1; then
  exec node "$DIR/trap_scan.mjs" "$@"
fi

for candidate in \
  "/Applications/DevEco-Studio.app/Contents/tools/node/bin/node" \
  "${DEVECO_HOME:-}/tools/node/bin/node" \
  "${DEVECO_STUDIO_HOME:-}/tools/node/bin/node"; do
  if [ -n "$candidate" ] && [ -x "$candidate" ]; then
    exec "$candidate" "$DIR/trap_scan.mjs" "$@"
  fi
done

if command -v python3 >/dev/null 2>&1; then
  exec python3 "$DIR/trap_scan.py" "$@"
fi

echo "trap_scan: no node/python3 found; run the manual checklist in core-traps D" >&2
exit 2
