# LawChain

A decentralized governance framework that codifies community laws into smart contracts, with structured voting, amendment, and enforcement systems built on the Stacks blockchain using Clarity.

## Overview

LawChain provides a transparent, immutable, and democratic platform for communities to propose, vote on, amend, and enforce laws through blockchain technology. The system ensures accountability, prevents double-voting, and maintains a complete audit trail of all governance activities.

## Features

- **Decentralized Governance**: Community-driven law proposal and voting system
- **Democratic Voting**: One-member-one-vote system with configurable quorum and approval thresholds
- **Law Amendment System**: Propose and vote on modifications to existing laws
- **Enforcement Tracking**: Record and resolve law enforcement actions on-chain
- **Transparent History**: Complete audit trail of all proposals, votes, and amendments
- **Membership Management**: Join governance with reputation tracking
- **Time-locked Voting**: Voting periods ensure adequate deliberation time
- **Category Organization**: Laws organized by categories for better management
- **Status Tracking**: Clear law lifecycle states (Proposed, Active, Repealed, Amended)

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 1440 blocks | Approximately 10 days |
| Quorum Percentage | 20% | Minimum participation required |
| Approval Threshold | 60% | Percentage of votes needed to pass |

### Law Status States

- **STATUS-PROPOSED (1)**: Law is under voting consideration
- **STATUS-ACTIVE (2)**: Law has been enacted and is enforceable
- **STATUS-REPEALED (3)**: Law failed to pass or was repealed
- **STATUS-AMENDED (4)**: Law has been modified through amendment

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized for this action |
| u101 | ERR-ALREADY-VOTED | User has already voted on this item |
| u102 | ERR-LAW-NOT-FOUND | Law ID does not exist |
| u103 | ERR-VOTING-CLOSED | Voting period has ended |
| u104 | ERR-VOTING-ACTIVE | Voting period is still active |
| u105 | ERR-INSUFFICIENT-VOTES | Not enough votes to pass |
| u106 | ERR-LAW-NOT-ACTIVE | Law is not in active status |
| u107 | ERR-INVALID-PARAMETERS | Invalid input parameters |
| u108 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u109 | ERR-ALREADY-ENFORCED | Action has already been enforced |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher, optional for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment and interaction)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/LawChain.git
cd LawChain
```

2. Navigate to the contract directory:
```bash
cd LawChain_contract
```

3. Install dependencies (if using npm):
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Joining the Governance System

Before participating in governance, users must join the system:

```clarity
;; Join governance to participate in voting
(contract-call? .LawChain join-governance)
```

### Proposing a New Law

Any governance member can propose a new law:

```clarity
;; Propose a new law
(contract-call? .LawChain propose-law
    "Data Privacy Protection"
    u"All community members have the right to data privacy. Personal information shall not be shared without explicit consent."
    "Privacy")
```

### Voting on a Law

Governance members can vote during the active voting period:

```clarity
;; Vote in favor of a law (law-id: 1)
(contract-call? .LawChain vote-on-law u1 true)

;; Vote against a law
(contract-call? .LawChain vote-on-law u1 false)
```

### Finalizing a Law

After the voting period ends, anyone can finalize the law:

```clarity
;; Finalize voting on law-id: 1
(contract-call? .LawChain finalize-law u1)
```

### Proposing an Amendment

Modify an existing active law:

```clarity
;; Propose amendment to law-id: 1
(contract-call? .LawChain propose-amendment
    u1
    u"All community members have the right to data privacy and security. Personal information shall not be shared or sold without explicit written consent.")
