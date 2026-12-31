#!/usr/bin/env bash
# Needed only because this script is hosted outside the ProxmoxVE repo:
# tells the engine where to fetch install/openfable-install.sh from.
_CS_DEFAULT_URL="https://raw.githubusercontent.com/dolcetheleche/proxmox-scripts/main"

_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: dolcetheleche
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://github.com/dolcetheleche/openfableplus

APP="OpenFable"
var_tags="${var_tags:-pwa;nfc;audio}"
var_cpu="${var_cpu:-1}"
var_ram="${var_ram:-2048}"
var_disk="${var_disk:-4}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -d /opt/openfable ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  if check_for_gh_branch "openfable" "dolcetheleche/openfableplus" "main"; then
    NODE_VERSION="22" setup_nodejs

    msg_info "Stopping Service"
    systemctl stop openfable
    msg_ok "Stopped Service"

    CLEAN_INSTALL=1 fetch_and_deploy_gh_branch "openfable" "dolcetheleche/openfableplus" "main"

    msg_info "Building ${APP}"
    cd /opt/openfable
    $STD npm ci
    NODE_OPTIONS="--max-old-space-size=1024" $STD npm run build
    $STD npm prune --omit=dev
    msg_ok "Built ${APP}"

    msg_info "Starting Service"
    systemctl start openfable
    msg_ok "Started Service"
    msg_ok "Updated successfully!"
  fi
  exit
}

# OpenFable's own settings. Asked here on the host, because inside the container
# the framework runs installers unattended. Skipped with mode=..., and for any
# value that is already set.
function openfable_settings() {
  local url="https://raw.githubusercontent.com/dolcetheleche/openfableplus/main/static/registry.json"
  local port="3000" error=""
  local ui=(whiptail --backtitle "Proxmox VE Helper Scripts" --title "OpenFable Settings")

  if [[ -z "${mode:-}" && -t 0 ]]; then
    if [[ -z "${var_openfable_registry:-}" ]]; then
      local choice
      choice=$("${ui[@]}" --notags --cancel-button "Exit Script" --menu \
        "\nWhich figure list should the app load on first start?\nYou can add more later in the app's settings." 13 70 2 \
        "default" "FABA figures (openfableplus)" \
        "other" "Another registry address" \
        3>&1 1>&2 2>&3) || exit_script
      [[ "$choice" == "other" ]] && url="https://"
      while [[ "$choice" == "other" ]]; do
        url=$("${ui[@]}" --cancel-button "Exit Script" --inputbox \
          "\n${error}Address of the registry (a .json file):" 11 78 "${url}" \
          3>&1 1>&2 2>&3) || exit_script
        if [[ ! "$url" =~ ^https?://[^[:space:]\"\'\\]+$ ]]; then
          error="That is not a valid http(s) address.\n"
        elif [[ "$(curl -fsSL -m 15 "$url" 2>/dev/null)" == *'"characters"'* ]]; then
          break
        elif "${ui[@]}" --defaultno --yesno "\nNo registry was found at:\n${url}\n\nUse it anyway?" 12 78; then
          break
        else
          error=""
        fi
      done
    fi

    if [[ -z "${var_openfable_port:-}" ]]; then
      error=""
      while true; do
        port=$("${ui[@]}" --cancel-button "Exit Script" --inputbox \
          "\n${error}Port for the web page (1024-65535):" 10 60 "$port" \
          3>&1 1>&2 2>&3) || exit_script
        [[ "$port" =~ ^[1-9][0-9]{3,4}$ ]] && ((port >= 1024 && port <= 65535)) && break
        error="Use a number from 1024 to 65535.\n"
      done
    fi
  fi

  # Exported, so the installer in the container gets them too.
  export var_openfable_registry="${var_openfable_registry:-$url}"
  export var_openfable_port="${var_openfable_port:-$port}"
}

start
openfable_settings
build_container
description

msg_ok "Completed successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}http://${IP}:${var_openfable_port}${CL}"
echo -e "${INFO}${YW}Writing NFC tags needs HTTPS: put a reverse proxy or tunnel in front of this address.${CL}"
