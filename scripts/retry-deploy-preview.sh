#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

WALLET=preview-submitter
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"
LOG=docs/preview-contract-deploy.log

docker compose up -d --wait proof-server >/dev/null 2>&1 || true
node node_modules/midnight-wallet-cli/dist/wallet.js config set network preview >/dev/null

for attempt in $(seq 1 15); do
  echo "==> Preview deploy attempt $attempt/15 ($(date -Iseconds))" | tee -a "$LOG"
  if node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
    --path contracts/managed/agent-payment \
    --network preview \
    --wallet "$WALLET" 2>&1 | tee -a "$LOG"; then
    if grep -qE 'mn_contract|contractAddress|Contract address|Contract deployed' "$LOG" 2>/dev/null; then
      echo "==> Deploy succeeded on attempt $attempt" | tee -a "$LOG"
      exit 0
    fi
  fi
  if tail -5 "$LOG" | grep -q 'Wallet sync timed out'; then
    echo "==> Sync timeout; cache advanced — retrying in 15s..." | tee -a "$LOG"
  elif tail -5 "$LOG" | grep -q 'Transaction submission error'; then
    echo "==> Submission error — retrying in 30s..." | tee -a "$LOG"
    sleep 30
    continue
  fi
  sleep 15
done

echo "==> Deploy failed after 15 attempts" | tee -a "$LOG"
exit 1
