# EcoDAO

Environmental governance smart contract for conservation funding decisions and green initiative selection using oracle-fed impact metrics and participatory voting allocation.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

EcoDAO is a decentralized autonomous organization built on the Stacks blockchain using Clarity smart contracts. It enables communities to collectively fund and govern environmental conservation initiatives through transparent, on-chain voting mechanisms. The contract integrates oracle-fed impact metrics to ensure funding decisions are data-driven and aligned with measurable environmental outcomes.

## Features

### Governance Token System
- Native fungible token (`eco-token`) for voting power representation
- Token-weighted voting ensures stakeholders have proportional influence
- Minimum threshold requirement (1M tokens) for proposal creation

### Green Initiative Management
- Create and register environmental initiatives with funding goals
- Track funding progress and impact metrics per initiative
- Support for active/inactive initiative status management

### Proposal System
Three types of proposals supported:
- **Funding Proposals (Type 1)**: Allocate treasury funds to specific initiatives
- **Initiative Proposals (Type 2)**: Create or modify green initiatives
- **Governance Proposals (Type 3)**: Modify DAO parameters and rules

### Oracle-Fed Impact Metrics
- Authorized oracles can submit verified environmental data
- Tracked metrics include:
  - Carbon reduction (tons)
  - Trees planted
  - Water saved (liters)
  - Biodiversity score
- Weighted impact score calculation for initiative ranking

### Participatory Voting
- Token-weighted voting mechanism
- Configurable voting period (~2 weeks / 2016 blocks)
- 30% quorum requirement for proposal execution
- Double-voting prevention

### Treasury Management
- Automated fund collection and distribution
- Direct initiative funding contributions
- Proposal-based treasury allocations

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Voting Period | 2016 blocks (~2 weeks) |
| Quorum Requirement | 30% |
| Min Proposal Threshold | 1,000,000 tokens |

### Error Codes

