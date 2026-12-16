#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../fedora-vm" --source-only
fail() { echo "FAIL $*"; exit 1; }
work=$(mktemp -d)
mkdir "$work/bin"
cat >"$work/bin/ssh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" >"$FAKE_SSH_ARGV"
STUB
chmod +x "$work/bin/ssh"
export PATH=$work/bin:$PATH FAKE_SSH_ARGV=$work/argv
remote() { tail -n 1 "$FAKE_SSH_ARGV"; }
sent() { wc -l <"$FAKE_SSH_ARGV"; }
host="$GUEST_USER@127.0.0.1"

(cmd_ssh 'ls /nonexistent/*')
[[ $(remote) == "bash -c "* ]] || fail "ssh with a command sent: $(remote)"
[[ $(remote) != "$host" ]] || fail "ssh sent only the host"
before=$(sent)

guest 'ls /nonexistent/*'
[[ $(remote) == "bash -c "* ]] || fail "guest sent: $(remote)"
[[ $(sent) == "$before" ]] || fail "guest sent a different number of arguments"

guest echo one two
[[ $(remote) == "bash -c echo\ one\ two" ]] || fail "guest joined its words wrongly: $(remote)"

(cmd_ssh)
[[ $(remote) == "$host" ]] || fail "interactive ssh sent a command: $(remote)"

if command -v zsh >/dev/null; then
  guest 'ls /nonexistent/*'
  output=$(zsh -fc "$(remote)" 2>&1 || true)
  [[ $output == *"No such file"* ]] || fail "the glob was parsed by zsh: $output"
  guest 'x="a b"; for w in $x; do echo $w; done'
  [[ $(zsh -fc "$(remote)") == $'a\nb' ]] || fail "words were not split like bash does"
fi
echo PASS
