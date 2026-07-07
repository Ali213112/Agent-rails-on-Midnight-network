#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."

WALLET="${PREPROD_WALLET_NAME:-preprod-user}"
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"
LOG=docs/preprod-user-deploy.log

docker compose up -d --wait proof-server 2>&1 | tail -3 || true
node node_modules/midnight-wallet-cli/dist/wallet.js config set network preprod >/dev/null
node node_modules/midnight-wallet-cli/dist/wallet.js wallet use "$WALLET" >/dev/null

dust_ready=false
for dust_attempt in $(seq 1 50); do
  if node node_modules/midnight-wallet-cli/dist/wallet.js dust status \
    --network preprod --wallet "$WALLET" --json 2>/dev/null | grep -q '"registered":true'; then
    echo "==> DUST already registered (attempt $dust_attempt check)" | tee -a "$LOG"
    dust_ready=true
    break
  fi
  echo "==> DUST register attempt $dust_attempt/50 ($(date -Iseconds))" | tee -a "$LOG"
  if node node_modules/midnight-wallet-cli/dist/wallet.js dust register \
    --network preprod --wallet "$WALLET" 2>&1 | tee -a "$LOG"; then
    if node node_modules/midnight-wallet-cli/dist/wallet.js dust status \
      --network preprod --wallet "$WALLET" --json 2>/dev/null | grep -q '"dustAvailable":true'; then
      echo "==> DUST register complete" | tee -a "$LOG"
      dust_ready=true
      break
    fi
  fi
  if tail -8 "$LOG" | grep -q 'Wallet sync timed out'; then
    echo "==> DUST sync timeout; cache advanced — retrying in 15s..." | tee -a "$LOG"
    sleep 15
    continue
  fi
  sleep 15
done

if [[ "$dust_ready" != true ]]; then
  echo "==> DUST register did not complete after 50 attempts" | tee -a "$LOG"
  exit 1
fi

for attempt in $(seq 1 30); do
  echo "==> Deploy attempt $attempt/30 ($(date -Iseconds))" | tee -a "$LOG"
  if node node_modules/midnight-wallet-cli/dist/wallet.js contract deploy \
    --path contracts/managed/agent-payment \
    --network preprod \
    --wallet "$WALLET" 2>&1 | tee -a "$LOG"; then
    if grep -qE 'mn_contract|contractAddress|Contract address|Contract deployed' "$LOG" 2>/dev/null; then
      echo "==> Deploy succeeded on attempt $attempt" | tee -a "$LOG"
      exit 0
    fi
  fi
  if tail -8 "$LOG" | grep -q 'Wallet sync timed out'; then
    echo "==> Deploy sync timeout; retrying in 15s..." | tee -a "$LOG"
  elif tail -8 "$LOG" | grep -q 'Transaction submission error'; then
    echo "==> Submission error; retrying in 30s..." | tee -a "$LOG"
    sleep 30
    continue
  fi
  sleep 15
done

echo "==> Deploy failed after 30 attempts" | tee -a "$LOG"
exit 1
