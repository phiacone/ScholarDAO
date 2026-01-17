# ScholarDAO

A merit-based scholarship voting platform for educational awards built on the Stacks blockchain. ScholarDAO provides transparent evaluation through decentralized governance and token-locked fund distribution to qualified students.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Considerations](#security-considerations)
- [License](#license)

## Overview

ScholarDAO is a decentralized autonomous organization (DAO) designed to revolutionize scholarship distribution through blockchain technology. By leveraging Clarity smart contracts on the Stacks blockchain, ScholarDAO enables:

- Transparent and verifiable scholarship fund management
- Democratic voting on scholarship applications
- Merit-based evaluation with token-weighted governance
- Secure, trustless fund distribution to approved recipients

## Features

### Governance Token System
- Native `scholar-token` fungible token for governance participation
- Token locking mechanism to gain voting power
- Minimum 100 tokens required for voting eligibility

### DAO Membership
- Register as a DAO member with sufficient locked tokens
- Track member voting power and participation history
- Active/inactive member status management

### Student Registration and Verification
- Self-registration for students seeking scholarships
- Owner-controlled verification process for eligibility
- Track scholarship receipt history per student

### Scholarship Program Management
- DAO members can create scholarship programs
- Configurable scholarship amounts from treasury funds
- Automatic voting period of approximately 7 days (1008 blocks)

### Merit-Based Application System
- Verified students can apply with merit scores (0-100)
- Application descriptions for evaluation context
- One application per student per scholarship

### Token-Weighted Voting
- Vote weight proportional to locked tokens
- For/against voting on individual applications
- Double-voting prevention per application

### Treasury Management
- Community-funded treasury through STX contributions
- Automatic fund allocation upon scholarship approval
- Balance tracking and fund availability verification

### Transparent Fund Distribution
- Approved applicants can claim scholarship funds directly
- Automatic treasury deduction upon claim
- Single claim enforcement per approved application

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Token Standard | SIP-010 Fungible Token |
| Minimum Voting Tokens | 100 tokens |
| Voting Period | 1008 blocks (~7 days) |
| Contract Version | 1.0.0 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR_NOT_FOUND | Requested resource does not exist |
| u102 | ERR_ALREADY_EXISTS | Resource already exists (duplicate) |
| u103 | ERR_INVALID_AMOUNT | Invalid amount specified |
| u104 | ERR_VOTING_CLOSED | Voting period has ended |
| u105 | ERR_ALREADY_VOTED | User has already voted |
| u106 | ERR_INSUFFICIENT_TOKENS | Not enough tokens for operation |
| u107 | ERR_NOT_ELIGIBLE | User not eligible for action |
| u108 | ERR_SCHOLARSHIP_NOT_APPROVED | Scholarship application not approved |
| u109 | ERR_ALREADY_CLAIMED | Scholarship already claimed |
| u110 | ERR_INSUFFICIENT_FUNDS | Treasury lacks sufficient funds |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ScholarDAO.git
cd ScholarDAO
```

2. Install dependencies:
```bash
npm install
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Check contract syntax:
```bash
cd ScholarDAO_contract
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage

### Starting a Local Development Console

```bash
cd ScholarDAO_contract
clarinet console
```

### Example Workflow

#### 1. Mint Governance Tokens (Contract Owner)

```clarity
(contract-call? .ScholarDAO mint-tokens 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

#### 2. Lock Tokens for Voting Power

```clarity
(contract-call? .ScholarDAO lock-tokens u500)
```

#### 3. Register as DAO Member

```clarity
(contract-call? .ScholarDAO register-dao-member)
```

#### 4. Register as Student

```clarity
(contract-call? .ScholarDAO register-student)
```

#### 5. Verify Student (Contract Owner)

```clarity
(contract-call? .ScholarDAO verify-student 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

#### 6. Fund the Treasury

```clarity
(contract-call? .ScholarDAO fund-treasury u1000000)
```

#### 7. Create a Scholarship Program

```clarity
(contract-call? .ScholarDAO create-scholarship "Computer Science Excellence Award" "Annual scholarship for outstanding CS students" u500000)
```

#### 8. Apply for Scholarship (Verified Student)

```clarity
(contract-call? .ScholarDAO apply-for-scholarship u1 u85 "Dean's list student with 3.9 GPA, published research in ML")
```

#### 9. Vote on Application

```clarity
(contract-call? .ScholarDAO vote-on-application u1 true)
```

#### 10. Finalize Application (After Voting Period)

```clarity
(contract-call? .ScholarDAO finalize-application u1)
```

#### 11. Claim Scholarship (Approved Applicant)

```clarity
(contract-call? .ScholarDAO claim-scholarship u1)
```

## Contract Functions

### Public Functions

#### Token Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-tokens` | `recipient: principal, amount: uint` | Mint governance tokens (owner only) |
| `lock-tokens` | `amount: uint` | Lock tokens to gain voting power |
| `unlock-tokens` | `amount: uint` | Unlock tokens and withdraw voting power |

#### Membership

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-dao-member` | None | Register as DAO member (requires min tokens) |
| `register-student` | None | Register as scholarship-eligible student |
| `verify-student` | `student: principal` | Verify student eligibility (owner only) |

#### Treasury

| Function | Parameters | Description |
|----------|------------|-------------|
| `fund-treasury` | `amount: uint` | Contribute STX to treasury |

#### Scholarship Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-scholarship` | `name: string-ascii, description: string-ascii, amount: uint` | Create new scholarship program |
| `apply-for-scholarship` | `scholarship-id: uint, merit-score: uint, description: string-ascii` | Apply for a scholarship |
| `vote-on-application` | `application-id: uint, vote-for: bool` | Vote on scholarship application |
| `finalize-application` | `application-id: uint` | Finalize voting and determine approval |
| `claim-scholarship` | `application-id: uint` | Claim approved scholarship funds |
| `close-scholarship` | `scholarship-id: uint` | Close scholarship program (creator/owner) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-scholarship` | `scholarship-id: uint` | Scholarship details |
| `get-application` | `application-id: uint` | Application details |
| `get-student` | `student: principal` | Student registration details |
| `get-dao-member` | `member: principal` | DAO member details |
| `get-locked-balance` | `owner: principal` | Locked token balance |
| `get-treasury-balance` | None | Current treasury balance |
| `get-total-tokens-minted` | None | Total tokens minted |
| `has-voted` | `application-id: uint, voter: principal` | Check if user voted |
| `get-application-by-scholarship` | `scholarship-id: uint, applicant: principal` | Get application ID |
| `get-current-block` | None | Current Stacks block height |
| `is-voting-active` | `scholarship-id: uint` | Check if voting is open |
| `get-token-balance` | `owner: principal` | Get token balance for address |

## Deployment

### Testnet Deployment

1. Configure your Clarinet settings for testnet in `ScholarDAO_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
cd ScholarDAO_contract
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `ScholarDAO_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
cd ScholarDAO_contract
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. Mint initial governance tokens to founding members
2. Fund the treasury with initial capital
3. Register and verify initial student cohort
4. Create inaugural scholarship programs

## Security Considerations

### Access Control
- Contract owner has exclusive rights to mint tokens and verify students
- Only active DAO members can create scholarships and vote
- Only verified students can apply for scholarships
- Only approved applicants can claim their respective scholarships

### Token Security
- Tokens are burned when locked, preventing double-spending
- Minimum token threshold prevents Sybil attacks on voting
- Vote weight is snapshot at voting time via locked balance

### Financial Security
- Treasury balance checked before scholarship creation
- Fund availability verified before claim distribution
- Single claim enforcement prevents double-claiming

### Voting Integrity
- One vote per member per application enforced
- Voting period enforced via block height
- Vote finalization only available after voting period ends
- Transparent vote counting (for/against tallies stored on-chain)

### Best Practices
- Always verify student addresses through off-chain identity verification before on-chain verification
- Monitor treasury balance to ensure sufficient funds for active scholarships
- Review application merit scores and descriptions before voting
- Consider implementing time-locks for large treasury withdrawals in future versions

### Known Limitations
- No delegation mechanism for voting power
- Scholarship amount is fixed at creation time
- No partial fund claiming (all-or-nothing distribution)
- Merit scores are self-reported (requires off-chain verification)

## Project Structure

```
ScholarDAO/
├── README.md
├── ScholarDAO_contract/
│   ├── Clarinet.toml
│   ├── contracts/
│   │   └── ScholarDAO.clar
│   ├── settings/
│   ├── tests/
│   ├── package.json
│   ├── tsconfig.json
│   └── vitest.config.js
└── .gitignore
```

## License

This project is open source. Please refer to the LICENSE file for details.

---

Built with Clarity on Stacks
