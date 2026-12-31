#!/usr/bin/env bash
# Consent-respecting installer for Tekromancy/ephemeris (theme + Quickshell plugin + integrations)
set -euo pipefail

YES=0
WITH_ROTATION=0
ADAPT_COLORS=0
PLUGIN_ID="com.tekromancy.ephemeris"

for arg in "$@"; do
  case "$arg" in
    -y|--yes)        YES=1 ;;
    --with-rotation) WITH_ROTATION=1 ;;
    --adapt-colors)  ADAPT_COLORS=1 ;;
    --plugin-id=*)   PLUGIN_ID="${arg#*=}" ;;
    -h|--help)
      cat <<'EOF'
Usage: ./install.sh [--yes] [--with-rotation] [--adapt-colors] [--plugin-id=ID]

Installs the Ephemeris theme, `ephemeris` CLI, Quickshell bar widget plugin,
and optionally wires Hyprland keybindings (`bindings.lua`), Super+Space menu
entries (`omarchy-menu.jsonc`), and `systemd --user` sync timers.
EOF
      exit 0
      ;;
  esac
done

ask_yn() {
  local prompt="$1"
  if [[ "${YES}" -eq 1 ]]; then
    return 0
  fi
  read -r -p "${prompt} [Y/n] " reply </dev/tty || reply="y"
  [[ -z "${reply}" || "${reply}" =~ ^[Yy] ]]
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="${HOME}/.local/bin"
CONF_PATH="${CONFIG_HOME}/omarchy/ephemeris.toml"
THEME_DEST="${CONFIG_HOME}/omarchy/themes/ephemeris"
BG_OVERLAY="${CONFIG_HOME}/omarchy/backgrounds/ephemeris"
PLUGIN_DEST="${CONFIG_HOME}/omarchy/plugins/${PLUGIN_ID}"

mkdir -p "${BIN_DIR}" "${CONFIG_HOME}/omarchy" "${BG_OVERLAY}"

# 1. Install theme files if not already managed by `omarchy theme install`
if [[ ! -d "${THEME_DEST}/.git" ]]; then
  mkdir -p "${THEME_DEST}/backgrounds"
  cp -f "${SCRIPT_DIR}/colors.toml" "${THEME_DEST}/colors.toml"
  cp -f "${SCRIPT_DIR}/colors.toml" "${THEME_DEST}/colors.default.toml"
  cp -f "${SCRIPT_DIR}/preview.png" "${THEME_DEST}/preview.png"
  cp -f "${SCRIPT_DIR}/backgrounds/"*.webp "${THEME_DEST}/backgrounds/"
  echo "==> Installed Ephemeris theme at ${THEME_DEST}"
fi

# 2. Install CLI & config
cp -f "${SCRIPT_DIR}/bin/ephemeris" "${BIN_DIR}/ephemeris"
chmod +x "${BIN_DIR}/ephemeris"

if [[ ! -f "${CONF_PATH}" ]]; then
  cp -f "${SCRIPT_DIR}/config/ephemeris.toml" "${CONF_PATH}"
  if [[ "${ADAPT_COLORS}" -eq 1 ]]; then
    sed -i 's/^adapt_colors = false/adapt_colors = "aether"/' "${CONF_PATH}"
  fi
  echo "==> Created ${CONF_PATH}"
fi

# 3. Install Quickshell bar-widget plugin
if [[ "${SCRIPT_DIR}" != "${PLUGIN_DEST}" && ! -d "${PLUGIN_DEST}/.git" ]]; then
  mkdir -p "${PLUGIN_DEST}/bin"
  cp -f "${SCRIPT_DIR}/manifest.json" "${PLUGIN_DEST}/manifest.json"
  if [[ "${PLUGIN_ID}" != "com.tekromancy.ephemeris" ]]; then
    sed -i "s/"com.tekromancy.ephemeris"/"${PLUGIN_ID}"/g" "${PLUGIN_DEST}/manifest.json"
  fi
  cp -f "${SCRIPT_DIR}/BarWidget.qml" "${PLUGIN_DEST}/BarWidget.qml"
  cp -f "${SCRIPT_DIR}/Panel.qml" "${PLUGIN_DEST}/Panel.qml"
  cp -f "${SCRIPT_DIR}/preview.png" "${PLUGIN_DEST}/preview.png"
  cp -f "${SCRIPT_DIR}/bin/ephemeris" "${PLUGIN_DEST}/bin/ephemeris"
  chmod +x "${PLUGIN_DEST}/bin/ephemeris"
  if command -v omarchy-shell >/dev/null 2>&1; then
    omarchy-shell shell rescanPlugins 2>/dev/null || omarchy-shell -q shell rescanPlugins 2>/dev/null || true
  fi
  if command -v omarchy >/dev/null 2>&1; then
    omarchy bar put "${PLUGIN_ID}" --section centerEnd 2>/dev/null || omarchy plugin enable "${PLUGIN_ID}" 2>/dev/null || true
  fi
  echo "==> Installed Quickshell bar widget at ${PLUGIN_DEST}"
fi

# 4. Optional dotfile & timer integrations (with explicit consent)
if ask_yn "Add Ephemeris hotkeys (Super+Alt+E/I/O, Super+Ctrl+Alt+W) to ~/.config/hypr/bindings.lua?"; then
  mkdir -p "${CONFIG_HOME}/hypr"
  BIND_LUA="${CONFIG_HOME}/hypr/bindings.lua"
  touch "${BIND_LUA}"
  sed -i '/^-- BEGIN EPHEMERIS$/,/^-- END EPHEMERIS$/d' "${BIND_LUA}"
  cat "${SCRIPT_DIR}/integrations/hypr/bindings.lua" >> "${BIND_LUA}"
  if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
  fi
  echo "==> Updated ${BIND_LUA}"
fi

if ask_yn "Add Style > Ephemeris submenu to the Omarchy Menu (Super + Space)?"; then
  "${BIN_DIR}/ephemeris" merge-menu --cli-path "${BIN_DIR}/ephemeris" || true
  echo "==> Updated ${CONFIG_HOME}/omarchy/extensions/omarchy-menu.jsonc"
fi

if ask_yn "Enable daily systemd --user wallpaper sync timer (and theme-set hook)?"; then
  mkdir -p "${CONFIG_HOME}/systemd/user" "${CONFIG_HOME}/omarchy/hooks"
  cp -f "${SCRIPT_DIR}/integrations/hooks/theme-set-ephemeris" "${CONFIG_HOME}/omarchy/hooks/theme-set-ephemeris"
  chmod +x "${CONFIG_HOME}/omarchy/hooks/theme-set-ephemeris"
  cp -f "${SCRIPT_DIR}/integrations/systemd/ephemeris-sync.service" "${CONFIG_HOME}/systemd/user/"
  cp -f "${SCRIPT_DIR}/integrations/systemd/ephemeris-sync.timer" "${CONFIG_HOME}/systemd/user/"
  cp -f "${SCRIPT_DIR}/integrations/systemd/ephemeris-rotate.service" "${CONFIG_HOME}/systemd/user/"
  cp -f "${SCRIPT_DIR}/integrations/systemd/ephemeris-rotate.timer" "${CONFIG_HOME}/systemd/user/"
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload || true
    systemctl --user enable --now ephemeris-sync.timer || true
    if [[ "${WITH_ROTATION}" -eq 1 ]]; then
      systemctl --user enable --now ephemeris-rotate.timer || true
    fi
  fi
  echo "==> Enabled ephemeris-sync.timer"
fi

echo "==> Running initial Picture of the Day sync..."
"${BIN_DIR}/ephemeris" sync || true

if command -v omarchy >/dev/null 2>&1; then
  if ask_yn "Activate the 'ephemeris' theme right now?"; then
    OMARCHY_THEME_WAIT=1 omarchy theme set ephemeris || true
    FIRST_BG="$(find "${BG_OVERLAY}" -maxdepth 1 -type f | sort | head -n 1 || true)"
    if [[ -n "${FIRST_BG}" ]]; then
      omarchy theme bg set "${FIRST_BG}" || true
    fi
  fi
fi

echo "==> Ephemeris is ready!"
