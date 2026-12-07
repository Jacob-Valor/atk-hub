# ATK Linux Setup

Make ATK gaming peripherals (keyboard + mouse + 8K dongle) fully manageable from
Linux — including `hub.atk.pro` configuration and firmware updates in Chromium
browsers.

Tested on Omarchy (Arch, kernel 7.3.6-11-omarchy) with:

| Device | USB ID | Role |
|---|---|---|
| ATK 68 RX keyboard | `373b:11c0` (boot mode: `373b:2177`, `373b:2178`) | wired hall-effect keyboard |
| ATK Mouse 8K Dongle | `373b:101b` | receiver for ATK A9 Ultra (`373b:1119` wired) |
| ATK A9 Ultra | `373b:1119` | hall-effect mouse |

Other ATK/VXE receivers (e.g. `373b:111a`, `373b:1216`) should work with the same
vendor-wide rules; add your PID to `policies/atk-webhid.json` if the browser
grant is used instead of the policy.

## Why it is needed

1. `/dev/hidraw*` is `root:root 0600` by default, so Chromium's WebHID cannot
   open the vendor interfaces — the hub shows "Sleep" or nothing at all.
2. Even with readable nodes, Chromium asks for a per-origin WebHID grant via its
   native picker, and re-prompts **mid-update** when the keyboard re-enumerates
   into its bootloader PID — which is exactly what stalls firmware updates
   ("Update interrupted" / step 2 "Connect upgrade device").

The fix is two policy files plus one udev rule. No daemon, no script running in
the background, no drivers installed.

## Install

```bash
git clone https://github.com/Jacob-Valor/atk-linux-setup.git
cd atk-linux-setup
sudo ./install.sh
```

Then restart your Chromium-based browser once (policies are read at startup) and
open <https://hub.atk.pro/> — devices appear with no chooser prompts.

If you prefer browser-level prompts instead of the policy, pass `--no-policy`
(see below); you then click "Add Device" and pick each device once per browser
profile.

```text
usage: install.sh [--no-policy] [--uninstall]
```

`--no-policy` installs only the udev rule; you then click "Add Device" in the hub
and pick the devices once per browser profile.

## What it installs

| File | Purpose |
|---|---|
| `/etc/udev/rules.d/71-atk-hidraw.rules` | `MODE=0660` + `TAG+=uaccess` for every `373b` hidraw node, so the logged-in seat user can open them. The `71-` prefix is deliberate: `uaccess` ACLs are applied by `73-seat-late.rules`, so a `99-` rule sets the tag too late and grants nothing. |
| `/etc/opt/chrome/policies/managed/atk-webhid.json` | `WebHidAllowDevicesForUrls` for Chrome: whitelists the known ATK PIDs for ATK's hub origins only. Includes bootloader PIDs so a firmware update never stalls waiting for a second grant. |
| `/etc/chromium/policies/managed/atk-webhid.json` | Same policy for Chromium. |

### Policy PIDs

`101b` (mouse dongle), `1119` (A9 Ultra wired), `11c0` (ATK 68 RX),
`2177`/`2178` (ATK 68 RX bootloader). Add your model's PID if you use another
ATK device — `lsusb | grep -i atk` to find it.

### Chromium notice

Chrome/Chromium will show a *"Your browser is managed by your organization"*
notice. That is normal for policy files; remove the policy files if you dislike
it.

## Uninstall

```bash
sudo ./install.sh --uninstall
```

removes all three files and reloads udev.

## Verification

```bash
# 1. rule applied + ACL set for the active user
udevadm info /dev/hidraw1 | grep TAGS   # expect TAGS=:seat:uaccess:
getfacl /dev/hidraw1 | grep $USER       # expect user:<you>:rw-

# 2. browser grants (needs the policy + browser restart)
chromium/Chrome: visit hub.atk.pro, DevTools console:
  (await navigator.hid.getDevices()).map(d => d.productName)

# 3. firmware rows in the hub
#    keyboard: Other settings -> "Keyboard Firmware Version / Latest Version"
#    mouse:    Other settings -> "Firmware Version / Latest Version"
```

## Omarchy shell plugin

`omarchy-plugin/jacob.atk-hub/` is an [Omarchy](https://omarchy.org) bar widget:
shows keyboard/mouse status on the bar, opens a popup with the detected devices,
and launches `hub.atk.pro` on right-click.

Install it with the same `install.sh` (it copies the plugin into
`~/.config/omarchy/plugins/`), or by hand:

```bash
mkdir -p ~/.config/omarchy/plugins
cp -r omarchy-plugin/jacob.atk-hub ~/.config/omarchy/plugins/
```

The widget's status probe needs the hidraw ACLs from the udev rule; without them
the widget stays hidden.

## Updating firmware

1. Open <https://hub.atk.pro/> (Chromium-based browser).
2. Keep the mouse awake (move it) while the page loads; the dongle reports the
   mouse offline while it sleeps, and the hub then hides the device.
3. Device card → **Other settings** → firmware row → update.
4. The keyboard re-enumerates as `ATK68 RX Upgrade` (`373b:2177`) during the
   flash; the policy whitelist covers it, so the update cannot stall at
   step 2 "Connect upgrade device".

Firmware updates are always at your own risk — do not unplug during the flash.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Hub shows keyboard as "Sleep" | hidraw ACL missing — re-run `sudo ./install.sh` and re-check `getfacl`. |
| Mouse card missing | Mouse asleep — move/click it, then reload the page. |
| "Failed to open the device" in `chrome://device-log` | udev rule not reloaded — `sudo udevadm control --reload-rules && sudo udevadm trigger --action=change --subsystem-match=hidraw`. |
| Device not granted | Your PID is not in the policy — add it, restart the browser. |
| Wrong language in the hub | Settings icon (top right) → English. |

## Related work

- [atk-hub-linux](https://github.com/GuilhermeDosSantosSantana/atk-hub-linux) —
  chooser-only bridge for `373b:1216` (no bootloader PIDs, no policy).
- [CachyOS thread](https://www.reddit.com/r/cachyos/comments/1vzpu7w/) —
  manual `setfacl` workaround (session-only; lost on replug).
- [hrtz PROTOCOL.md](https://github.com/azaek/hrtz/blob/main/docs/PROTOCOL.md) —
  CompX mouse protocol reference used to read the dongle's firmware version.

## License

MIT. No ATK binaries are redistributed; the policy files only name USB IDs.
