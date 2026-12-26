#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
game="${FACTORIO:-$HOME/Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/MacOS/factorio}"
sandbox="$(mktemp -d "$PWD/.sandbox.XXXXXX")"
echo "Sandbox: $sandbox"
mkdir -p "$sandbox/mods" "$sandbox/scenarios"
cp -R tests/expedition "$sandbox/scenarios/"
ln -s "$PWD/ghost-in-the-machine" "$sandbox/mods/ghost-in-the-machine"
printf '[path]\nread-data=__PATH__system-read-data__\nwrite-data=%s\n' "$sandbox" > "$sandbox/config.ini"
printf '{"mods":[{"name":"base","enabled":true},{"name":"space-age","enabled":true},{"name":"quality","enabled":true},{"name":"elevated-rails","enabled":true},{"name":"ghost-in-the-machine","enabled":true}]}' > "$sandbox/mods/mod-list.json"
"$game" -c "$sandbox/config.ini" --mod-directory "$sandbox/mods" --test-scenario expedition --test-ticks 36000 > "$sandbox/test.log" 2>&1 || { tail -25 "$sandbox/test.log"; exit 1; }
grep -E 'PASS|Loading:' "$sandbox/test.log" || true
grep -q 'TEST PASS' "$sandbox/test.log"
