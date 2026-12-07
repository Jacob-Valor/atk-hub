# Chromium policy path

Chrome reads managed policies from `/etc/opt/chrome/policies/managed/`.
Chromium reads them from `/etc/chromium/policies/managed/`.

`install.sh` copies `atk-webhid.json` to both. If you use another
Chromium-based browser (Brave, Vivaldi, Edge), copy it to that browser's
`policies/managed` directory:

| Browser | Path |
|---|---|
| Brave | `/etc/brave/policies/managed/` |
| Vivaldi | `/etc/vivaldi/policies/managed/` |
| Edge | `/etc/opt/edge/policies/managed/` |
