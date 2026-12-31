#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: dolcetheleche
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://github.com/dolcetheleche/openfableplus

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

NODE_VERSION="22" setup_nodejs
fetch_and_deploy_gh_branch "openfable" "dolcetheleche/openfableplus" "main"

msg_info "Building OpenFable"
cd /opt/openfable
$STD npm ci
NODE_OPTIONS="--max-old-space-size=1024" $STD npm run build
$STD npm prune --omit=dev
msg_ok "Built OpenFable"

msg_info "Creating Service"
useradd --system --no-create-home --shell /usr/sbin/nologin openfable
# Kept outside /opt/openfable so updates never touch it.
cat <<EOF >/etc/default/openfable
NODE_ENV=production
HOST=0.0.0.0
PORT=${var_openfable_port:-3000}
# Loaded the first time a browser opens the app.
PUBLIC_DEFAULT_REGISTRY_URL=${var_openfable_registry:-https://raw.githubusercontent.com/dolcetheleche/openfableplus/main/static/registry.json}
EOF
cat <<EOF >/etc/systemd/system/openfable.service
[Unit]
Description=OpenFable
After=network.target

[Service]
Type=simple
User=openfable
WorkingDirectory=/opt/openfable
EnvironmentFile=/etc/default/openfable
ExecStart=/usr/bin/node /opt/openfable/build
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
systemctl enable -q --now openfable
msg_ok "Created Service"

motd_ssh
customize
cleanup_lxc
