#!/bin/bash
# omarchy:summary=Enable ATK peripherals (keyboard, mouse, 8K dongle) for WebHID/hub.atk.pro
# omarchy:requires-sudo=true

set -euo pipefail

RULE_SRC="$(cd "$(dirname "$0")" && pwd)/rules/71-atk-hidraw.rules"
POLICY_SRC="$(cd "$(dirname "$0")" && pwd)/policies/atk-webhid.json"
RULE_DST=/etc/udev/rules.d/71-atk-hidraw.rules
CHROME_DST=/etc/opt/chrome/policies/managed/atk-webhid.json
CHROMIUM_DST=/etc/chromium/policies/managed/atk-webhid.json

NO_POLICY=0
UNINSTALL=0
for arg in "$@"; do
  case "$arg" in
    --no-policy) NO_POLICY=1 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help)
      echo "usage: install.sh [--no-policy] [--uninstall]"
      exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

if [[ ! -e /sys/class/hidraw ]]; then
  echo "no hidraw subsystem on this kernel; nothing to do" >&2
  exit 1
fi

STAGE="$(mktemp -d)"
cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT

if (( UNINSTALL )); then
  cat > "$STAGE/uninstall.sh" <<EOF
#!/bin/sh
rm -f "$RULE_DST" "$CHROME_DST" "$CHROMIUM_DST"
udevadm control --reload-rules
udevadm trigger --action=change --subsystem-match=hidraw
EOF
  chmod +x "$STAGE/uninstall.sh"
  pkexec "$STAGE/uninstall.sh"
  echo "atk-linux-setup removed (replug devices to drop leftover ACLs)"
  exit 0
fi

# 1. udev rule: readable hidraw nodes for the logged-in seat user
install -D -m 0644 "$RULE_SRC" "$STAGE/atk-rule.tmp"

# 2. WebHID policy for Chrome and Chromium (skippable with --no-policy)
if (( NO_POLICY )); then
  echo "policy skipped (--no-policy): you will need to click 'Add Device' and"
  echo "pick each device once in the hub's WebHID chooser"
  cat > "$STAGE/install.sh" <<EOF
#!/bin/sh
install -D -m 0644 "$STAGE/atk-rule.tmp" "$RULE_DST"
udevadm control --reload-rules
udevadm trigger --action=change --subsystem-match=hidraw
EOF
else
  install -D -m 0644 "$POLICY_SRC" "$STAGE/atk-policy.tmp"
  cat > "$STAGE/install.sh" <<EOF
#!/bin/sh
install -D -m 0644 "$STAGE/atk-rule.tmp" "$RULE_DST"
install -D -m 0644 "$STAGE/atk-policy.tmp" "$CHROME_DST"
install -D -m 0644 "$STAGE/atk-policy.tmp" "$CHROMIUM_DST"
udevadm control --reload-rules
udevadm trigger --action=change --subsystem-match=hidraw
EOF
fi
chmod +x "$STAGE/install.sh"
pkexec "$STAGE/install.sh"

# 2b. Omarchy shell plugin (optional, only if the shell is present)
INVOKER_HOME="$(getent passwd "${SUDO_USER:-$USER}" 2>/dev/null | cut -d: -f6)"
INVOKER_HOME="${INVOKER_HOME:-$HOME}"
OMARCHY_PLUGIN_DIR="${XDG_CONFIG_HOME:-$INVOKER_HOME/.config}/omarchy/plugins"
if [[ -d "${XDG_CONFIG_HOME:-$INVOKER_HOME/.config}/omarchy" ]]; then
  mkdir -p "$OMARCHY_PLUGIN_DIR" "$INVOKER_HOME/.local/bin"
  cp -r "$(dirname "$0")/omarchy-plugin/jacob.atk-hub" "$OMARCHY_PLUGIN_DIR/"
  chown -R "${SUDO_USER:-$USER}" "$OMARCHY_PLUGIN_DIR" "$INVOKER_HOME/.local/bin"
  ln -sf "$OMARCHY_PLUGIN_DIR/jacob.atk-hub/atk-hub-probe" "$INVOKER_HOME/.local/bin/atk-hub-probe"
fi

# 3. report what the kernel sees, so unknown PIDs are visible
echo
echo "installed:"
echo "  $RULE_DST"
if (( ! NO_POLICY )); then
  echo "  $CHROME_DST"
  echo "  $CHROMIUM_DST"
fi
echo
echo "ATK devices found (add any missing PID to the policy):"
lsusb -d 373b: 2>/dev/null || echo "  (none connected right now)"
echo
echo "restart your Chromium-based browser, then open https://hub.atk.pro/"
