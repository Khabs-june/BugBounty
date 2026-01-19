# BugBounty

A Clarity smart contract for the Stacks blockchain that issues fungible tokens to reward whitehat hackers for responsible security disclosures. The contract tracks on-chain impact of security contributions and maintains comprehensive statistics for each contributor.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment](#deployment)
- [Security Considerations](#security-considerations)
- [Error Codes](#error-codes)
- [License](#license)

## Overview

BugBounty is a decentralized bug bounty platform built on the Stacks blockchain. It enables organizations to reward security researchers with fungible tokens based on the severity of their vulnerability disclosures. The system implements the SIP-010 fungible token standard, ensuring compatibility with the broader Stacks ecosystem.

### How It Works

1. Security researchers submit vulnerability disclosures with a severity level
2. Authorized validators review and approve legitimate disclosures
3. Upon approval, tokens are automatically minted and distributed to the reporter
4. All contributions and rewards are tracked on-chain for transparency

## Features

- **SIP-010 Compliant Token**: Full implementation of the Stacks fungible token standard
- **Tiered Reward System**: Four severity levels with corresponding token rewards
- **Validator System**: Authorized validators can approve disclosures (in addition to the contract owner)
- **Contribution Tracking**: Comprehensive on-chain statistics for each security researcher
- **Privacy-Preserving**: Stores only description hashes, keeping sensitive vulnerability details off-chain
- **Bonus Rewards**: Contract owner can mint additional tokens for exceptional contributions
- **Transparent Metrics**: Public read functions for total disclosures and rewards issued

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Token Name | BugBounty Token |
| Token Symbol | BBT |
| Decimals | 6 |
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | SIP-010 |

### Severity Levels and Rewards

| Severity | Level | Token Reward |
|----------|-------|--------------|
| Low | 1 | 100 BBT |
| Medium | 2 | 500 BBT |
| High | 3 | 2,000 BBT |
| Critical | 4 | 10,000 BBT |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/BugBounty.git
cd BugBounty
```

2. Install dependencies and verify the setup:
```bash
cd BugBounty_contract
clarinet check
```

3. Run the test suite:
```bash
clarinet test
```

## Usage

### For Security Researchers

#### Submitting a Disclosure

To submit a vulnerability disclosure, call the `submit-disclosure` function with:
- A 32-byte hash of the vulnerability description
- The severity level (1-4)

```clarity
(contract-call? .BugBounty submit-disclosure 0x1234...abcd u3)
```

The function returns the disclosure ID upon successful submission.

### For Validators

#### Approving a Disclosure

Validators can approve and reward disclosures using the disclosure ID:

```clarity
(contract-call? .BugBounty approve-and-reward u0)
```

This mints the appropriate reward tokens to the reporter and updates their statistics.

### For Contract Owner

#### Adding a Validator

```clarity
(contract-call? .BugBounty add-validator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Removing a Validator

```clarity
(contract-call? .BugBounty remove-validator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Minting Bonus Rewards

```clarity
(contract-call? .BugBounty mint-bonus u5000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Transferring Tokens

Standard SIP-010 transfer:

```clarity
(contract-call? .BugBounty transfer u1000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `transfer` | `amount`, `sender`, `recipient`, `memo` | SIP-010 compliant token transfer |
| `add-validator` | `validator` | Add an authorized validator (owner only) |
| `remove-validator` | `validator` | Remove a validator (owner only) |
| `submit-disclosure` | `description-hash`, `severity` | Submit a new security disclosure |
| `approve-and-reward` | `disclosure-id` | Approve disclosure and mint rewards (validator only) |
| `mint-bonus` | `amount`, `recipient` | Mint bonus tokens (owner only) |
| `set-token-uri` | `new-uri` | Set the token metadata URI (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-name` | none | Token name |
| `get-symbol` | none | Token symbol |
| `get-decimals` | none | Token decimals |
| `get-balance` | `account` | Account balance |
| `get-total-supply` | none | Total token supply |
| `get-token-uri` | none | Token metadata URI |
| `get-disclosure` | `disclosure-id` | Disclosure details |
| `get-hacker-stats` | `hacker` | Hacker contribution statistics |
| `is-validator` | `address` | Whether address is a validator |
| `get-total-disclosures` | none | Total number of disclosures |
| `get-total-rewards-issued` | none | Total rewards distributed |
| `get-disclosure-nonce` | none | Current disclosure counter |
| `get-contract-owner` | none | Contract owner address |

## Data Structures

### Disclosure Record

```clarity
{
    reporter: principal,          ;; Address of the reporter
    severity: uint,               ;; Severity level (1-4)
    description-hash: (buff 32),  ;; Hash of vulnerability description
    timestamp: uint,              ;; Block height at submission
    rewarded: bool,               ;; Whether reward has been issued
    reward-amount: uint           ;; Amount of tokens rewarded
}
```

### Hacker Statistics

```clarity
{
    total-disclosures: uint,  ;; Total approved disclosures
    total-rewards: uint,      ;; Total tokens earned
    critical-count: uint,     ;; Number of critical findings
    high-count: uint,         ;; Number of high findings
    medium-count: uint,       ;; Number of medium findings
    low-count: uint           ;; Number of low findings
}
```

## Deployment

### Local Development (Devnet)

1. Start the local Stacks node:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet wallet in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Review all security considerations
3. Configure mainnet deployment settings
4. Deploy with caution:
```bash
clarinet deploy --mainnet
```

## Security Considerations

### Access Control

- **Contract Owner**: Has exclusive rights to add/remove validators and mint bonus tokens
- **Validators**: Can only approve disclosures; the owner is automatically a validator
- **General Users**: Can submit disclosures and transfer tokens they own

### Best Practices

1. **Validator Management**: Carefully vet validators before adding them; they control reward distribution
2. **Description Hash**: Store the actual vulnerability descriptions off-chain; only submit hashes on-chain
3. **Severity Assessment**: Establish clear criteria for severity levels before deployment
4. **Rate Limiting**: Consider implementing submission rate limits off-chain to prevent spam
5. **Upgrade Path**: This contract has no upgrade mechanism; deploy new versions carefully

### Known Limitations

- Disclosures cannot be deleted or modified after submission
- Rewards can only be issued once per disclosure
- No built-in token burning mechanism
- Validators cannot be prevented from approving their own disclosures

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-OWNER-ONLY` | Operation restricted to contract owner |
| u101 | `ERR-NOT-AUTHORIZED` | Caller lacks required authorization |
| u102 | `ERR-INVALID-AMOUNT` | Invalid token amount (must be > 0) |
| u103 | `ERR-DISCLOSURE-NOT-FOUND` | Disclosure ID does not exist |
| u104 | `ERR-ALREADY-REWARDED` | Disclosure has already been rewarded |
| u105 | `ERR-INVALID-SEVERITY` | Severity must be between 1 and 4 |
| u106 | `ERR-DISCLOSURE-EXISTS` | Reserved for future use |

## License

This project is open source. Please review the license file for specific terms and conditions.

---

## Contributing

Contributions are welcome. Please submit issues and pull requests to the project repository.

## Support

For questions or support, please open an issue in the GitHub repository.
