#!/usr/bin/env bash
# Runs every automated check headlessly. Usage: bash game/tests/run_all.sh  (needs `godot` 4.7 on PATH)
set -u
cd "$(dirname "$0")/.."
export GODOT_SILENCE_ROOT_WARNING=1
G="${GODOT:-godot}"
fail=0
# Throwaway save files: tests never read or write the player's real save.
T="${TMPDIR:-/tmp}/ganh_test_$$"
mkdir -p "$T"
trap 'rm -rf "$T"' EXIT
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

step "day loop integration test (hub -> shift -> evening -> sleep)"
timeout 120 "$G" --headless res://tests/hub_test.tscn -- --save="$T/hub.json" 2>&1 | grep -E "^(ok|FAIL)|hub test|SCRIPT ERROR" ; [ "${PIPESTATUS[0]}" = 0 ] || fail=1

step "phase 3 hazards (dogs wake / bark / patrol hears, traffic lights)"
timeout 120 "$G" --headless res://tests/hazard_test.tscn -- --save="$T/hz.json" 2>&1 | grep -E "^(ok|FAIL)|hazard test|SCRIPT ERROR" ; [ "${PIPESTATUS[0]}" = 0 ] || fail=1

step "rainy shift with a VIP event (Hẻm Sâu, 25 s)"
out=$(timeout 120 "$G" --headless -- --solo=5 --bot --weather=rain --event=vip --unlock-all --quit-after=25 --save="$T/rain.json" 2>&1)
echo "$out" | grep -E "SCRIPT ERROR" && fail=1
echo "$out" | grep -q "weather=rain" && echo "rain shift ran" || { echo "rain shift did not start"; fail=1; }

step "balance simulation (peak swing per manoeuvre)"
timeout 120 "$G" --headless -s res://tests/balance_sim.gd 2>&1 | grep "^|"

step "solo shift with autopilot (Phố Cổ, 30 s)"
out=$(timeout 120 "$G" --headless -- --solo=2 --bot --quit-after=30 --save="$T/solo.json" 2>&1)
echo "$out" | grep -E "SCRIPT ERROR" && fail=1
echo "$out" | grep SUMMARY | cut -c1-220

step "LAN session: host + 2 clients on 127.0.0.1 (Chợ Đêm, 25 s)"
timeout 120 "$G" --headless -- --host=3 --level=3 --bot --name=Host --quit-after=30 --save="$T/h.json" > /tmp/ganh_host.log 2>&1 &
sleep 1.5
timeout 120 "$G" --headless -- --join=127.0.0.1 --bot --name=C1 --quit-after=25 --save="$T/c1.json" > /tmp/ganh_c1.log 2>&1 &
timeout 120 "$G" --headless -- --join=127.0.0.1 --bot --name=C2 --quit-after=25 --save="$T/c2.json" > /tmp/ganh_c2.log 2>&1
wait
for f in host c1 c2; do
  grep -q "SCRIPT ERROR" /tmp/ganh_$f.log && { echo "script error in $f"; fail=1; }
done
for f in c1 c2; do
  grep -q "shift started level=3 players=3" /tmp/ganh_$f.log && echo "$f joined a 3-player shift" || { echo "$f did not join"; fail=1; }
  grep -q '"state":"PLAYING"' /tmp/ganh_$f.log && echo "$f still in the shift after 25 s" || { echo "$f dropped out"; fail=1; }
done

step "LAN hub: host in Xóm trọ, 2 clients join late"
timeout 120 "$G" --headless -- --host=1 --hub --name=Host --quit-after=14 --save="$T/hh.json" > /tmp/ganh_hub_host.log 2>&1 &
sleep 1.5
timeout 120 "$G" --headless -- --join=127.0.0.1 --name=C1 --quit-after=11 --save="$T/hc1.json" > /tmp/ganh_hub_c1.log 2>&1 &
sleep 2
timeout 120 "$G" --headless -- --join=127.0.0.1 --name=C2 --quit-after=8 --save="$T/hc2.json" > /tmp/ganh_hub_c2.log 2>&1
wait
for f in host c1 c2; do
  grep -q "SCRIPT ERROR" /tmp/ganh_hub_$f.log && { echo "script error in hub $f"; fail=1; }
  grep -q 'hub players=3' /tmp/ganh_hub_$f.log && echo "hub $f sees 3 vendors" || { echo "hub $f does not see 3 vendors"; fail=1; }
done

printf '\n%s\n' "$([ $fail = 0 ] && echo 'ALL CHECKS PASSED' || echo 'SOME CHECKS FAILED')"
exit $fail
