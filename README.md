# Wrapped NAM (wNAM) ERC20 Token

An upgradeable ERC20 token representing wrapped NAM from the Namada blockchain on Ethereum, integrated with IBC Eureka via Cosmos Hub forwarding.

## Overview

This project implements a custom ERC20 token for the Namada protocol's native NAM token on Ethereum. The token is designed to work with Skip's IBC Eureka infrastructure, allowing NAM to be bridged from Namada through Cosmos Hub to Ethereum.

### Architecture

```
Namada (NAM) 
    ↓ IBC v1
Cosmos Hub (ibc/NAM)
    ↓ IBC Eureka (via Packet Forward Middleware)
Ethereum (wNAM ERC20)
```

## Token Specifications

| Property | Value |
|----------|-------|
| Name | Wrapped NAM |
| Symbol | wNAM |
| Decimals | 6 |
| Pattern | UUPS Upgradeable Proxy |
| Governance | 24-hour Timelock |

## Features

- **UUPS Upgradeable**: Allows future upgrades via timelock-controlled governance
- **IMintableAndBurnable**: Implements Skip's interface for IBC Eureka integration
- **Access Control**: Role-based permissions for minting, pausing, and upgrading
- **ERC20 Permit**: Gasless approvals via EIP-2612 signatures
- **Pausable**: Emergency stop mechanism for security incidents

## Roles

| Role | Purpose | Default Holder |
|------|---------|----------------|
| `DEFAULT_ADMIN_ROLE` | Manage all roles | TimelockController |
| `MINTER_ROLE` | Mint and burn tokens | ICS20Transfer contract |
| `PAUSER_ROLE` | Pause/unpause transfers | Designated pauser address |
| `UPGRADER_ROLE` | Upgrade implementation | TimelockController |

## Contract Addresses

### Ethereum Mainnet

| Contract | Address |
|----------|---------|
| ICS20Transfer (Skip) | `0xa348CfE719B63151F228e3C30EB424BA5a983012` |
| TimelockController | TBD after deployment |
| WrappedNAM Proxy | TBD after deployment |

## Development

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)

### Setup

```bash
# Clone the repository
git clone <repo-url>
cd erc20_nam

# Install dependencies
forge install

# Build
forge build

# Run tests
forge test -vv
```

### Testing

```bash
# Run all tests
forge test

# Run with verbosity
forge test -vv

# Run specific test
forge test --match-test test_MintByICS20Transfer

# Run with gas report
forge test --gas-report
```

## Deployment

### Environment Variables

Create a `.env` file:

```bash
# Required for mainnet
MULTISIG_ADDRESS=0x...    # Namada governance multisig
PRIVATE_KEY=0x...         # Deployer private key (for testnet)

# Optional
PAUSER_ADDRESS=0x...      # Defaults to multisig if not set
ICS20_TRANSFER_ADDRESS=0x... # For testnet only
```

### Testnet Deployment (Sepolia/Holesky)

```bash
# Simple deployment (no timelock, for quick testing)
forge script script/DeployTestnet.s.sol:DeployTestnetSimple \
    --rpc-url $RPC_URL \
    --broadcast \
    --verify

# Full deployment (with timelock)
forge script script/DeployTestnet.s.sol \
    --rpc-url $RPC_URL \
    --broadcast \
    --verify
```

### Mainnet Deployment

```bash
forge script script/Deploy.s.sol \
    --rpc-url $RPC_URL \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY
```

## Skip Registration

**CRITICAL**: The custom ERC20 must be registered with Skip **before** any NAM tokens are transferred to Ethereum via IBC Eureka. Once the first transfer occurs, the token mapping becomes immutable.

### Registration Process

1. Deploy the contracts to mainnet
2. Join Skip's Discord: https://discord.gg/skip
3. Open a support ticket requesting `setCustomERC20` registration
4. Provide:
   - WrappedNAM proxy address
   - NAM's IBC denom path through Cosmos Hub
   - Verification link on Etherscan

Reference: [Skip Custom ERC20 Integration Guide](https://docs.skip.build/go/eureka/custom-erc20-integration)

## Security Considerations

1. **Minting/Burning**: Only the ICS20Transfer contract can mint and burn tokens
2. **Upgrades**: Require 24-hour timelock delay for user protection
3. **Pause**: Emergency mechanism to halt all transfers if needed
4. **No External Admin**: TimelockController is self-administered after deployment

## Auditing

Before mainnet deployment, the contracts should undergo:
- [ ] Internal security review
- [ ] External audit by reputable firm

## License

MIT
