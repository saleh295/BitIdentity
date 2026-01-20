# BitIdentity

A decentralized identity and reputation system built on the Stacks blockchain, leveraging Bitcoin's security for trustless identity verification.

## Overview

BitIdentity enables users to create verifiable on-chain identities, build reputation through peer attestations, and issue/receive verifiable credentials. All identity data is stored on-chain, providing transparency and immutability backed by Bitcoin.

## Features

- **Decentralized Identity Creation**: Users can create unique on-chain identities with usernames and profiles
- **Reputation System**: Build reputation through peer attestations with quantifiable scores
- **Verifiable Credentials**: Issue and manage tamper-proof credentials for skills, achievements, or qualifications
- **Attestation Management**: Create, view, and revoke attestations to other users
- **Identity Verification**: Optional verification system for enhanced trust
- **On-Chain Transparency**: All identity data and credentials are publicly verifiable

## Smart Contract Functions

### Public Functions

#### Identity Management
- `create-identity(username, bio)` - Create a new identity profile
- `update-profile(username, bio)` - Update your identity information
- `verify-identity(user)` - Verify a user's identity (contract owner only)

#### Attestations
- `create-attestation(to, attestation-type, message, score)` - Attest to another user's reputation
- `revoke-attestation(to)` - Revoke a previously made attestation

#### Credentials
- `issue-credential(to, credential-type, data-hash, expires-at)` - Issue a verifiable credential
- `revoke-credential(owner, credential-id)` - Revoke an issued credential

### Read-Only Functions

- `get-identity(user)` - Retrieve a user's identity information
- `get-attestation(from, to)` - Get attestation details between two users
- `get-credential(owner, credential-id)` - Retrieve credential information
- `get-credential-count(owner)` - Get total credentials for a user
- `get-reputation-score(user)` - Get a user's reputation score
- `is-verified(user)` - Check if a user is verified

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js and npm (for testing and deployment scripts)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/saleh295/BitIdentity.git
cd bitidentity
```

2. Install dependencies:
```bash
clarinet install
```

3. Run tests:
```bash
clarinet test
```

### Development

Start the Clarinet console for interactive development:
```bash
clarinet console
```

Check the contract:
```bash
clarinet check
```

## Usage Examples

### Creating an Identity

```clarity
(contract-call? .bitidentity create-identity "alice" u"Bitcoin developer and Stacks enthusiast")
```

### Attesting to Someone

```clarity
(contract-call? .bitidentity create-attestation 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "skill-endorsement"
  u"Excellent Clarity developer"
  u85)
```

### Issuing a Credential

```clarity
(contract-call? .bitidentity issue-credential
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "developer-certification"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  (some u525600)) ;; expires in ~1 year (blocks)
```

## Architecture

BitIdentity uses three primary data structures:

1. **Identities Map**: Stores user profiles with usernames, bios, reputation scores, and verification status
2. **Attestations Map**: Records peer-to-peer endorsements and reputation signals
3. **Credentials Map**: Manages verifiable credentials with issuer tracking and expiration

### Reputation Scoring

- Base score starts at 50 upon identity creation
- Attestations add to reputation based on the score (1-100) assigned by the attester
- Revoking an attestation subtracts the score from reputation
- Reputation scores are publicly visible and immutable (except through attestations)

## Security Considerations

- Self-attestation is prevented to avoid reputation gaming
- Only credential issuers can revoke their issued credentials
- Attestation scores are capped at 100 to prevent inflation
- All operations require valid identities to exist
- Data hashes are used for credentials to keep sensitive data off-chain

## Roadmap

- [ ] Multi-signature verification for high-value credentials
- [ ] Reputation decay over time
- [ ] Credential delegation and transfer mechanisms
- [ ] Integration with decentralized storage for extended profile data
- [ ] Social graph features for tracking attestation networks
- [ ] Governance system for platform parameters