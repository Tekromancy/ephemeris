#!/usr/bin/env bash
set -euo pipefail

PLUGIN_ID="${1:-com.tekromancy.ephemeris}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable --now ephemeris-sync.timer ephemeris-rotate.timer 2>/dev/null || true
fi

if [[ -x "${HOME}/.local/bin/ephemeris" ]]; then
  "${HOME}/.local/bin/ephemeris" merge-menu --remove 2>/dev/null || true
fi

if [[ -f "${CONFIG_HOME}/hypr/bindings.lua" ]]; then
  sed -i '/^-- BEGIN EPHEMERIS$/,/^-- END EPHEMERIS$/d' "${CONFIG_HOME}/hypr/bindings.lua"
fi

if command -v omarchy >/dev/null 2>&1; then
  omarchy plugin disable "${PLUGIN_ID}" 2>/dev/null || true
fi

rm -rf "${CONFIG_HOME}/omarchy/plugins/${PLUGIN_ID}"        "${STATE_HOME}/omarchy/ephemeris"
rm -f "${CONFIG_HOME}/systemd/user/ephemeris-sync.service"       "${CONFIG_HOME}/systemd/user/ephemeris-sync.timer"       "${CONFIG_HOME}/systemd/user/ephemeris-rotate.service"       "${CONFIG_HOME}/systemd/user/ephemeris-rotate.timer"       "${CONFIG_HOME}/omarchy/hooks/theme-set-ephemeris"       "${HOME}/.local/bin/ephemeris"

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload || true
fi

echo "Removed Ephemeris plugin, CLI, menu items, keybindings, and timers."
