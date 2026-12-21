#!/usr/bin/env bash
set -eu
logs=$(mktemp -d)
trap 'head -40 "$logs"/*; rm -rf "$logs"' EXIT
timeout 35 godot --headless --fixed-fps 60 --quit-after 3400 -- playthrough >"$logs/controls" 2>&1
grep -q "PASS playthrough" "$logs/controls"
timeout 35 godot --headless --fixed-fps 60 --quit-after 3400 -- playthrough spiral >"$logs/spiral" 2>&1
grep -q "PASS playthrough" "$logs/spiral"
for scenario in layout load restore parkour; do
  timeout 35 godot --headless -- "$scenario" >"$logs/$scenario" 2>&1
  grep -q "PASS $scenario" "$logs/$scenario"
done
timeout 35 godot --headless -- smoke >"$logs/solo" 2>&1
timeout 45 godot --headless -- host >"$logs/server" 2>&1 &
server=$!
sleep 1
jobs=()
for slot in 1 2 3 4 5; do
  timeout 40 godot --headless -- client "$slot" >"$logs/client$slot" 2>&1 &
  jobs+=($!)
done
for pid in "${jobs[@]}" "$server"; do wait "$pid"; done
grep -q 'PASS smoke' "$logs/solo"
for slot in 1 2 3 4 5; do grep -q "PASS client $slot" "$logs/client$slot"; done
grep -q 'PASS host' "$logs/server"
if grep -Em1 'ERROR:|above the MTU' "$logs"/*; then exit 1; fi