| Code | Description |
|------|-------------|
| u1000 | Not authorized |
| u1001 | Proposal not found |
| u1002 | Proposal expired |
| u1003 | Proposal not active |
| u1004 | Already voted |
| u1005 | Insufficient tokens |
| u1006 | Invalid amount |
| u1007 | Oracle not authorized |
| u1008 | Initiative not found |
| u1009 | Proposal still active |
| u1010 | Already executed |
| u1011 | Quorum not met |
| u1012 | Invalid proposal type |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Stacks CLI](https://docs.stacks.co/docs/cli) (for deployment)
- Node.js v16+ (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/EcoDAO.git
cd EcoDAO
```

2. Install dependencies:
```bash
clarinet integrate
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Joining the DAO

Members join by contributing STX and receiving governance tokens:

```clarity
;; Join DAO with 1000 STX (receives 1000 eco-tokens)
(contract-call? .EcoDAO join-dao u1000000000)
```

### Creating a Green Initiative

```clarity
;; Create a reforestation initiative with 10,000 STX funding goal
(contract-call? .EcoDAO create-initiative
    "Amazon Reforestation Project"
    "Plant 10,000 trees in deforested Amazon regions to restore biodiversity"
    u10000000000)
```

### Creating a Funding Proposal

```clarity
;; Create proposal to fund initiative #1 with 5,000 STX
(contract-call? .EcoDAO create-proposal
    "Fund Amazon Reforestation"
    "Allocate 5000 STX to support initial tree planting phase"
    u1  ;; PROPOSAL-TYPE-FUNDING
    u1  ;; target-initiative-id
    u5000000000)
```

### Voting on a Proposal

```clarity
;; Vote FOR proposal #1 with 500 tokens
(contract-call? .EcoDAO vote u1 true u500000000)

;; Vote AGAINST proposal #1 with 200 tokens
(contract-call? .EcoDAO vote u1 false u200000000)
```

### Executing a Passed Proposal

```clarity
;; Execute proposal after voting period ends
(contract-call? .EcoDAO execute-proposal u1)
```

### Direct Initiative Funding

```clarity
;; Directly contribute 100 STX to initiative #1
(contract-call? .EcoDAO fund-initiative u1 u100000000)
```

### Oracle: Updating Impact Metrics

```clarity
;; Oracle updates environmental metrics for initiative #1
(contract-call? .EcoDAO update-impact-metrics
    u1      ;; initiative-id
    u500    ;; carbon-reduction-tons
    u10000  ;; trees-planted
    u500000 ;; water-saved-liters
    u85)    ;; biodiversity-score
```

## Contract Functions

### Public Functions

#### Member Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `join-dao` | `amount: uint` | Join DAO by contributing STX, receive eco-tokens |
| `vote` | `proposal-id: uint, vote-for: bool, amount: uint` | Cast vote on active proposal |
| `fund-initiative` | `initiative-id: uint, amount: uint` | Directly fund an initiative |

#### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title, description, proposal-type, target-initiative, funding-amount` | Create new governance proposal |
| `execute-proposal` | `proposal-id: uint` | Execute passed proposal after voting period |

#### Initiative Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-initiative` | `name, description, funding-goal` | Register new green initiative |

#### Oracle Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-impact-metrics` | `initiative-id, carbon-reduction, trees, water, biodiversity` | Submit verified environmental metrics |

#### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `authorize-oracle` | `oracle: principal` | Grant oracle permissions (owner only) |
| `revoke-oracle` | `oracle: principal` | Revoke oracle permissions (owner only) |
| `set-proposal-threshold` | `new-threshold: uint` | Update minimum tokens for proposals (owner only) |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-proposal` | `proposal data` | Get proposal details by ID |
| `get-initiative` | `initiative data` | Get initiative details by ID |
| `get-impact-metrics` | `metrics data` | Get impact metrics for initiative |
| `get-member` | `member data` | Get member participation stats |
| `get-vote` | `vote data` | Get vote details for proposal/voter |
| `get-funding-allocation` | `uint` | Get funding amount from specific funder |
| `is-oracle-authorized` | `bool` | Check oracle authorization status |
| `get-proposal-count` | `uint` | Get total number of proposals |
| `get-initiative-count` | `uint` | Get total number of initiatives |
| `get-treasury-balance` | `uint` | Get current treasury balance |
| `get-total-supply` | `uint` | Get total eco-token supply |
| `get-token-balance` | `uint` | Get token balance for address |
| `is-proposal-active` | `bool` | Check if proposal is active and within voting period |
| `get-voting-power` | `uint` | Get voting power in basis points (100 = 1%) |

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet and ensure testnet STX balance

2. Update `Clarinet.toml` with deployment settings:
```toml
[project]
name = "EcoDAO"

[[project.requirements]]
contract_id = "SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE.sip-010-trait-ft-standard"
```

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Ensure mainnet STX balance for deployment fees

2. Review and audit contract code

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Setup

1. **Authorize Oracles**: Contract owner must authorize trusted oracle addresses:
```clarity
(contract-call? .EcoDAO authorize-oracle 'SP1ORACLE...)
```

2. **Configure Threshold**: Optionally adjust proposal threshold:
```clarity
(contract-call? .EcoDAO set-proposal-threshold u500000)
```

3. **Initial Funding**: Seed treasury through `join-dao` calls

## Security Notes

### Access Control
- Contract owner has exclusive rights to authorize/revoke oracles and modify proposal thresholds
- Only authorized oracles can submit impact metrics
- Proposal creation requires minimum token holdings to prevent spam

### Voting Security
- One vote per address per proposal (double-voting prevention)
- Votes are weighted by token amount, not count
- Voting period is enforced at the block level
- Proposals cannot be executed until voting period ends

### Treasury Protection
- Funds can only be disbursed through passed proposals meeting quorum
- Direct initiative funding is separate from treasury allocations
- All fund transfers use checked arithmetic

### Oracle Trust Model
- Impact metrics rely on authorized oracle submissions
- Oracle authorization is centralized to contract owner
- Consider implementing multi-oracle consensus for production

### Recommendations
1. **Audit**: Have the contract professionally audited before mainnet deployment
2. **Timelock**: Consider adding timelock delays for administrative functions
3. **Multi-sig**: Implement multi-signature requirements for critical operations
4. **Oracle Decentralization**: Use multiple oracles with aggregation for impact metrics
5. **Emergency Functions**: Consider adding emergency pause/upgrade mechanisms
6. **Token Locking**: Consider implementing vote-locking to prevent vote manipulation

### Known Limitations
- No delegation mechanism for voting power
- No proposal cancellation function
- Single owner admin model
- Oracle metrics are trusted without on-chain verification

## License

MIT License - See LICENSE file for details.

---

Built on Stacks | Powered by Clarity
