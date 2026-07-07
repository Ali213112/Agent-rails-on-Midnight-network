import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

const walletPath = join(homedir(), '.midnight/wallets/submitter.json');
const wallet = JSON.parse(readFileSync(walletPath, 'utf8'));

const seed =
  wallet.seedHex ??
  wallet.seed ??
  wallet.masterSeed ??
  wallet.seeds?.masterSeed;

if (!seed || typeof seed !== 'string') {
  console.error('Could not find seed in wallet file. Keys:', Object.keys(wallet).join(', '));
  process.exit(1);
}

process.stdout.write(seed.replace(/^0x/, ''));
