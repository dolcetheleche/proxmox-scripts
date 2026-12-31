# Proxmox scripts

Install scripts for my own apps, built on the
[community-scripts](https://github.com/community-scripts/ProxmoxVE) framework.

| App | What it is | Default size |
|---|---|---|
| [OpenFable](https://github.com/dolcetheleche/openfableplus) | Web app to browse FABA figures and write NFC tags | 1 CPU, 2 GB RAM, 4 GB disk |

## OpenFable

Run in the **Proxmox host shell** (your node > Shell):

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/dolcetheleche/proxmox-scripts/main/ct/openfable.sh)"
```

It asks a few questions, creates a Debian container, builds the app in it and
starts it:

1. **Default or Advanced Install.** Default uses DHCP. Choose Advanced to set a
   fixed address, VLAN, storage or size.
2. **Figure list** the app loads on first start.
3. **Port** of the web page.

### Without questions

Put the settings in front of the command. `mode=default` skips every menu:

```bash
mode=default var_vlan=30 var_net=192.168.30.50/24 var_gateway=192.168.30.1 \
  bash -c "$(curl -fsSL https://raw.githubusercontent.com/dolcetheleche/proxmox-scripts/main/ct/openfable.sh)"
```

| Setting | Default |
|---|---|
| `var_openfable_registry` | the registry in openfableplus |
| `var_openfable_port` | `3000` |
| `var_net`, `var_gateway`, `var_vlan` | DHCP, no VLAN |
| `var_cpu`, `var_ram`, `var_disk` | `1`, `2048` (MB), `4` (GB) |

### Afterwards

- **Update:** run `update` in the container's console. It rebuilds the app when
  `main` in openfableplus has changed.
- **Settings:** `/etc/default/openfable`, then `systemctl restart openfable`.
  Updates keep this file.
- **Logs:** `journalctl -u openfable`
- **HTTPS:** browsers only write NFC tags from HTTPS pages, so put a reverse
  proxy or tunnel in front of the web page.

## Adding an app

Each app needs two files: `ct/<name>.sh`, which runs on the host and handles
updates, and `install/<name>-install.sh`, which runs inside the new container.
Keep the `_CS_DEFAULT_URL` line from `ct/openfable.sh`, so the framework looks
for the installer in this repo.
