# VisualDAO

A decentralized autonomous organization for collective visual creation governance on the Stacks blockchain. VisualDAO enables aesthetic selection and creative initiative awards through portfolio-based evaluation and reputation-weighted voting.

## Overview

VisualDAO is a smart contract platform that empowers creative communities to evaluate visual works, build reputations, and collectively fund creative initiatives. The system uses a reputation-based governance model where users earn credibility through quality submissions and community participation.

## Features

### Portfolio Management
- Submit visual creations with IPFS-based storage
- Link artworks with metadata including title and description
- Track portfolio ownership and submission history
- Community-driven rating system on a 1-10 scale

### Reputation System
- User registration with initial reputation score
- Reputation increases through high-quality submissions (ratings of 7 or higher)
- Reputation earned through successful proposal awards
- Reputation-weighted voting power in governance decisions

### Governance Proposals
- Create proposals for creative initiative awards
- Link proposals to specific portfolio pieces
- Reputation-weighted voting mechanism
- Automatic execution after voting period
- Transparent vote tracking and proposal status

### Rating and Evaluation
- Portfolio rating system with score aggregation
- Average rating calculation for artworks
- Prevention of duplicate ratings and self-rating
- Minimum reputation requirements for participation

## Technical Specifications

### Blockchain Platform
- **Chain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0

### Key Parameters
- **Minimum Reputation to Propose**: 10
- **Minimum Reputation to Vote**: 5
- **Proposal Duration**: 1440 blocks (approximately 10 days)
- **Rating Scale**: 1-10
- **Initial User Reputation**: 1

### Data Structures

#### User Reputation
Maps each principal to their reputation score.

#### Portfolios
Stores visual creation submissions with:
- Creator principal
- Title (max 50 ASCII characters)
- Description (max 500 UTF-8 characters)
- IPFS hash (64 characters)
- Creation timestamp
- Total score and vote count

#### Proposals
Governance proposals containing:
- Proposer principal
- Title and description
- Linked portfolio ID
- Award amount
- Vote counts (both raw and weighted)
- Time boundaries (start and end blocks)
- Execution status

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for additional tooling)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd VisualDAO
```

2. Navigate to the contract directory:
```bash
cd VisualDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### User Registration

Register a new user to receive initial reputation:

```clarity
(contract-call? .VisualDAO register-user)
```

### Submit Portfolio

Submit a visual creation to your portfolio:

```clarity
(contract-call? .VisualDAO submit-portfolio
    "Sunset Landscape"
    "A vibrant digital painting of a coastal sunset"
    "QmXnnyufdzAWL5CqZ2RnSNgPbvCc1ALT73s6epPrRnZ1Xy")
```

### Rate Portfolio

Rate another user's portfolio piece (1-10 scale):

```clarity
(contract-call? .VisualDAO rate-portfolio u1 u9)
```

### Create Proposal

Propose a creative initiative award:

```clarity
(contract-call? .VisualDAO create-proposal
    "Award for Outstanding Digital Art"
    "Recognizing exceptional quality and innovation in portfolio piece #1"
    u1
    u50)
```

### Vote on Proposal

Cast a reputation-weighted vote on a proposal:

```clarity
(contract-call? .VisualDAO vote-on-proposal u1 true)
```

### Execute Proposal

Execute a proposal after the voting period ends:

```clarity
(contract-call? .VisualDAO execute-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### register-user
```clarity
(define-public (register-user))
```
Initializes a new user with starting reputation of 1. Returns error if user already exists.

**Returns**: `(ok true)` on success

**Errors**:
- `err-already-exists (u103)`: User already registered

#### submit-portfolio
```clarity
(define-public (submit-portfolio
    (title (string-ascii 50))
    (description (string-utf8 500))
    (ipfs-hash (string-ascii 64))))
```
Submits a new portfolio piece with IPFS reference.

**Parameters**:
- `title`: Portfolio piece title (1-50 characters)
- `description`: Detailed description (up to 500 characters)
- `ipfs-hash`: IPFS content identifier (64 characters)

**Returns**: `(ok portfolio-id)` with the new portfolio ID

**Errors**:
- `err-invalid-input (u104)`: Empty title or IPFS hash

#### rate-portfolio
```clarity
(define-public (rate-portfolio
    (portfolio-id uint)
    (rating uint)))
```
Rates a portfolio piece on a 1-10 scale. High ratings (7+) increase creator reputation.

**Parameters**:
- `portfolio-id`: ID of the portfolio to rate
- `rating`: Score from 1 to 10

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-found (u101)`: Portfolio doesn't exist
- `err-invalid-input (u104)`: Rating outside 1-10 range
- `err-insufficient-reputation (u105)`: Rater has less than minimum reputation
- `err-already-voted (u106)`: User already rated this portfolio
- `err-unauthorized (u102)`: Cannot rate own portfolio

#### create-proposal
```clarity
(define-public (create-proposal
    (title (string-ascii 50))
    (description (string-utf8 500))
    (portfolio-id uint)
    (award-amount uint)))
```
Creates a governance proposal for a creative initiative award.

