#!/usr/bin/env bash
# Runs every automated check headlessly. Usage: bash game/tests/run_all.sh  (needs `godot` 4.7 on PATH)
set -u
cd "$(dirname "$0")/.."
export GODOT_SILENCE_ROOT_WARNING=1
G="${GODOT:-godot}"
fail=0
step() { printf '\n== %s\n' "$1"; }

step "import"
timeout 300 "$G" --headless --import >/dev/null 2>&1

step "unit tests"
timeout 120 "$G" --headless -s res://tests/run_tests.gd 2>&1 | grep -E "^(ok|FAIL)|checks" || true
timeout 120 "$G" --headless -s res://tests/run_tests.gd >/dev/null 2>&1 || fail=1

step "co-op tray integration test"
timeout 120 "$G" --headless res://tests/tray_test.tscn 2>&1 | grep -E "^(ok|FAIL)|tray test" ; [ "${PIPESTATUS[0]}" = 0 ] || fail=1

step "patrol AI integration test"
timeout 120 "$G" --headless res://tests/patrol_test.tscn 2>&1 | grep -E "^(ok|FAIL)|patrol test" ; [ "${PIPESTATUS[0]}" = 0 ] || fail=1

step "balance simulation (peak swing per manoeuvre)"
timeout 120 "$G" --headless -s res://tests/balance_sim.gd 2>&1 | grep "^|"

step "solo shift with autopilot (Phố Cổ, 30 s)"
out=$(timeout 120 "$G" --headless -- --solo=2 --bot --quit-after=30 2>&1)
echo "$out" | grep -E "SCRIPT ERROR" && fail=1
echo "$out" | grep SUMMARY | cut -c1-220

step "LAN session: host + 2 clients on 127.0.0.1 (Chợ Đêm, 25 s)"
timeout 120 "$G" --headless -- --host=3 --level=3 --bot --name=Host --quit-after=30 > /tmp/ganh_host.log 2>&1 &
sleep 1.5
timeout 120 "$G" --headless -- --join=127.0.0.1 --bot --name=C1 --quit-after=25 > /tmp/ganh_c1.log 2>&1 &
timeout 120 "$G" --headless -- --join=127.0.0.1 --bot --name=C2 --quit-after=25 > /tmp/ganh_c2.log 2>&1
wait
for f in host c1 c2; do
  grep -q "SCRIPT ERROR" /tmp/ganh_$f.log && { echo "script error in $f"; fail=1; }
done
grep -q '"roster":3,"state":"PLAYING"' /tmp/ganh_c1.log && echo "client 1 saw 3 players in a running shift" || { echo "client 1 did not join"; fail=1; }
grep -q '"roster":3,"state":"PLAYING"' /tmp/ganh_c2.log && echo "client 2 saw 3 players in a running shift" || { echo "client 2 did not join"; fail=1; }

printf '\n%s\n' "$([ $fail = 0 ] && echo 'ALL CHECKS PASSED' || echo 'SOME CHECKS FAILED')"
exit $fail
