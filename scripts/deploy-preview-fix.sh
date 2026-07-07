#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

WALLET=preview-submitter
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"

docker compose up -d --wait proof-server 2>&1 | tail -3 || {
  echo "WARNING: Docker/proof-server not available. Start Docker Desktop (WSL integration) then re-run."
  echo "Deploy requires proof-server on http://127.0.0.1:6300"
}
node node_modules/midnight-wallet-cli/dist/wallet.js config set network preview >/dev/null

echo "==> Step 1: Register DUST (required before any tx)..."
node node_modules/midnight-wallet-cli/dist/wallet.js dust register \
  --network preview --wallet "$WALLET" 2>&1 | tee docs/preview-dust-register.log

echo "==> Step 2: Wait for DUST to be spendable..."
for i in $(seq 1 30); do
  if node node_modules/midnight-wallet-cli/dist/wallet.js dust status \
    --network preview --wallet "$WALLET" --json 2>/dev/null | grep -q '"registered":true'; then
    echo "DUST registered."
    break
  fi
  echo "  waiting ($i/30)..."
  sleep 20
done

echo "==> Step 3: Deploy contract..."
node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
  --path contracts/managed/agent-payment \
  --network preview --wallet "$WALLET" 2>&1 | tee docs/preview-contract-deploy.log

echo "==> Done."
