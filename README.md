## Project Structure

### `src/Lottery.sol`

The main smart contract that implements the lottery logic.

**Key features:**

- Allows users to enter the lottery by sending ETH, provided the entrance fee is met.
- Uses two states: `OPEN` and `CALCULATING` to control the lottery lifecycle.
- Implements `checkUpkeep()` to verify whether the lottery is ready for execution. It checks the time interval, lottery state, contract balance, and the number of players.
- Implements `performUpkeep()` to request a random number from Chainlink VRF when the required conditions are met.
- Implements `fulfillRandomWords()` to select a winner using the random number received from Chainlink VRF.
- Transfers the entire lottery balance to the winner and resets the lottery for the next round.
- Emits events for lottery entries, random number requests, and winner selection.

### `script/DeployLottery.s.sol`

Handles the deployment and initial setup of the `Lottery` contract.

**Key responsibilities:**

- Retrieves network-specific configuration from `HelperConfig`.
- Creates and funds a Chainlink VRF subscription if one does not already exist in the configuration.
- Deploys the `Lottery` contract with the required parameters, including entrance fee, interval, VRF Coordinator, gas lane, subscription ID, and callback gas limit.
- Registers the deployed lottery contract as a consumer of the Chainlink VRF subscription.

### `script/HelperConfig.s.sol`

Provides network-specific configuration for deploying and running the lottery.

**Key responsibilities:**

- Stores configuration parameters in the `NetworkConfig` struct.
- Provides configuration for Sepolia testnet.
- Detects the active network using `block.chainid`.
- Deploys mock VRF Coordinator and LINK token contracts when running on a local Anvil network.
- Stores and retrieves network configurations.
- Defines constants used to initialize the local VRF mock.

### `script/Interactions.s.sol`

Contains scripts for interacting with Chainlink VRF subscriptions.

**Includes three contracts:**

- **`CreateSubscription`** — creates a new VRF subscription and returns its ID and VRF Coordinator address.
- **`FundSubscription`** — funds the subscription with LINK tokens on Sepolia or mock funding on a local network.
- **`AddConsumer`** — registers the deployed `Lottery` contract as a consumer of the VRF subscription.

These scripts automate the setup required for Chainlink VRF to provide random numbers to the lottery.


It’s worth noting that the contract was written using the Foundry tool, so I’ll also include a brief description of it in this file.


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
