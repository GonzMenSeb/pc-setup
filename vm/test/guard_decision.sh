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
echo PASS
