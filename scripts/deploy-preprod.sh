#!/usr/bin/env bash
# Deploy agent-payment contract to Preprod using midnight-wallet-cli.
# Run from WSL in the project root.

set -euo pipefail

cd "$(dirname "$0")/.."

echo "==> Starting proof server..."
docker compose up -d --wait proof-server

echo "==> Compiling contract..."
npm run compile

echo "==> Checking wallet balance (first preprod sync can take several minutes)..."
node node_modules/midnight-wallet-cli/dist/wallet.js balance --network preprod

echo "==> Registering DUST for fees..."
node node_modules/midnight-wallet-cli/dist/wallet.js dust register --network preprod

echo "==> Deploying to Preprod..."
node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
  --path contracts/managed/agent-payment \
  --network preprod \
  --wallet deployer

echo "==> Done. Save the contract address above for your submission screenshot."
