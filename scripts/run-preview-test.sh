#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

WALLET="${PREVIEW_WALLET_NAME:-preview-submitter}"
WALLET_FILE="${HOME}/.midnight/wallets/${WALLET}.json"
if [[ ! -f "$WALLET_FILE" ]]; then
  echo "Wallet not found: $WALLET_FILE" >&2
  exit 1
fi

export MIDNIGHT_NETWORK=preview
export MIDNIGHT_PREVIEW_SEED="$(node scripts/read-wallet-seed.mjs "$WALLET")"
# Midnight docs: raise sync timeout for first remote-network sync (default 60m; use 2h)
export MIDNIGHT_SYNC_TIMEOUT_MS="${MIDNIGHT_SYNC_TIMEOUT_MS:-7200000}"
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=8192}"

echo "Running Preview deploy test (wallet: $WALLET, sync timeout: ${MIDNIGHT_SYNC_TIMEOUT_MS}ms)..."
npm run proof:up
npm run test:preview 2>&1 | tee docs/preview-deploy.log
