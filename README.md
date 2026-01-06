
A blockchain-based volunteer recognition system that distributes redeemable tokens to community service participants based on verified hours contributed.

## Overview

This smart contract manages a volunteer rewards program where organizations can register, volunteers can log service hours, and earned tokens can be redeemed for various benefits. The system ensures transparency and immutability of volunteer records while incentivizing community participation.

## Core Features

### Organization Management
- Charity organizations register with the contract
- Organizations can verify volunteer hours
- Track total hours logged per organization
- Maintain organization reputation scores

### Volunteer Tracking
- Volunteers register their profiles
- Service hours are logged and verified by organizations
- Automatic token distribution based on hours worked
- Comprehensive history of all volunteer activities

### Token Economics
- Volunteers earn tokens proportional to hours served
- Configurable token-to-hour conversion rate
- Tokens can be redeemed for rewards
- Built-in token balance management

### Redemption System
- Organizations create redemption opportunities
- Volunteers spend tokens on available rewards
- Redemption history tracked on-chain
- Prevents double-spending through balance checks

## Contract Functions

### Administrative Functions
- `initialize-contract`: Set up initial contract parameters
- `update-token-rate`: Adjust token earning rate
- `set-contract-paused`: Emergency pause functionality

### Organization Functions
- `register-organization`: Add new charity organization
- `verify-volunteer-hours`: Confirm volunteer service hours
- `create-redemption-option`: Set up reward opportunities

### Volunteer Functions
- `register-volunteer`: Create volunteer profile
- `log-volunteer-hours`: Submit hours for verification
- `redeem-tokens`: Exchange tokens for rewards
- `get-volunteer-balance`: Check available token balance

### Query Functions
- `get-organization-info`: Retrieve organization details
- `get-volunteer-stats`: View volunteer performance data
- `get-redemption-details`: Check reward information

## Data Structures

- **Organizations**: ID, name, admin, verification status, total hours
- **Volunteers**: Address, registration date, total hours, total tokens, redemptions
- **Hour Logs**: Organization, volunteer, hours, verification status, timestamp
- **Redemptions**: Name, cost, quantity, creation date

## Security Features

- Owner-only administrative controls
- Verification requirements for hour logging
- Balance checks before redemptions
- Pause mechanism for emergencies
- Duplicate registration prevention

## Token Mechanics

Default rate: 10 tokens per volunteer hour
- Tokens earned upon hour verification
- Tokens deducted upon successful redemption
- Non-transferable between volunteers
- Permanent on-chain record

## Getting Started

1. Deploy the contract
2. Initialize with `initialize-contract`
3. Register charity organizations
4. Volunteers register and begin logging hours
5. Organizations verify submitted hours
6. Volunteers redeem earned tokens

## Technical Specifications

- Language: Clarity
- Blockchain: Stacks
- Token Type: Non-fungible reward points
- Verification: Organization-based consensus

## Use Cases

- Community service programs
- Charity volunteer coordination
- Educational service-learning requirements
- Corporate social responsibility tracking
- Non-profit volunteer management

## Development

Built with Clarinet for local development and testing.

### Commands
```bash
clarinet check        # Validate contract syntax
clarinet test         # Run test suite
clarinet console      # Interactive REPL
```

## License

MIT License
