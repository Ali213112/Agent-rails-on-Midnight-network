#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"

echo "==> Proof server..."
docker compose up -d --wait proof-server 2>&1 | tail -3

echo "==> DUST register (Preprod, wallet: submitter)..."
node node_modules/midnight-wallet-cli/dist/wallet.js dust register \
  --network preprod --wallet submitter 2>&1 | tee docs/dust-register.log

echo "==> Deploy contract..."
node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
  --path contracts/managed/agent-payment \
  --network preprod --wallet submitter 2>&1 | tee docs/contract-deploy.log

echo "==> Done."
