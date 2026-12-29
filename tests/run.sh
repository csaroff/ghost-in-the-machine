#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
if [[ $# == 0 ]]; then
  for scenario in awakening terrain engineer alternator expedition vision speed; do
    bash tests/run.sh "$scenario"
  done
  exit 0
fi
game="${FACTORIO:-$HOME/Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/MacOS/factorio}"
sandbox="$(mktemp -d "$PWD/.sandbox.XXXXXX")"
echo "Sandbox: $sandbox"
mkdir -p "$sandbox/mods" "$sandbox/scenarios"
scenario=$1
cp -R "tests/$scenario" "$sandbox/scenarios/"
mod="$sandbox/mods/ghost-in-the-machine"
cp -R ghost-in-the-machine "$mod"
if [[ -f tests/$scenario/check.lua ]]; then
  cp "tests/$scenario/check.lua" "$mod/check.lua"
  printf '\nrequire("check")\n' >> "$mod/control.lua"
fi
printf '[path]\nread-data=__PATH__system-read-data__\nwrite-data=%s\n' "$sandbox" > "$sandbox/config.ini"
printf '{"mods":[{"name":"base","enabled":true},{"name":"space-age","enabled":true},{"name":"quality","enabled":true},{"name":"elevated-rails","enabled":true},{"name":"ghost-in-the-machine","enabled":true}]}' > "$sandbox/mods/mod-list.json"
"$game" -c "$sandbox/config.ini" --mod-directory "$sandbox/mods" --test-scenario "$scenario" --test-ticks "${TEST_TICKS:-36000}" > "$sandbox/test.log" 2>&1 || { tail -25 "$sandbox/test.log"; exit 1; }
grep -E 'PASS|Loading:' "$sandbox/test.log" || true
grep -q 'TEST PASS' "$sandbox/test.log"
