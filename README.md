# PortoENS

## Overview
- Vyper-based registrar that allows verified Porto accounts to register ENS subdomains through the ENS NameWrapper.
- Verifies an EIP-7702 account's delegated implementation to ensure it matches the Porto "Ithaca" account code hash before minting.
- Ships with a React frontend and supporting scripts/tests for running the registrar against Base mainnet data.

## Key Components
- `src/PortoENSRegistrar.vy` – Core registrar contract that mints a single subdomain per Porto account, reclaims the previously owned subdomain, and programs the Public Resolver.
- `src/eip7702_utils.vy` – Vendored helper adapted from the `Snackmate` library with an added `_fetch_implementation` helper so we can recover the implementation address behind an EIP-7702 proxy; the latest upstream release only exposes `_fetch_delegate`.
- `test/PortoENSRegistrar.t.sol` – Fork-based Foundry tests that exercise registration flows against the real Porto orchestrator contract.
- `script/DeployPortoRegistrar.s.sol` – Minimal broadcast script for deploying the registrar with mainnet NameWrapper + Public Resolver addresses.
- `frontend/` – Vite + React client (wagmi/viem) that calls `register` and tracks transaction status.

## Smart Contract Development
1. Install [Foundry](https://book.getfoundry.sh/getting-started/installation).
2. Build the Vyper contracts: `forge build`.
3. Run tests (requires a Base RPC endpoint so the fork can query the live orchestrator):
   ```bash
   export BASE_RPC_URL="https://base-mainnet.g.alchemy.com/v2/<key>"
   forge test
   ```
4. Deploy with your preferred broadcast flow. A simple example that reuses the mainnet NameWrapper/Resolver constants lives in `script/DeployPortoRegistrar.s.sol`.

## Python / Boa Utilities
- Dependencies for the Boa scripts are listed in `pyproject.toml`. Install them with your preferred tool (`uv pip install -r pyproject.toml` or `pip install -e .`).
- `check.py` demonstrates how to fork mainnet, load the registrar + utility contracts, and inspect a Porto account's implementation address.

## Frontend
1. `cd frontend`
2. Install dependencies (npm, pnpm, or bun all work; the lockfiles were generated with npm): `npm install`
3. Start the dev server: `npm run dev`
4. Optional `.env` overrides:
   ```
   VITE_REGISTRAR_ADDRESS=0xYourRegistrarAddress
   VITE_DEFAULT_PARENT_NAME=otrop.eth
   VITE_DEFAULT_PARENT_NODE=0xParentNodeBytes32
   ```
5. Visit http://localhost:5173, connect a wallet, and call `register` for a label under the configured parent name.

## EIP-7702 Notes
- Porto accounts delegate to an implementation contract often referred to as "Ithaca". The registrar slices the first 442 bytes of the implementation code, zeroes two dynamic storage slots, and compares the resulting hash against `ITHACA_ACCOUNT_CODEHASH`.
- `_checkIsPorto` relies on `_fetch_implementation` from `eip7702_utils.vy`. Once `Snackmate` ships equivalent functionality we can drop the vendored copy in favour of the upstream package.
