# AppraisalProtocol

A decentralized arbitration infrastructure for resolving real estate appraisal disputes on the Stacks blockchain. This smart contract enables property owners to challenge appraisals through a transparent, validator-based system with immutable evidence submission for taxation equity determination.

## Overview

AppraisalProtocol provides a fair and transparent mechanism for disputing real estate appraisals that affect property tax assessments. The system leverages expert validators who stake STX tokens and review evidence to reach consensus on accurate property valuations, ensuring taxation equity and accountability in the appraisal process.

## Features

- **Validator Network**: Stake-based registration system for expert validators with reputation tracking
- **Dispute Management**: Create and manage property appraisal disputes with comprehensive tracking
- **Immutable Evidence**: Submit and link permanent evidence (documents, photos, assessments, comparables) to disputes
- **Voting System**: Validators submit appraisal votes with rationale for transparent decision-making
- **Consensus Resolution**: Automated dispute resolution based on validator consensus
- **Taxation Equity Tracking**: Record outcomes with adjustment percentages for tax base modifications
- **Reputation System**: Track validator performance and case review history
- **Access Control**: Role-based permissions for validators, complainants, and contract owner

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0

### Contract Constants
- **Minimum Validator Stake**: 1,000,000 microSTX (1 STX)
- **Default Dispute Fee**: 100,000 microSTX (0.1 STX)

### Error Codes
- `u100` - Not authorized
- `u101` - Dispute not found
- `u102` - Already registered
- `u103` - Not a validator
- `u104` - Dispute closed
- `u105` - Invalid status
- `u106` - Already voted
- `u107` - Insufficient stake
- `u108` - Evidence not found
- `u109` - Invalid appraisal

### Data Structures

#### Validators
```clarity
{
  stake: uint,
  reputation-score: uint,
  cases-reviewed: uint,
  active: bool,
  joined-at: uint
}
```

#### Disputes
```clarity
{
  property-id: string-ascii,
  complainant: principal,
  disputed-appraisal: uint,
  claimed-appraisal: uint,
  status: string-ascii,  // "open", "voting", "resolved", "closed"
  created-at: uint,
  resolved-at: optional uint,
  final-appraisal: optional uint,
  validator-count: uint
}
```

#### Evidence
```clarity
{
  dispute-id: uint,
  submitter: principal,
  evidence-hash: buff 32,
  description: string-utf8,
  submitted-at: uint,
  evidence-type: string-ascii  // "photo", "document", "assessment", "comparable"
}
```

#### Votes
```clarity
{
  appraisal-vote: uint,
  rationale-hash: buff 32,
  voted-at: uint
}
```

#### Dispute Outcomes
```clarity
{
  original-tax-base: uint,
  adjusted-tax-base: uint,
  adjustment-percentage: int,
  validators-consensus: uint
}
```

## Installation

### Prerequisites
- Node.js v16 or higher
- Clarinet CLI
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AppraisalProtocol
```

2. Install dependencies:
```bash
cd AppraisalProtocol_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Register as a Validator

```clarity
;; Register with minimum stake
(contract-call? .AppraisalProtocol register-validator u1000000)
```

### Create a Dispute

```clarity
;; Create dispute for property with ID "PROP-12345"
;; Disputed appraisal: 500,000 microSTX
;; Claimed appraisal: 400,000 microSTX
(contract-call? .AppraisalProtocol create-dispute
  "PROP-12345"
  u500000
  u400000)
```

### Submit Evidence

```clarity
;; Submit evidence for dispute #1
;; Evidence hash (IPFS hash or similar)
(contract-call? .AppraisalProtocol submit-evidence
  u1
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  u"Comparable property sales in neighborhood showing lower values"
  "comparable")
```

### Submit Validator Vote

```clarity
;; Validator votes on dispute #1
;; Vote: 420,000 microSTX appraisal
(contract-call? .AppraisalProtocol submit-vote
  u1
  u420000
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890)
```

### Resolve Dispute

```clarity
;; Resolve dispute #1 (requires minimum 3 validator votes)
(contract-call? .AppraisalProtocol resolve-dispute u1)
```

### Query Functions

