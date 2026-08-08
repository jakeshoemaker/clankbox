#!/usr/bin/env bash
set -euo pipefail

# Idempotent host setup for the clankbox NUC (Ubuntu Server 24.04 LTS).
# Run as your normal user: ./setup.sh — re-running is always safe.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> apt packages"
sudo apt-get update
sudo apt-get install -y docker.io docker-compose-v2 tmux git curl jq

echo "==> docker log rotation"
# Unbounded container logs filling the disk is the most common way a homelab
# docker host dies. Set rotation before anything else runs.
sudo mkdir -p /etc/docker
if ! sudo cmp -s "$REPO_DIR/docker/daemon.json" /etc/docker/daemon.json; then
  sudo cp "$REPO_DIR/docker/daemon.json" /etc/docker/daemon.json
  sudo systemctl restart docker
fi
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"

echo "==> tailscale"
if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh
fi

echo "==> box helper on PATH"
chmod +x "$REPO_DIR/bin/box"
mkdir -p "$HOME/.local/bin"
ln -sf "$REPO_DIR/bin/box" "$HOME/.local/bin/box"

cat <<'EOF'

Done. Manual steps remaining:
  1. sudo tailscale up --ssh
     Then tag this node tag:server in the Tailscale admin console —
     tagged nodes never expire; untagged ones need re-auth every ~180d
     and will pick the worst possible moment to do it.
  2. cp secrets/example.env secrets/default.env  and fill in your keys.
  3. Log out and back in (docker group), then:  box build
EOF
