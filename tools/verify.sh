#!/bin/bash
# omarchy:summary=Verify ATK hidraw ACLs, udev rule and WebHID policy state
set -euo pipefail

PASS=0; FAIL=0
ok()   { echo "PASS: $1"; PASS=$((PASS+1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL+1)); }

# 1. udev rule installed
[[ -f /etc/udev/rules.d/71-atk-hidraw.rules ]] \
  && ok "udev rule installed" \
  || bad "udev rule missing (/etc/udev/rules.d/71-atk-hidraw.rules)"

# 2. hidraw nodes for vendor 373b have uaccess tag
for dev in /sys/class/hidraw/hidraw*; do
  [[ -r "$dev/device/uevent" ]] || continue
  if grep -q 'HID_ID=0003:0000373B' "$dev/device/uevent"; then
    node=$(basename "$dev")
    if udevadm info "/dev/$node" 2>/dev/null | grep -q 'uaccess'; then
      ok "$node has uaccess tag"
    else
      bad "$node missing uaccess tag — run: sudo udevadm control --reload-rules"
    fi
    # 3. ACL for the current user
    if getfacl -p "/dev/$node" 2>/dev/null | grep -q "user:$(id -un):rw"; then
      ok "$node ACL grants $(id -un)"
    else
      bad "$node ACL missing for $(id -un)"
    fi
  fi
done

# 4. policies
for p in /etc/opt/chrome/policies/managed/atk-webhid.json \
         /etc/chromium/policies/managed/atk-webhid.json; do
  if [[ -f $p ]]; then
    jq -e '.WebHidAllowDevicesForUrls[0].devices' "$p" >/dev/null 2>&1 \
      && ok "policy valid: $p" \
      || bad "policy invalid JSON: $p"
  else
    echo "SKIP: $p (policy not installed — chooser prompts stay enabled)"
  fi
done

# 5. connected ATK devices
if command -v lsusb >/dev/null; then
  out=$(lsusb -d 373b: 2>/dev/null || true)
  if [[ -n $out ]]; then
    ok "ATK devices connected:"; echo "$out" | sed 's/^/      /'
  else
    echo "SKIP: no ATK device connected right now"
  fi
fi

echo
echo "$PASS passed, $FAIL failed"
exit $((FAIL > 0))