```clarity
;; Get validator information
(contract-call? .AppraisalProtocol get-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get dispute details
(contract-call? .AppraisalProtocol get-dispute u1)

;; Get evidence details
(contract-call? .AppraisalProtocol get-evidence u1)

;; Check if evidence is linked to dispute
(contract-call? .AppraisalProtocol is-evidence-linked u1 u1)

;; Get validator vote
(contract-call? .AppraisalProtocol get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get dispute outcome
(contract-call? .AppraisalProtocol get-dispute-outcome u1)

;; Check if validator is active
(contract-call? .AppraisalProtocol is-active-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get current dispute fee
(contract-call? .AppraisalProtocol get-dispute-fee)
```

## Contract Functions Documentation

### Public Functions

#### `register-validator`
Registers the caller as a validator with required stake.

**Parameters:**
- `stake-amount` (uint): Amount of microSTX to stake (minimum 1,000,000)

**Returns:** `(response bool uint)`

**Requirements:**
- Stake amount must be >= MIN-VALIDATOR-STAKE
- Caller must not already be registered

---

#### `deactivate-validator`
Deactivates the calling validator (can be reactivated later).

**Parameters:** None

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be a registered validator

---

#### `create-dispute`
Creates a new appraisal dispute for a property.

**Parameters:**
- `property-id` (string-ascii 64): Unique property identifier
- `disputed-appraisal` (uint): Current appraisal value being disputed
- `claimed-appraisal` (uint): Appraisal value claimed by complainant

**Returns:** `(response uint uint)` - Returns the new dispute ID

**Requirements:**
- Both appraisal values must be greater than 0
- Dispute fee required (in production implementation)

---

#### `submit-evidence`
Submits immutable evidence for a dispute.

**Parameters:**
- `dispute-id` (uint): ID of the dispute
- `evidence-hash` (buff 32): Hash of evidence (IPFS or similar)
- `description` (string-utf8 256): Description of evidence
- `evidence-type` (string-ascii 20): Type: "photo", "document", "assessment", or "comparable"

**Returns:** `(response uint uint)` - Returns the new evidence ID

**Requirements:**
- Dispute must exist
- Dispute must not be closed

---

#### `submit-vote`
Validator submits their appraisal vote for a dispute.

**Parameters:**
- `dispute-id` (uint): ID of the dispute
- `appraisal-vote` (uint): Validator's appraised value
- `rationale-hash` (buff 32): Hash of rationale document

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be an active validator
- Dispute status must be "open" or "voting"
- Validator must not have already voted
- Appraisal vote must be greater than 0

---

#### `resolve-dispute`
Resolves a dispute based on validator votes and calculates final appraisal.

**Parameters:**
- `dispute-id` (uint): ID of the dispute to resolve

**Returns:** `(response uint uint)` - Returns final appraisal value

**Requirements:**
- Caller must be contract owner or complainant
- Dispute status must be "voting"
- Minimum 3 validators must have voted

---

#### `close-dispute`
Administratively closes a dispute (owner only).

**Parameters:**
- `dispute-id` (uint): ID of the dispute to close

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be contract owner

---

#### `set-dispute-fee`
Updates the dispute creation fee (owner only).

**Parameters:**
- `new-fee` (uint): New fee amount in microSTX

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be contract owner

---

### Read-Only Functions

#### `get-validator`
Retrieves validator information.

**Parameters:**
- `validator` (principal): Validator's principal address

**Returns:** `(response (optional validator-data) uint)`

---

#### `get-dispute`
Retrieves dispute details.

**Parameters:**
- `dispute-id` (uint): Dispute ID

**Returns:** `(response (optional dispute-data) uint)`

---

#### `get-evidence`
Retrieves evidence details.

**Parameters:**
- `evidence-id` (uint): Evidence ID

**Returns:** `(response (optional evidence-data) uint)`

---

#### `is-evidence-linked`
Checks if evidence is linked to a dispute.

**Parameters:**
- `dispute-id` (uint): Dispute ID
- `evidence-id` (uint): Evidence ID

**Returns:** `(response bool uint)`

---

#### `get-vote`
Retrieves a validator's vote on a dispute.

**Parameters:**
- `dispute-id` (uint): Dispute ID
- `validator` (principal): Validator's principal address

**Returns:** `(response (optional vote-data) uint)`

---

