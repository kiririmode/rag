#!/bin/bash
#
# Claude Code のインストールとプラグイン設定
#

set -euo pipefail

sudo mkdir -p "$HOME/.claude"
sudo chown -R "vscode:vscode" "$HOME/.claude"

# Claude Code のインストール
if ! command -v claude &> /dev/null; then
    echo "Installing Claude Code..."
    curl -fsSL https://claude.ai/install.sh | bash
fi

echo "Claude Code setup complete!"
