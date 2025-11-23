# DevScore

A developer reputation oracle for smart contract creators on the Stacks blockchain. DevScore tracks deployment history, security audits passed, and bug bounty responses with multi-layered verification to establish trustworthy reputation scores for blockchain developers.

## Overview

DevScore provides a decentralized reputation system that allows smart contract developers to build verifiable on-chain credentials based on their deployment activity, security audit results, and bug bounty responsiveness. The system uses a weighted scoring mechanism with verification layers to ensure data integrity.

## Features

- **Developer Registration**: On-chain registration system for developers to create reputation profiles
- **Deployment Tracking**: Record and verify smart contract deployments across networks
- **Security Audit Records**: Track security audits with pass/fail status and severity metrics
- **Bug Bounty Management**: Record bug bounty responses including resolution time and severity
- **Reputation Scoring**: Automated calculation of reputation scores using weighted metrics
- **Multi-Layer Verification**: Authorized verifiers can validate deployment, audit, and bounty records
- **Role-Based Access Control**: Admin and verifier roles for governance and validation
- **Developer Indexing**: Efficient lookup of developer activities via indexed mappings

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0

### Reputation Score Calculation

The reputation score is calculated using the following weighted formula:

```
Reputation Score = (Deployments × 10) + (Audits Passed × 50) + (Bounties Resolved × 30)
```

**Scoring Weights:**
- Deployment Weight: 10 points per verified deployment
- Audit Weight: 50 points per passed security audit
- Bounty Response Weight: 30 points per resolved bug bounty

### Data Structures

**Developer Profile:**
- Registered block height
- Total deployments
- Total audits passed
- Total bounties resolved
- Reputation score
- Active status

**Deployment Record:**
- Developer principal
- Contract ID (256 char max)
- Deployment block height
- Network identifier (20 char max)
- Verification status and verifier

**Security Audit Record:**
- Developer principal
- Contract ID
- Auditor name (100 char max)
- Audit date
- Pass/fail status
- Severity issues count
- Verification status and verifier

**Bug Bounty Response:**
- Developer principal
- Bounty platform (100 char max)
- Response time in hours
- Severity level (20 char max)
- Resolution status
- Resolution date
- Verification status and verifier

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-DEVELOPER-NOT-FOUND | Developer profile does not exist |
| u102 | ERR-ALREADY-REGISTERED | Developer already registered |
| u103 | ERR-INVALID-SCORE | Invalid reputation score |
| u104 | ERR-AUDIT-NOT-FOUND | Audit record not found |
| u105 | ERR-DEPLOYMENT-NOT-FOUND | Deployment record not found |
| u106 | ERR-BOUNTY-NOT-FOUND | Bounty record not found |
| u107 | ERR-INVALID-VERIFIER | Verifier not authorized |
| u108 | ERR-ALREADY-VERIFIED | Record already verified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js v18 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DevScore
```

2. Install dependencies:
```bash
cd DevScore_contract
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

### Register as a Developer

```clarity
(contract-call? .DevScore register-developer)
```

### Add a Deployment Record

```clarity
(contract-call? .DevScore add-deployment
    "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-contract"
    "mainnet")
```

### Add a Security Audit

```clarity
(contract-call? .DevScore add-security-audit
    "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-contract"
    "Acme Security Auditors"
    true  ;; passed
    u2)   ;; severity issues found
```

### Add a Bug Bounty Response

```clarity
(contract-call? .DevScore add-bounty-response
    "HackerOne"
    u24   ;; response time in hours
    "high"
    true) ;; resolved
```

### Verify Records (Verifiers Only)

```clarity
;; Verify a deployment
(contract-call? .DevScore verify-deployment u1)

;; Verify an audit
(contract-call? .DevScore verify-audit u1)

;; Verify a bounty response
(contract-call? .DevScore verify-bounty u1)
```

### Query Developer Information

```clarity
;; Get developer profile
(contract-call? .DevScore get-developer-profile 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get reputation score
(contract-call? .DevScore get-reputation-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get specific deployment
(contract-call? .DevScore get-deployment u1)

;; Get developer's deployment by index
(contract-call? .DevScore get-developer-deployment
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u0)
```

### Administrative Functions

