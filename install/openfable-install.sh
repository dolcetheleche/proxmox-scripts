#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: dolcetheleche
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://github.com/fableworld/openfable

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Building OpenFable"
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
msg_ok "Built OpenFable"

NODE_VERSION="22" setup_nodejs

OPENFABLE_REPO="${OPENFABLE_REPO:-https://github.com/fableworld/openfable.git}"
msg_info "Fetching OpenFable"
$STD git clone --depth 1 "$OPENFABLE_REPO" /opt/openfable
msg_ok "Fetched OpenFable"

msg_info "Building OpenFable"
cd /opt/openfable
$STD npm ci
$STD npm run build
if [[ ! -f /opt/openfable/build/index.js ]]; then
  msg_error "Build output is not a Node server (expected @sveltejs/adapter-node)."
  exit 1
fi
msg_ok "Built OpenFable"

msg_info "Creating Service"
cat <<EOF >/etc/systemd/system/openfable.service
[Unit]
Description=OpenFable
After=network.target

[Service]
Type=simple
Restart=always
WorkingDirectory=/opt/openfable
Environment=NODE_ENV=production
Environment=HOST=0.0.0.0
Environment=PORT=3000
ExecStart=$(command -v node) /opt/openfable/build

[Install]
WantedBy=multi-user.target
EOF
systemctl enable -q --now openfable
msg_ok "Created Service"

motd_ssh
customize
cleanup_lxc