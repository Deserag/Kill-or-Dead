#!/usr/bin/env bash
set -eu
logs=$(mktemp -d)
trap 'cat "$logs"/*; rm -rf "$logs"' EXIT
timeout 15 godot --headless -- smoke >"$logs/solo" 2>&1
timeout 20 godot --headless -- host >"$logs/server" 2>&1 &
server=$!
sleep 1
timeout 15 godot --headless -- client >"$logs/client" 2>&1
wait "$server"
grep -q 'PASS smoke' "$logs/solo"
grep -q 'PASS client' "$logs/client"
grep -q 'PASS host' "$logs/server"
if grep 'ERROR:' "$logs"/*; then exit 1; fi