```clarity
;; Add a verifier (admin only)
(contract-call? .DevScore add-verifier
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    u2) ;; ROLE-VERIFIER

;; Remove a verifier (admin only)
(contract-call? .DevScore remove-verifier
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Contract Functions Documentation

### Public Functions

#### Developer Management

**`register-developer`**
- **Description**: Register a new developer profile
- **Parameters**: None (uses tx-sender)
- **Returns**: `(response bool uint)`
- **Authorization**: Any address (one-time registration)

**`update-reputation-score`**
- **Description**: Recalculate reputation score for a developer
- **Parameters**: `developer: principal`
- **Returns**: `(response bool uint)`
- **Authorization**: Any address
- **Note**: Called automatically after adding records

#### Activity Recording

**`add-deployment`**
- **Description**: Record a contract deployment
- **Parameters**:
  - `contract-id: (string-ascii 256)` - Full contract identifier
  - `network: (string-ascii 20)` - Network name (e.g., "mainnet", "testnet")
- **Returns**: `(response uint uint)` - Deployment ID
- **Authorization**: Registered developers only

**`add-security-audit`**
- **Description**: Record a security audit result
- **Parameters**:
  - `contract-id: (string-ascii 256)` - Contract identifier
  - `auditor: (string-ascii 100)` - Auditor name or organization
  - `passed: bool` - Audit pass status
  - `severity-issues: uint` - Number of severity issues found
- **Returns**: `(response uint uint)` - Audit ID
- **Authorization**: Registered developers only

**`add-bounty-response`**
- **Description**: Record a bug bounty response
- **Parameters**:
  - `bounty-platform: (string-ascii 100)` - Platform name
  - `response-time-hours: uint` - Response time in hours
  - `severity: (string-ascii 20)` - Severity level
  - `resolved: bool` - Resolution status
- **Returns**: `(response uint uint)` - Bounty ID
- **Authorization**: Registered developers only

#### Verification Functions

**`verify-deployment`**
- **Description**: Verify a deployment record
- **Parameters**: `deployment-id: uint`
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized verifiers only

**`verify-audit`**
- **Description**: Verify a security audit record
- **Parameters**: `audit-id: uint`
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized verifiers only

**`verify-bounty`**
- **Description**: Verify a bug bounty response
- **Parameters**: `bounty-id: uint`
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized verifiers only

#### Administrative Functions

**`add-verifier`**
- **Description**: Authorize a new verifier
- **Parameters**:
  - `verifier: principal` - Verifier address
  - `role: uint` - Role constant (ROLE-ADMIN or ROLE-VERIFIER)
- **Returns**: `(response bool uint)`
- **Authorization**: Admins only

**`remove-verifier`**
- **Description**: Deactivate a verifier
- **Parameters**: `verifier: principal`
- **Returns**: `(response bool uint)`
- **Authorization**: Admins only

### Read-Only Functions

**`get-developer-profile`**
- **Description**: Retrieve complete developer profile
- **Parameters**: `developer: principal`
- **Returns**: `(response (optional {...}) uint)`

**`get-reputation-score`**
- **Description**: Get reputation score for a developer
- **Parameters**: `developer: principal`
- **Returns**: `(response uint uint)`

**`get-deployment`**
- **Description**: Get deployment details by ID
- **Parameters**: `deployment-id: uint`
- **Returns**: `(response (optional {...}) uint)`

**`get-audit`**
- **Description**: Get audit details by ID
- **Parameters**: `audit-id: uint`
- **Returns**: `(response (optional {...}) uint)`

**`get-bounty`**
- **Description**: Get bounty details by ID
- **Parameters**: `bounty-id: uint`
- **Returns**: `(response (optional {...}) uint)`

**`get-developer-deployment`**
- **Description**: Get developer's deployment by index
- **Parameters**:
  - `developer: principal`
  - `index: uint`
- **Returns**: `(response (optional {...}) uint)`

**`get-developer-audit`**
- **Description**: Get developer's audit by index
- **Parameters**:
  - `developer: principal`
  - `index: uint`
- **Returns**: `(response (optional {...}) uint)`

**`get-developer-bounty`**
- **Description**: Get developer's bounty by index
- **Parameters**:
  - `developer: principal`
  - `index: uint`
- **Returns**: `(response (optional {...}) uint)`

**`is-verifier`**
- **Description**: Check if address is an active verifier
- **Parameters**: `address: principal`
- **Returns**: `bool`

**`is-admin`**
- **Description**: Check if address is an admin
- **Parameters**: `address: principal`
- **Returns**: `bool`

## Deployment Guide

### Local Deployment (Clarinet Console)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract DevScore ./contracts/DevScore.clar
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update network configuration for mainnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer

### Post-Deployment Setup

1. The contract deployer is automatically set as the first admin

2. Add authorized verifiers:
```clarity
(contract-call? .DevScore add-verifier <verifier-principal> u2)
```

3. Test basic functions with a test developer registration

## Security Notes

### Access Control

- **Contract Owner**: Automatically designated as admin upon deployment
- **Admins**: Can add/remove verifiers but cannot modify developer records
- **Verifiers**: Can verify records but cannot create or modify them
- **Developers**: Can only add their own records, cannot verify

### Best Practices

1. **Verifier Authorization**: Only authorize trusted entities as verifiers to maintain data integrity

2. **Immutable Records**: Once created, records cannot be modified, only verified. Ensure accuracy before submission.

3. **Verification Requirements**: Encourage developers to get records verified for higher credibility

4. **Score Manipulation**: The weighted scoring system is transparent and immutable. Monitor for potential gaming behaviors.

5. **Data Validation**: While the contract accepts string inputs, integrate off-chain validation for contract IDs and other identifiers

### Known Limitations

- Records cannot be deleted or modified after creation
- No built-in dispute resolution mechanism for incorrect records
- Reputation scores are cumulative and never decrease
- String length limits may truncate long identifiers
- No pagination for large result sets in read-only functions

### Audit Recommendations

Before production deployment:

1. Conduct comprehensive security audit of contract logic
2. Test all edge cases in scoring calculation
3. Verify access control mechanisms
4. Test gas costs for high-volume operations
5. Implement monitoring for verifier activities

## Development

### Project Structure

```
DevScore/
├── DevScore_contract/
│   ├── contracts/
│   │   └── DevScore.clar      # Main contract
│   ├── tests/                  # Test files
│   ├── package.json
│   └── tsconfig.json
└── README.md
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Enable watch mode for continuous testing:
```bash
npm run test:watch
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

**Note**: This is a reputation oracle system. Always verify the authenticity of data through the verification layer before making trust decisions based on reputation scores.
