#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../fedora-vm" --source-only
fail() { echo "FAIL $*"; exit 1; }
work=$(mktemp -d)
log=$work/qmp.log
qmp() { printf '%s\n' "$@" >>"$log"; }
guest() { PATH=$work/bin:$PATH bash -c "$1"; }
mkdir "$work/bin"
cat >"$work/bin/kscreen-doctor" <<'STUB'
#!/usr/bin/env bash
[[ $1 == -j ]] || exit 1
cat <<'JSON'
{"outputs": [
  {"name": "Virtual-1", "connected": true, "enabled": true, "pos": {"x": 0, "y": 0}, "scale": 1, "size": {"width": 1920, "height": 1080}},
  {"name": "Virtual-2", "connected": true, "enabled": true, "pos": {"x": 1920, "y": 0}, "scale": 1, "size": {"width": 1920, "height": 1080}},
  {"name": "Virtual-3", "connected": true, "enabled": true, "pos": {"x": 3840, "y": 0}, "scale": 2, "size": {"width": 3840, "height": 2160}},
  {"name": "Virtual-4", "connected": true, "enabled": false, "pos": {"x": 7680, "y": 0}, "scale": 1, "size": {"width": 1920, "height": 1080}},
  {"name": "Virtual-5", "connected": false, "enabled": true, "pos": {"x": 9600, "y": 0}, "scale": 1, "size": {"width": 1920, "height": 1080}}
]}
JSON
STUB
chmod +x "$work/bin/kscreen-doctor"
events() { jq -c '.arguments.events[]' "$log"; }
reset_log() { : >"$log"; }

reset_log
cmd_key tap ret
[[ $(events) == $'{"type":"key","data":{"down":true,"key":{"type":"qcode","data":"ret"}}}\n{"type":"key","data":{"down":false,"key":{"type":"qcode","data":"ret"}}}' ]] || fail "tap ret: $(events)"

reset_log
cmd_key down alt
cmd_key tap tab
[[ $(events | jq -s 'map(select(.data.key.data == "alt" and .data.down == false)) | length') == 0 ]] || fail "alt released by a tap of tab"
[[ $(events | jq -s 'map(.data.key.data + ":" + (.data.down | tostring)) | join(" ")' -r) == "alt:true tab:true tab:false" ]] || fail "alt then tab: $(events)"

reset_log
cmd_key tap a b
[[ $(events | jq -s 'map(.data.key.data + ":" + (.data.down | tostring)) | join(" ")' -r) == "a:true a:false b:true b:false" ]] || fail "tap of two keys: $(events)"

reset_log
cmd_key up alt
[[ $(events | jq -s 'map(.data.down) | join(" ")' -r) == false ]] || fail "up alt: $(events)"

(cmd_key sideways ret) 2>/dev/null && fail "unknown key action accepted"
(cmd_key tap) 2>/dev/null && fail "key without a code accepted"

[[ $(output_extent) == "5760 1080" ]] || fail "extent: $(output_extent)"

reset_log
cmd_pointer 100 50
[[ $(events | jq -s 'map(.data.axis + "=" + (.data.value | tostring)) | join(" ")' -r) == "x=569 y=1518" ]] || fail "pointer 100 50: $(events)"

reset_log
cmd_pointer 4000 700 click
[[ $(events | jq -s 'map(.type + ":" + ((.data.axis // .data.button) | tostring) + ":" + ((.data.value // .data.down) | tostring)) | join(" ")' -r) == "abs:x:22756 abs:y:21239 btn:left:true btn:left:false" ]] || fail "pointer click: $(events)"

(cmd_pointer 5760 0) 2>/dev/null && fail "pointer outside the workspace accepted"
(cmd_pointer 10 20 drag) 2>/dev/null && fail "unknown pointer option accepted"

for extent in 5760 1920 1080; do
  for ((pixel = 0; pixel < extent; pixel++)); do
    value=$(tablet_value "$pixel" "$extent")
    ((value < TABLET_STEPS)) || fail "pixel $pixel of $extent exceeds the tablet range"
    ((value * extent / TABLET_STEPS == pixel && value * extent * 2 / TABLET_STEPS < pixel * 2 + 1)) || fail "pixel $pixel of $extent does not round-trip from $value"
  done
done
echo PASS
