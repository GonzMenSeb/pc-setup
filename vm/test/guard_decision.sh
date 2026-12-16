#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../fedora-vm" --source-only
check() { local want=$5; [[ $(guard_decision "$1" "$2" "$3" "$4") == "$want" ]] || { echo "FAIL $*"; exit 1; }; }
check 96 0 97 87 hold
check 97 0 97 87 pause
check 99 1 97 87 hold
check 88 1 97 87 hold
check 87 1 97 87 resume
check 60 0 97 87 hold
fake=$(mktemp -d); mkdir -p "$fake/hwmon3"; echo coretemp >"$fake/hwmon3/name"; echo "Package id 0" >"$fake/hwmon3/temp1_label"; echo 71500 >"$fake/hwmon3/temp1_input"
[[ $(HWMON_ROOT=$fake read_cpu_temp) == 71 ]] || { echo "FAIL coretemp fallback"; exit 1; }
empty=$(mktemp -d); ! HWMON_ROOT=$empty read_cpu_temp >/dev/null || { echo "FAIL no sensor"; exit 1; }
check "" 1 97 87 hold
check "" 0 97 87 hold
both=$(mktemp -d); mkdir -p "$both/hwmon1" "$both/hwmon2"
echo coretemp >"$both/hwmon1/name"; echo "Package id 0" >"$both/hwmon1/temp1_label"; echo 50000 >"$both/hwmon1/temp1_input"
echo k10temp >"$both/hwmon2/name"; echo 90000 >"$both/hwmon2/temp1_input"
[[ $(HWMON_ROOT=$both read_cpu_temp) == 90 ]] || { echo "FAIL k10temp preferred"; exit 1; }
STATE=$(mktemp -d)
calls=$STATE/calls
probe() { echo x >>"$calls"; return 1; }
echo "12:00:00 paused at 98 C" >"$STATE/guard.log"
wait_unpaused 2 probe &
waiter=$!
sleep 3
[[ ! -s $calls ]] || { echo "FAIL probe ran while paused"; exit 1; }
echo "12:00:03 resumed at 80 C" >>"$STATE/guard.log"
wait "$waiter" && { echo "FAIL wait_unpaused succeeded with a failing probe"; exit 1; }
[[ -s $calls ]] || { echo "FAIL probe never ran after resume"; exit 1; }
prompt=/tmp/claude-1000/s/784336608249/scratchpad/b10.ppm grub=/tmp/claude-1000/s/784336608249/scratchpad/b01.ppm
if [[ -f $prompt && -f $grub ]]; then
  blue_pixels "$prompt" | { read -r n; ((n > PROMPT_PIXELS)) || { echo "FAIL prompt not detected ($n)"; exit 1; }; }
  blue_pixels "$grub" | { read -r n; ((n <= PROMPT_PIXELS)) || { echo "FAIL grub mistaken for prompt ($n)"; exit 1; }; }
fi
echo PASS
