#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

WALLET="${1:-preview-deployer}"
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"

echo "==> Proof server..."
docker compose up -d --wait proof-server 2>&1 | tail -3

echo "==> Wallet: $WALLET on Preview"
node node_modules/midnight-wallet-cli/dist/wallet.js config set network preview
node node_modules/midnight-wallet-cli/dist/wallet.js wallet info "$WALLET" 2>&1 | tee docs/preview-wallet-info.txt || true

echo "==> Balance check..."
if ! node node_modules/midnight-wallet-cli/dist/wallet.js balance --network preview --wallet "$WALLET" 2>&1 | tee docs/preview-balance.log; then
  echo "Balance sync may still be running or wallet unfunded."
fi

echo "==> DUST register..."
node node_modules/midnight-wallet-cli/dist/wallet.js dust register --network preview --wallet "$WALLET" 2>&1 | tee docs/preview-dust-register.log

echo "==> Deploy contract..."
node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
  --path contracts/managed/agent-payment \
  --network preview \
  --wallet "$WALLET" 2>&1 | tee docs/preview-contract-deploy.log

echo "==> Done. Contract address should be in docs/preview-contract-deploy.log"
