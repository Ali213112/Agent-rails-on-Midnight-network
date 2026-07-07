# Agent Rails on Midnight Network

**Level 1 — New Moon** submission for Rise In / Moonshot on Midnight.

> *In the new moon, the sky holds the moon entirely in shadow — present, but unseen. That is where you begin.*

## Initial product idea

AI agents increasingly pay each other for services (API calls, compute, data, task delegation), but today those payments happen on transparent chains or off-chain ledgers where amounts and counterparties are fully visible. **Agent Rails** aims to become private payment infrastructure on Midnight: agents settle with each other using zero-knowledge proofs so payment amount, sender agent ID, and receiver agent ID stay private, while the network still records verifiable settlement signals (payment count, disclosed settlement hash) for audit and dispute resolution. This repository is the first step — a Compact contract deployed on **Preview** with public ledger counters and private witness inputs.

## Public state vs private witness

Midnight contracts split data into two layers:

| Layer | In this contract | Visibility |
|-------|------------------|------------|
| **Public ledger state** | `paymentCount`, `lastSettlementHash` | On-chain, readable by anyone |
| **Private witness (circuit inputs)** | `amount`, `fromAgent`, `toAgent` | Known only to the caller; never written to the ledger |
| **`disclose()`** | Applied to `settlementHash` only | Deliberately chooses what becomes public |

When `recordPrivatePayment` runs, the caller proves the payment logic is valid without revealing who paid whom or how much. Only the settlement hash is disclosed via `disclose(settlementHash)`, giving auditors an on-chain commitment they can verify off-chain without exposing raw payment metadata.

```compact
export ledger paymentCount: Uint<64>;
export ledger lastSettlementHash: Bytes<32>;

export circuit recordPrivatePayment(
  amount: Uint<64>,
  fromAgent: Opaque<"string">,
  toAgent: Opaque<"string">,
  settlementHash: Bytes<32>
): [] {
  assert(amount > 0, "payment amount must be positive");
  paymentCount = (paymentCount + 1) as Uint<64>;
  lastSettlementHash = disclose(settlementHash);
}
```

## Prerequisites

- **WSL2 Ubuntu** (Compact compiler and Midnight tooling run in WSL, not Windows PowerShell)
- **Node.js 22+** (inside WSL)
- **Docker Desktop** with WSL2 integration enabled
- **Compact compiler** — [Midnight installation guide](https://docs.midnight.network/getting-started/installation)

Verify:

```bash
node --version    # v22+
compact --version
docker --version
```

## Setup (run locally)

```bash
git clone https://github.com/Ali213112/Agent-rails-on-Midnight-network.git
cd Agent-rails-on-Midnight-network
npm install
```

## Compile the contract

From WSL in the project root:

```bash
npm run compile
```

Expected output lists the circuit and generates `managed/`:

```
Compiling 1 circuits:
  circuit "recordPrivatePayment" (k=..., rows=...)

contracts/managed/agent-payment/
├── compiler/
├── contract/
├── keys/
└── zkir/
```

- Text log: `docs/compile-output.txt`
- Screenshot: `docs/screenshots/compile.png`

## Run tests locally

Start the local Midnight stack (node, indexer, proof server):

```bash
docker compose up -d --wait
npm run test:local
```

Both tests should pass: deploy the contract and record a private payment with a disclosed settlement hash.

## Deploy to Preview (recommended)

This project follows the [Midnight deploy guide](https://docs.midnight.network/guides/deploy-mn-app): proof server locally, wallet + deploy via Vitest against the public Preview network.

### Deployed contract

| Field | Value |
|-------|--------|
| **Network** | Preview |
| **Contract address** | `c0bd5506c730bf9a1fef1bab0242e09afdd165100baafe21cd6411c7746eae84` |

Screenshot: `docs/screenshots/deploy-preview.png` (Preview deploy output with address and passing tests).

### Steps

1. **Proof server** (Docker must be running):

```bash
docker compose up -d --wait proof-server
```

2. **Fund a Preview wallet** from https://faucet.preview.midnight.network/ and register DUST (see [Midnight docs](https://docs.midnight.network/guides/deploy-mn-app)).

3. **Configure wallet seed** — set `MIDNIGHT_PREVIEW_SEED` or `MIDNIGHT_PREVIEW_MNEMONIC` (see `.env.preview.example` pattern in the docs). Or use an existing WSL wallet:

```bash
export MIDNIGHT_PREVIEW_SEED="$(node scripts/read-wallet-seed.mjs preview-submitter)"
```

4. **Deploy + test on Preview** (first remote sync can take a long time; raise timeout per docs):

```bash
export MIDNIGHT_NETWORK=preview
export MIDNIGHT_SYNC_TIMEOUT_MS=7200000
export NODE_OPTIONS="--max-old-space-size=8192"
npm run test:preview 2>&1 | tee docs/preview-deploy.log
```

Look for: `Contract deployed at: ...`

### Alternative: midnight-wallet-cli

```bash
npm run mn -- dust register --network preview --wallet preview-submitter
npm run mn -- contract deploy \
  --path contracts/managed/agent-payment \
  --network preview \
  --wallet preview-submitter
```

If sync times out, retry the command — wallet cache resumes progress ([Midnight troubleshooting](https://docs.midnight.network/guides/deploy-mn-app#troubleshooting)).

## Deploy to Preprod (optional)

Same pattern as Preview; use Preprod faucet (https://faucet.preprod.midnight.network/) and `npm run test:preprod` with `MIDNIGHT_PREPROD_SEED` or `MIDNIGHT_PREPROD_MNEMONIC`. First sync on Preprod can take significantly longer than Preview.

## Project structure

```
contracts/
  agent-payment.compact       # Compact source
  index.ts                    # JS bindings
  managed/agent-payment/      # Compiled circuits + keys (required for submission)
src/
  test/agent-payment.test.ts  # Vitest E2E tests
compose.yml                   # Local node / indexer / proof-server
docs/
  compile-output.txt
  preview-contract-address.txt
  screenshots/
    compile.png
    deploy-preview.png
```

## Submission checklist (New Moon)

Requirements from Rise In Level 1:

- [x] Toolchain installed; contract compiles via `compact compile`
- [x] Passing test suite (`npm run test:local` and Preview deploy tests)
- [x] `managed/` directory present (circuits + keys)
- [x] Contract deployed to **Preview** with visible address (see table above)
- [x] Initial product idea (this README)
- [x] Setup instructions (how to run locally)
- [x] Screenshot: successful compile output (`docs/screenshots/compile.png`)
- [x] Screenshot: deploy with contract address (`docs/screenshots/deploy-preview.png`)
- [x] README section: public state vs private witness (above)
- [ ] Minimum **5 meaningful commits** on public GitHub (push when ready)

## License

Apache-2.0
