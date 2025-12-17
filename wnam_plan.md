# Wrapped NAM (wNAM) ERC20 Implementation Plan

## Architecture Overview

```mermaid
flowchart TB
    subgraph Namada
        NAM[NAM Native Token]
        IBC1[IBC v1 Module]
    end
    subgraph CosmosHub[Cosmos Hub]
        ibcNAM["ibc/NAM Voucher"]
        PFM[Packet Forward Middleware]
    end
    subgraph Ethereum
        subgraph Governance
            Multisig[Namada Multisig]
            Timelock[TimelockController 24h]
        end
        subgraph TokenSystem[wNAM Token System]
            Proxy[wNAM Proxy - ERC1967]
            Impl[WrappedNAM Implementation]
        end
        ICS20[ICS20Transfer<br/>0xa348...3012]
    end
    NAM -->|Lock + Forward Memo| IBC1
    IBC1 -->|IBC v1| ibcNAM
    ibcNAM -->|PFM| ICS20
    ICS20 -->|mint| Proxy
    Proxy -->|delegatecall| Impl
    Multisig -->|propose| Timelock
    Timelock -->|upgradeToAndCall| Proxy
```

## Token Specifications

| Property | Value |

|----------|-------|

| Name | Wrapped NAM |

| Symbol | wNAM |

| Decimals | 6 |

| Pattern | UUPS Upgradeable |

| Timelock | 24 hours |

| ICS20Transfer (Mainnet) | `0xa348CfE719B63151F228e3C30EB424BA5a983012` |

## Implementation Components

### 1. Core Token Contract: `WrappedNAM.sol`

UUPS-upgradeable ERC20 implementing Skip's `IMintableAndBurnable` interface:

```solidity
// Key features:
- ERC20Upgradeable (name, symbol, 6 decimals)
- UUPSUpgradeable (upgrade mechanism)
- AccessControlUpgradeable (role-based permissions)
- ERC20PermitUpgradeable (gasless approvals - EIP-2612)
- PausableUpgradeable (emergency stop)

// Roles:
- MINTER_ROLE: ICS20Transfer only (mint/burn)
- PAUSER_ROLE: Emergency pause capability  
- UPGRADER_ROLE: TimelockController only
- DEFAULT_ADMIN_ROLE: TimelockController (manages roles)
```

### 2. Timelock Contract

Use OpenZeppelin's `TimelockController`:

- Minimum delay: 24 hours (86400 seconds)
- Proposers: Namada multisig
- Executors: Namada multisig (or open)
- Admin: Itself (renounced external admin)

### 3. Deployment Scripts

Foundry-based deployment:

1. Deploy `TimelockController`
2. Deploy `WrappedNAM` implementation
3. Deploy `ERC1967Proxy` pointing to implementation
4. Initialize proxy with timelock as admin
5. Grant `MINTER_ROLE` to ICS20Transfer

## File Structure

```
contracts/
├── src/
│   ├── WrappedNAM.sol          # Main token implementation
│   └── interfaces/
│       └── IMintableAndBurnable.sol
├── script/
│   ├── Deploy.s.sol            # Mainnet deployment
│   └── DeployTestnet.s.sol     # Testnet deployment
├── test/
│   ├── WrappedNAM.t.sol        # Unit tests
│   └── Integration.t.sol       # ICS20 integration tests
├── foundry.toml
└── README.md
```

## Dependencies

- OpenZeppelin Contracts Upgradeable v5.x
- Foundry for development/testing/deployment

## Deployment Steps

### Phase 1: Development (Week 1)

- Implement `WrappedNAM.sol` with all required interfaces
- Write comprehensive unit tests
- Test upgrade mechanism locally

### Phase 2: Testnet (Week 2)

- Deploy to Sepolia/Holesky
- Test with IBC Eureka testnet (if available)
- Verify contracts on Etherscan

### Phase 3: Security Review (Week 3)

- Internal review
- Optional: External audit
- Fix any findings

### Phase 4: Mainnet + Registration (Week 4)

- Contact Skip team via Discord for `setCustomERC20` registration
- Provide NAM's IBC denom path through Cosmos Hub
- Deploy contracts to mainnet
- Skip registers custom ERC20
- First test transfer

## Critical Path Dependencies

1. **Skip team coordination** — Must register before first NAM transfer to Ethereum
2. **IBC denom path** — Need exact denom path: `transfer/channel-X/transfer/channel-Y/unam`
3. **Multisig setup** — Namada governance multisig must exist before mainnet deploy

## Security Considerations

- `mint`/`burn` restricted to ICS20Transfer proxy only
- Upgrades require 24-hour timelock delay
- Pause functionality for emergencies
- No external admin after initialization (timelock is self-administered)
