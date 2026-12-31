#!/usr/bin/env bash
# Needed only because this script is hosted outside the ProxmoxVE repo:
# tells the engine where to fetch install/openfable-install.sh from.
_CS_DEFAULT_URL="https://raw.githubusercontent.com/dolcetheleche/proxmox-scripts/main"

_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: dolcetheleche
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://github.com/fableworld/openfable

APP="OpenFable"
var_tags="${var_tags:-pwa;nfc;audio}"
var_cpu="${var_cpu:-1}"
var_ram="${var_ram:-2048}"
var_disk="${var_disk:-6}"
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

  if [[ ! -d /opt/openfable/.git ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  local_rev=$(git -C /opt/openfable rev-parse HEAD)
  remote_rev=$(git -C /opt/openfable ls-remote origin HEAD | cut -f1)

  if [[ "$local_rev" == "$remote_rev" ]]; then
    msg_ok "No update available for ${APP}"
    exit
  fi

  NODE_VERSION="22" setup_nodejs

  msg_info "Stopping Service"
  systemctl stop openfable
  msg_ok "Stopped Service"

  msg_info "Updating ${APP}"
  cd /opt/openfable
  $STD npm ci
  # Switch the SvelteKit adapter to adapter-node so the build produces a Node server
  sed -i "s#@sveltejs/adapter-auto#@sveltejs/adapter-node#g" svelte.config.js
  $STD npm install -D @sveltejs/adapter-node
  $STD npm run build
  if [[ ! -f /opt/openfable/build/index.js ]]; then
    msg_error "Build output is not a Node server. Check svelte.config.js."
    exit 1
  fi
  msg_ok "Updated ${APP}"

  msg_info "Starting Service"
  systemctl start openfable
  msg_ok "Started Service"
  msg_ok "Updated successfully!"
  exit
}

start
build_container
description

msg_ok "Completed successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}http://${IP}:3000${CL}"
echo -e "${INFO}${YW}For NFC and offline mode, serve it over HTTPS (for example through your Cloudflare Tunnel).${CL}"