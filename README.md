## Frontend (wagmi + viem)

The repository now includes a basic Vite/React frontend in `frontend/` that lets you
call the Vyper registrar contract’s `register` function using wagmi + viem.

```bash
cd frontend
npm install        # first time only
npm run dev        # start on http://localhost:5173
```

Environment variables (optional) can be defined in `frontend/.env`:

```
VITE_REGISTRAR_ADDRESS=0xYourRegistrarAddress
VITE_DEFAULT_PARENT_NAME=otrop.eth
VITE_DEFAULT_PARENT_NODE=0xParentNodeBytes32
```

The UI defaults the registrar address to `0x8fE6f167CB5D5427f701e220f3909a12C378bc94`. Typing a parent
domain (e.g. `otrop.eth`) will automatically derive its namehash for you, though you can still override
the hash manually if needed.

Connect with MetaMask or Coinbase Wallet, fill in the parent node + label, and submit to
send the transaction. The UI will surface status updates while the transaction is being
mined.

## Foundry

**Foundry is a blazing fast, portable and modular toolkit for Ethereum application development written in Rust.**

Foundry consists of:

- **Forge**: Ethereum testing framework (like Truffle, Hardhat and DappTools).
- **Cast**: Swiss army knife for interacting with EVM smart contracts, sending transactions and getting chain data.
- **Anvil**: Local Ethereum node, akin to Ganache, Hardhat Network.
- **Chisel**: Fast, utilitarian, and verbose solidity REPL.

## Documentation

https://book.getfoundry.sh/

## Usage

### Build

```shell
$ forge build
```

### Test

```shell
$ forge test
```

### Format

```shell
$ forge fmt
```

### Gas Snapshots

```shell
$ forge snapshot
```

### Anvil

```shell
$ anvil
```

### Deploy

```shell
$ forge script script/Counter.s.sol:CounterScript --rpc-url <your_rpc_url> --private-key <your_private_key>
```

### Cast

```shell
$ cast <subcommand>
```

### Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```