```

### Voting on an Amendment

```clarity
;; Vote on amendment proposal-id: 1
(contract-call? .LawChain vote-on-amendment u1 true)
```

### Executing an Amendment

After the voting period and approval:

```clarity
;; Execute approved amendment
(contract-call? .LawChain execute-amendment u1)
```

### Enforcing a Law

Record enforcement actions:

```clarity
;; Enforce law-id: 1 against a target address
(contract-call? .LawChain enforce-law
    u1
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u"Violation of data privacy policy detected on 2024-01-15")
```

### Resolving Enforcement

```clarity
;; Resolve an enforcement action
(contract-call? .LawChain resolve-enforcement
    u1
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Querying Information

```clarity
;; Get law details
(contract-call? .LawChain get-law u1)

;; Get amendment proposal
(contract-call? .LawChain get-amendment-proposal u1)

;; Check if user voted on law
(contract-call? .LawChain has-voted-on-law u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total laws
(contract-call? .LawChain get-total-laws)

;; Get total governance members
(contract-call? .LawChain get-total-members)

;; Get governance parameters
(contract-call? .LawChain get-governance-parameters)
```

## Contract Functions Documentation

### Public Functions

#### Governance Membership

**join-governance**
```clarity
(define-public (join-governance))
```
Registers the caller as a governance member. Members can propose laws, vote, and participate in enforcement.

Returns: `(ok true)` on success

#### Law Proposal & Voting

**propose-law**
```clarity
(define-public (propose-law (title (string-ascii 100)) (description (string-utf8 500)) (category (string-ascii 50))))
```
Creates a new law proposal. Only governance members can propose laws.

Parameters:
- `title`: Law title (max 100 ASCII characters)
- `description`: Detailed law description (max 500 UTF-8 characters)
- `category`: Law category (max 50 ASCII characters)

Returns: `(ok law-id)` with the new law ID

**vote-on-law**
```clarity
(define-public (vote-on-law (law-id uint) (vote-for bool)))
```
Casts a vote on a proposed law. Each member can vote once per law.

Parameters:
- `law-id`: ID of the law to vote on
- `vote-for`: true for approval, false for rejection

Returns: `(ok true)` on success

**finalize-law**
```clarity
(define-public (finalize-law (law-id uint)))
```
Finalizes voting and enacts or rejects the law based on quorum and approval threshold.

Parameters:
- `law-id`: ID of the law to finalize

Returns: `(ok {passed: bool, votes-for: uint, votes-against: uint})`

#### Amendment System

**propose-amendment**
```clarity
(define-public (propose-amendment (law-id uint) (new-description (string-utf8 500))))
```
Proposes an amendment to an existing active law.

Parameters:
- `law-id`: ID of the law to amend
- `new-description`: New law description

Returns: `(ok proposal-id)` with the new proposal ID

**vote-on-amendment**
```clarity
(define-public (vote-on-amendment (proposal-id uint) (vote-for bool)))
```
Votes on an amendment proposal.

Parameters:
- `proposal-id`: ID of the amendment proposal
- `vote-for`: true for approval, false for rejection

Returns: `(ok true)` on success

**execute-amendment**
```clarity
(define-public (execute-amendment (proposal-id uint)))
```
Executes an approved amendment after voting period ends.

Parameters:
- `proposal-id`: ID of the amendment to execute

Returns: `(ok true)` on success

#### Enforcement

**enforce-law**
```clarity
(define-public (enforce-law (law-id uint) (target principal) (reason (string-utf8 200))))
```
Records a law enforcement action against a target address.

Parameters:
- `law-id`: ID of the law being enforced
- `target`: Principal address of the enforcement target
- `reason`: Reason for enforcement (max 200 UTF-8 characters)

Returns: `(ok true)` on success

**resolve-enforcement**
```clarity
(define-public (resolve-enforcement (law-id uint) (enforcer principal) (target principal)))
```
Marks an enforcement action as resolved. Only the enforcer or contract owner can resolve.

Parameters:
- `law-id`: ID of the law
- `enforcer`: Principal who initiated enforcement
- `target`: Principal who was targeted

Returns: `(ok true)` on success

### Read-Only Functions

**get-law**
```clarity
(define-read-only (get-law (law-id uint)))
```
Retrieves full details of a law.

**get-amendment-proposal**
```clarity
(define-read-only (get-amendment-proposal (proposal-id uint)))
```
Retrieves amendment proposal details.

**get-voting-period**
```clarity
(define-read-only (get-voting-period (law-id uint)))
```
Gets the voting period start and end blocks for a law.

**is-governance-member**
```clarity
(define-read-only (is-governance-member (address principal)))
```
Checks if an address is an active governance member.

**get-member-info**
```clarity
(define-read-only (get-member-info (address principal)))
```
Retrieves governance member information including join date and reputation.

**has-voted-on-law**
```clarity
(define-read-only (has-voted-on-law (law-id uint) (voter principal)))
```
Checks if a voter has already voted on a specific law.

**has-voted-on-amendment**
```clarity
(define-read-only (has-voted-on-amendment (proposal-id uint) (voter principal)))
```
Checks if a voter has already voted on an amendment proposal.

**get-enforcement-action**
```clarity
(define-read-only (get-enforcement-action (law-id uint) (enforcer principal) (target principal)))
```
Retrieves enforcement action details.

**get-total-laws**
```clarity
(define-read-only (get-total-laws))
```
Returns the total number of laws proposed.

**get-total-proposals**
```clarity
(define-read-only (get-total-proposals))
```
Returns the total number of amendment proposals.

**get-total-members**
```clarity
(define-read-only (get-total-members))
```
Returns the total number of governance members.

**get-governance-parameters**
```clarity
(define-read-only (get-governance-parameters))
```
Returns the governance configuration parameters (voting period, quorum, threshold).

## Deployment Guide

### Local Deployment (Testnet)

1. Configure your deployment in `Clarinet.toml`:
```toml
[contracts.LawChain]
path = 'contracts/LawChain.clar'
clarity_version = 3
epoch = 'latest'
```

2. Start local development environment:
```bash
clarinet console
```

3. Deploy in the console:
```clarity
::deploy
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

4. Verify the deployment:
```bash
clarinet deployment verify --mainnet
```

## Security Notes

### Best Practices

1. **Access Control**: Only governance members can participate in voting and enforcement
2. **Double-Voting Prevention**: Contract prevents users from voting multiple times on the same law or amendment
3. **Time Locks**: Voting periods are enforced at the blockchain level
4. **Immutable Records**: All votes and enforcement actions are permanently recorded on-chain
5. **Quorum Requirements**: Laws must meet minimum participation thresholds
6. **Approval Thresholds**: Super-majority (60%) required for law passage

### Security Considerations

1. **Contract Owner Privileges**: The contract owner (deployer) has special privileges for resolving enforcement actions. This should be a multi-sig wallet or DAO in production.

2. **Voting Period**: The 1440-block voting period (~10 days) is hardcoded. Consider if this duration is appropriate for your community.

3. **No Withdrawal Mechanism**: Once the contract is deployed, there is no way to withdraw or modify governance parameters. Ensure parameters are correct before deployment.

4. **Reputation System**: The reputation field in governance members is currently tracked but not utilized. Future versions may integrate reputation-weighted voting.

5. **Enforcement Limitations**: Enforcement actions are recorded on-chain but do not automatically execute penalties. External systems must monitor and respond to enforcement events.

6. **Gas Costs**: Complex operations may consume significant transaction fees. Monitor gas costs, especially for finalization operations.

7. **Frontend Integration**: This contract requires a frontend application to make governance accessible to non-technical users.

### Audit Recommendations

Before mainnet deployment:
- Conduct comprehensive security audit by qualified Clarity auditors
- Perform extensive testing on testnet with realistic scenarios
- Test edge cases: concurrent voting, boundary conditions, error handling
- Review all assert statements and error conditions
- Validate gas consumption for all functions
- Test with multiple governance members and concurrent operations

### Known Limitations

1. **No Law Repeal Function**: Active laws cannot be directly repealed. Consider adding a repeal proposal function.
2. **No Vote Delegation**: Members must vote personally; proxy voting is not supported.
3. **Fixed Parameters**: Governance parameters are constants and cannot be changed after deployment.
4. **No Emergency Pause**: There is no circuit breaker or pause mechanism for emergencies.
5. **Category Enforcement**: Law categories are stored as strings but not validated or enumerated.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is released under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Join our community discussions
- Review the Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for decentralized governance.