#### `get-dispute-outcome`
Retrieves the outcome record for a resolved dispute.

**Parameters:**
- `dispute-id` (uint): Dispute ID

**Returns:** `(response (optional outcome-data) uint)`

---

#### `is-active-validator`
Checks if a principal is an active validator.

**Parameters:**
- `validator` (principal): Principal to check

**Returns:** `(response bool uint)`

---

#### `get-dispute-fee`
Returns the current dispute creation fee.

**Parameters:** None

**Returns:** `(response uint uint)`

---

#### `get-next-dispute-id`
Returns the next dispute ID that will be assigned.

**Parameters:** None

**Returns:** `(response uint uint)`

---

#### `get-next-evidence-id`
Returns the next evidence ID that will be assigned.

**Parameters:** None

**Returns:** `(response uint uint)`

---

## Deployment Guide

### Local Deployment (Clarinet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .AppraisalProtocol register-validator u1000000)
```

### Testnet Deployment

1. Configure your Clarinet.toml with testnet settings

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Thoroughly test on testnet first

2. Configure mainnet deployment settings:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify contract deployment on Stacks Explorer

## Workflow

### Typical Dispute Resolution Flow

1. **Validator Registration**
   - Validators register with minimum stake
   - System tracks reputation and case history

2. **Dispute Creation**
   - Property owner creates dispute with property ID and appraisal values
   - Dispute fee paid (in production)
   - Dispute status set to "open"

3. **Evidence Submission**
   - Complainant submits supporting evidence (photos, documents, comparable sales)
   - Evidence stored immutably with IPFS hashes
   - Evidence linked to dispute

4. **Validator Review**
   - Active validators review evidence
   - Validators submit appraisal votes with rationale
   - Dispute status changes to "voting"
   - Validator case count incremented

5. **Consensus & Resolution**
   - After minimum 3 validators vote, dispute can be resolved
   - Final appraisal calculated from validator votes
   - Dispute outcome recorded with tax base adjustments
   - Dispute status set to "resolved"

6. **Outcome Tracking**
   - Original vs adjusted tax base recorded
   - Adjustment percentage calculated
   - Validator consensus percentage tracked
   - Data available for taxation equity analysis

## Security Notes

### Current Implementation

- **Stake Mechanism**: Validators must stake minimum 1 STX to participate, creating economic incentive for honest behavior
- **Immutable Evidence**: Once submitted, evidence cannot be modified or deleted
- **Access Control**: Functions restricted by role (validator, complainant, owner)
- **Vote Integrity**: Validators can only vote once per dispute
- **Status Validation**: State transitions are validated to prevent invalid operations

### Production Considerations

1. **Stake Collection**: Current implementation doesn't actually transfer STX tokens. Production version should:
   - Transfer stake from validator to contract using `stx-transfer?`
   - Lock stake until validator deactivates
   - Implement slashing for malicious behavior

2. **Fee Collection**: Implement actual dispute fee collection:
   - Use `stx-transfer?` to collect fees from dispute creators
   - Distribute fees to validators or treasury

3. **Vote Calculation**: Current resolution uses simplified logic. Production should:
   - Implement weighted average of validator votes
   - Consider validator reputation scores
   - Handle outlier detection
   - Calculate actual consensus percentage

4. **Validator Slashing**: Implement penalties for:
   - Malicious voting patterns
   - Collusion detection
   - Inactive validators

5. **Evidence Verification**: Consider adding:
   - Off-chain verification of evidence authenticity
   - Evidence format validation
   - Maximum evidence size limits

6. **Governance**: Implement mechanisms for:
   - Updating minimum stake requirements
   - Adjusting consensus thresholds
   - Validator reputation adjustments
   - Dispute fee modifications

7. **Time Locks**: Add time-based constraints:
   - Voting periods with deadlines
   - Evidence submission windows
   - Automatic dispute closure after inactivity

8. **Oracle Integration**: Consider integration with:
   - Property data oracles
   - Market value feeds
   - Comparable sales databases

### Audit Recommendations

Before mainnet deployment:
- Complete formal security audit
- Comprehensive unit test coverage
- Integration testing with real stake transfers
- Economic model validation
- Game theory analysis for validator incentives

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Contact

For questions or issues, please open a GitHub issue in the repository.
