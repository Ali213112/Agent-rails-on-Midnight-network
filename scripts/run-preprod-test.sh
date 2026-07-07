#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

WALLET_FILE="${HOME}/.midnight/wallets/submitter.json"
if [[ ! -f "$WALLET_FILE" ]]; then
  echo "Wallet not found: $WALLET_FILE" >&2
  exit 1
fi

export MIDNIGHT_NETWORK=preprod
export MIDNIGHT_PREPROD_SEED="$(
  node scripts/read-submitter-seed.mjs
)"
export MIDNIGHT_SYNC_TIMEOUT_MS=3600000

echo "Running Preprod deploy test (wallet: submitter)..."
npm run test:preprod 2>&1 | tee docs/preprod-deploy.log