**Parameters**:
- `title`: Proposal title (1-50 characters)
- `description`: Detailed description (up to 500 characters)
- `portfolio-id`: Referenced portfolio piece
- `award-amount`: Reputation points to award if passed

**Returns**: `(ok proposal-id)` with the new proposal ID

**Errors**:
- `err-insufficient-reputation (u105)`: Proposer has less than minimum reputation
- `err-not-found (u101)`: Referenced portfolio doesn't exist
- `err-invalid-input (u104)`: Empty title

#### vote-on-proposal
```clarity
(define-public (vote-on-proposal
    (proposal-id uint)
    (vote-for bool)))
```
Casts a reputation-weighted vote on an active proposal.

**Parameters**:
- `proposal-id`: ID of the proposal
- `vote-for`: true for support, false for opposition

**Returns**: `(ok true)` on success

**Errors**:
- `err-not-found (u101)`: Proposal doesn't exist
- `err-insufficient-reputation (u105)`: Voter has less than minimum reputation
- `err-already-voted (u106)`: User already voted on this proposal
- `err-proposal-closed (u107)`: Voting period ended or proposal executed

#### execute-proposal
```clarity
(define-public (execute-proposal
    (proposal-id uint)))
```
Executes a proposal after the voting period ends. Awards reputation if passed.

**Parameters**:
- `proposal-id`: ID of the proposal to execute

**Returns**: `(ok { executed: bool, passed: bool })` with execution results

**Errors**:
- `err-not-found (u101)`: Proposal doesn't exist
- `err-proposal-closed (u107)`: Voting period not ended
- `err-already-exists (u103)`: Proposal already executed

### Read-Only Functions

#### get-user-reputation
```clarity
(define-read-only (get-user-reputation (user principal)))
```
Returns the reputation score for a given user.

**Returns**: `(ok uint)` with reputation value (0 if unregistered)

#### get-portfolio
```clarity
(define-read-only (get-portfolio (portfolio-id uint)))
```
Retrieves complete portfolio details.

**Returns**: `(ok (optional portfolio-data))`

#### get-portfolio-average
```clarity
(define-read-only (get-portfolio-average (portfolio-id uint)))
```
Calculates average rating for a portfolio piece.

**Returns**: `(ok (optional uint))` with average rating or none if unrated

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves complete proposal details.

**Returns**: `(ok (optional proposal-data))`

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Gets a specific user's vote on a proposal.

**Returns**: `(ok (optional { vote: bool, weight: uint }))`

#### get-portfolio-rating
```clarity
(define-read-only (get-portfolio-rating (portfolio-id uint) (rater principal)))
```
Retrieves a user's rating for a specific portfolio.

**Returns**: `(ok (optional uint))`

#### is-proposal-active
```clarity
(define-read-only (is-proposal-active (proposal-id uint)))
```
Checks if a proposal is currently accepting votes.

**Returns**: `(ok bool)` indicating active status

#### get-proposal-nonce
```clarity
(define-read-only (get-proposal-nonce))
```
Returns the current proposal counter.

**Returns**: `(ok uint)`

#### get-portfolio-nonce
```clarity
(define-read-only (get-portfolio-nonce))
```
Returns the current portfolio counter.

**Returns**: `(ok uint)`

## Deployment Guide

### Local Deployment (Testnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .VisualDAO register-user)
```

### Mainnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Review and execute deployment:
```bash
clarinet deployment apply --mainnet
```

### Post-Deployment Verification

Verify contract deployment:
```bash
clarinet run --mainnet
```

Test basic functions:
```clarity
;; Check contract is accessible
(contract-call? .VisualDAO get-proposal-nonce)
```

## Security Notes

### Access Control
- Contract owner is set at deployment and immutable
- Self-rating is prevented to avoid reputation manipulation
- Duplicate votes and ratings are blocked

### Reputation Safeguards
- Minimum reputation thresholds prevent spam
- Reputation cannot be decreased (only increased)
- Initial reputation is minimal to prevent sybil attacks

### Voting Security
- Votes are weighted by reputation to prevent sybil attacks
- Proposals have fixed duration to prevent indefinite voting
- Double voting is prevented through vote tracking
- Proposals can only be executed once

### Known Limitations
- No token transfers (reputation-only awards)
- No dispute resolution mechanism for controversial proposals
- Portfolio pieces cannot be updated after submission
- Reputation is non-transferable and bound to principal

### Best Practices
- Always verify IPFS hashes before rating portfolios
- Review proposal details and linked portfolios before voting
- Monitor active proposals within the voting window
- Register users before attempting other operations
- Ensure sufficient reputation before creating proposals

### Audit Status
This contract has not undergone a formal security audit. Use at your own risk in production environments.

## License

This project is provided as-is for educational and development purposes.

## Contributing

Contributions are welcome. Please ensure all changes pass Clarity checks and include appropriate test coverage.

## Support

For questions, issues, or feature requests, please open an issue in the repository.
