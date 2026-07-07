#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

WALLET=preview-submitter
ADDR=mn_addr_preview1wxfmt2zgly0rm7daaspnt8ajv7p4d6j8yuuskz2a5f3cjvqpsxtq2jqy7q
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"

echo "Fund this Preview address (5000 NIGHT):"
echo "  https://faucet.preview.midnight.network/"
echo "  $ADDR"
echo ""

docker compose up -d --wait proof-server 2>&1 | tail -2

node node_modules/midnight-wallet-cli/dist/wallet.js config set network preview >/dev/null

echo "Waiting for faucet funds (up to 30 min)..."
for i in $(seq 1 60); do
  if node node_modules/midnight-wallet-cli/dist/wallet.js balance --network preview --wallet "$WALLET" --json 2>/dev/null | grep -q '"night"'; then
    if node node_modules/midnight-wallet-cli/dist/wallet.js balance --network preview --wallet "$WALLET" --json 2>/dev/null | grep -qv '"night":"0"'; then
      echo "Funds detected."
      break
    fi
  fi
  echo "  attempt $i/60 — no balance yet, retry in 30s..."
  sleep 30
done

echo "==> DUST register (Preview)..."
node node_modules/midnight-wallet-cli/dist/wallet.js dust register --network preview --wallet "$WALLET" 2>&1 | tee docs/preview-dust-register.log

echo "==> Deploy (Preview)..."
node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
  --path contracts/managed/agent-payment \
  --network preview \
  --wallet "$WALLET" 2>&1 | tee docs/preview-contract-deploy.log

echo "==> Done."
