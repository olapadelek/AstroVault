#  AstroVault

**A next-gen space NFT collection system on Stacks blockchain**

## Overview

AstroVault is a cutting-edge NFT smart contract for collecting and trading cosmic gems. Each gem is a unique digital asset representing rare space artifacts from across the galaxy.

## Key Features

###  Core Functions
- **Vault Minting**: Prime vault can mint gems for any recipient
- **Public Minting**: Members can mint their own gems
- **Batch Minting**: Create up to 10 gems in one transaction

### 💎 Gem Properties
- **Code**: Unique identifier
- **Sector**: Galactic location
- **Zone**: Space region
- **Specs**: Technical specifications

### 🛡️ Security
- **Shield Protection**: Block unauthorized transfers
- **Delegate System**: Authorized gem management
- **Warp Access**: Controlled transfer permissions

### 💰 Marketplace
- List gems with custom pricing
- 5% platform fee (max 20%)
- Auto payment distribution
- Instant listing/unlisting

## Functions

### User Functions
```clarity
(public-mint-gem code sector zone specs)
(warp-gem gem-id sender recipient)
(list-gem gem-id price)
(buy-gem gem-id)
(activate-shield gem-id)
(burn-gem gem-id)
```

### Admin Functions
```clarity
(mint-gem recipient code sector zone specs)
(batch-mint recipient count base-code sector zone)
(add-vault-member user)
(set-flux-cost new-cost)
(set-fee-rate new-rate)
(pause-vault)
(resume-vault)
```

### Read Functions
```clarity
(get-gem-vault gem-id)
(get-gem-holder gem-id)
(gem-balance-of holder)
(total-gems-minted)
(get-gem-price gem-id)
```

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Vault admin only |
| u101 | Not gem holder |
| u102 | Gem not found |
| u103 | Vault sealed |
| u104 | Max capacity reached |
| u105 | Batch limit exceeded |
| u106 | Vault offline |
| u107 | Invalid fee rate |
| u108 | Gem exists |
| u109 | Insufficient flux |
| u110 | Warp blocked |

## Configuration

- **Max Capacity**: 10,000 gems
- **Fee Rate**: 5% (configurable 0-20%)
- **Flux Cost**: 0 microSTX (free mints)
- **Status**: Online
- **Metadata**: Unlocked

## Quick Start

```bash
# Deploy
clarinet deploy --mainnet

# Test
clarinet test
```

---

**AstroVault**: Where cosmic gems meet blockchain. 