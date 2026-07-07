#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"
LOG=docs/contract-deploy.log

docker compose up -d --wait proof-server >/dev/null 2>&1 || true

for attempt in $(seq 1 20); do
  echo "==> Deploy attempt $attempt/20 ($(date -Iseconds))" | tee -a "$LOG"
  if node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
    --path contracts/managed/agent-payment \
    --network preprod \
    --wallet submitter 2>&1 | tee -a "$LOG"; then
    if grep -qE 'mn_contract|contractAddress|Contract address' "$LOG" 2>/dev/null; then
      echo "==> Deploy succeeded on attempt $attempt" | tee -a "$LOG"
      exit 0
    fi
  fi
  if grep -q 'Wallet sync timed out' "$LOG" | tail -1; then
    echo "==> Sync timeout; cache advanced — retrying in 15s..." | tee -a "$LOG"
  elif grep -q 'Transaction submission error' "$LOG"; then
    echo "==> Submission error — retrying in 30s..." | tee -a "$LOG"
    sleep 30
    continue
  fi
  sleep 15
done

echo "==> Deploy failed after 20 attempts" | tee -a "$LOG"
exit 1
