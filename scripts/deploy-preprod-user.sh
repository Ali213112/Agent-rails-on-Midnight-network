#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

WALLET="${PREPROD_WALLET_NAME:-preprod-user}"
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"
LOG=docs/preprod-user-deploy.log

if [[ -z "${PREPROD_MNEMONIC:-}" ]] && [[ ! -f "${HOME}/.midnight/wallets/${WALLET}.json" ]]; then
  echo "Set PREPROD_MNEMONIC (24 words) before running." >&2
  exit 1
fi

docker compose up -d --wait proof-server 2>&1 | tail -3 || true
node node_modules/midnight-wallet-cli/dist/wallet.js config set network preprod >/dev/null

if [[ ! -f "${HOME}/.midnight/wallets/${WALLET}.json" ]]; then
  echo "==> Importing wallet '${WALLET}' on Preprod..." | tee "$LOG"
  ADDR=$(node node_modules/midnight-wallet-cli/dist/wallet.js wallet generate "$WALLET" \
    --network preprod \
    --mnemonic "$PREPROD_MNEMONIC" 2>/dev/null | grep -oE 'mn_addr_preprod[a-z0-9]+' | head -1)
  if [[ -n "${ADDR:-}" ]]; then
    echo "==> Wallet imported: $ADDR" | tee -a "$LOG"
  else
    echo "==> Wallet imported (see ~/.midnight/wallets/${WALLET}.json)" | tee -a "$LOG"
  fi
else
  echo "==> Wallet '${WALLET}' already exists — using it." | tee "$LOG"
fi

node node_modules/midnight-wallet-cli/dist/wallet.js wallet use "$WALLET" >/dev/null

echo "==> Balance check..." | tee -a "$LOG"
node node_modules/midnight-wallet-cli/dist/wallet.js balance \
  --network preprod --wallet "$WALLET" 2>&1 | tee -a "$LOG"

echo "==> DUST register..." | tee -a "$LOG"
node node_modules/midnight-wallet-cli/dist/wallet.js dust register \
  --network preprod --wallet "$WALLET" 2>&1 | tee -a "$LOG"

for attempt in $(seq 1 20); do
  echo "==> Deploy attempt $attempt/20 ($(date -Iseconds))" | tee -a "$LOG"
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
    echo "==> Sync timeout; retrying in 15s..." | tee -a "$LOG"
  elif tail -8 "$LOG" | grep -q 'Transaction submission error'; then
    echo "==> Submission error; retrying in 30s..." | tee -a "$LOG"
    sleep 30
    continue
  fi
  sleep 15
done

echo "==> Deploy failed after 20 attempts" | tee -a "$LOG"
exit 1
