#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../fedora-vm" --source-only
fail() { echo "FAIL $*"; exit 1; }
work=$(mktemp -d)
keys=$work/keys plasma=$work/plasma calls=$work/calls
vm_running() { return 0; }
wait_unpaused() { shift; "$@"; }
qmp() { printf '%s\n' "$@" >>"$keys"; }
guest() {
  echo "$1" >>"$calls"
  case $1 in
    "systemctl is-enabled sddm.service") echo "$SDDM" ;;
    *"pgrep -u"*plasmashell*)
      local next
      next=$(head -n 1 "$plasma")
      sed -i 1d "$plasma"
      [[ $next == up ]] ;;
    *) return 0 ;;
  esac
}
scenario() { SDDM=$1; : >"$keys"; : >"$calls"; printf '%s\n' "${@:2}" >"$plasma"; }
typed() { grep -o '"data":"[^"]*"' "$keys" | cut -d'"' -f4 | tr '\n' ' '; }
rounds() { grep -c '"ret"' "$keys" || true; }
PASSWORD_KEYS="f e d o r a ret "

scenario enabled up
cmd_login >/dev/null
[[ $(typed) == "$PASSWORD_KEYS" ]] || fail "one round typed: $(typed)"
grep -qxF "pgrep -x sddm-greeter-qt" "$calls" || fail "the greeter was never looked for by its 15-character process name"

scenario enabled down up
cmd_login >/dev/null
[[ $(rounds) == 2 ]] || fail "a missing session should retype once, typed $(rounds) times"
[[ $(typed) == "$PASSWORD_KEYS$PASSWORD_KEYS" ]] || fail "retype: $(typed)"

scenario enabled down down down
status=0
message=$( (cmd_login) 2>&1 >/dev/null ) || status=$?
((status != 0)) || fail "two misses exited zero"
[[ $message == *"No Plasma session after the SDDM greeter"* ]] || fail "message: $message"
[[ $(rounds) == 2 ]] || fail "two misses typed $(rounds) times"

scenario enabled down up up
cmd_session >/dev/null
[[ $(typed) == "$PASSWORD_KEYS" ]] || fail "session on sddm without plasmashell typed: $(typed)"

scenario enabled up up
cmd_session >/dev/null
[[ -z $(typed) ]] || fail "session with plasmashell running typed: $(typed)"

scenario disabled up
cmd_session >/dev/null
[[ -z $(typed) ]] || fail "session on Plasma Login Manager typed: $(typed)"
grep -q 'restart plasmalogin' "$calls" && fail "session restarted plasmalogin on a plasmashell that was up"
echo PASS
