
## Overview

RightsNet is an immutable blockchain-based human rights registry built on the Stacks blockchain using Clarity smart contracts. This system provides a permanent, tamper-proof record of human rights violations and protections, enabling transparency, accountability, and justice through decentralized technology.

## System Architecture

The RightsNet system consists of two main smart contracts:

### 1. Rights Registry Contract (`rights-registry.clar`)
The core contract responsible for:
- Recording human rights incidents (violations and protections)
- Storing detailed incident metadata
- Managing incident categories and severity levels
- Tracking incident status and updates
- Providing immutable audit trails

### 2. Verification System Contract (`verification-system.clar`)
A supporting contract that handles:
- Evidence submission and verification
- Witness testimony management
- Verification scoring and consensus
- Trust metrics for reporters and verifiers
- Evidence integrity validation

## Key Features

### Immutable Records
- All human rights incidents are permanently recorded on the blockchain
- Records cannot be deleted or tampered with once committed
- Complete audit trail of all activities and updates

### Categorized Documentation
- Systematic classification of incident types
- Severity levels (Critical, High, Medium, Low)
- Geographic and temporal tracking
- Victim and perpetrator identification (when safe and appropriate)

### Evidence Management
- Secure evidence submission with IPFS hash storage
- Multi-party verification system
- Witness testimony collection
- Chain of custody maintenance

### Privacy & Safety
- Optional anonymous reporting
- Encrypted sensitive data fields
- Protection mechanisms for vulnerable sources
- Controlled disclosure protocols

## Data Structure

### Human Rights Incidents
Each incident record contains:
- Unique incident ID
- Timestamp of occurrence and reporting
- Geographic location (coordinates/region)
- Incident category and subcategory
- Severity level assessment
- Victim information (anonymized when necessary)
- Perpetrator information (when available)
- Evidence hashes and verification status
- Current investigation status

### Verification Records
Each verification contains:
- Evidence submission details
- Verifier credentials and reputation
- Verification methods used
- Consensus scores
- Supporting documentation
- Verification timestamp

## Usage Examples

### Recording a Human Rights Violation
```clarity
(contract-call? .rights-registry submit-incident 
  {
    location: "Region-A",
    category: u1,  ;; Civil Rights Violation
    severity: u4,  ;; Critical
    description: "Peaceful protest suppression",
    evidence-hash: "QmX...",
    anonymous: false
  })
```

### Submitting Verification Evidence
```clarity
(contract-call? .verification-system submit-evidence
  incident-id
  "QmY..."  ;; Evidence IPFS hash
  u3)       ;; Verification method
```

## Contract Categories

### Incident Categories
1. Civil and Political Rights
2. Economic and Social Rights  
3. Cultural Rights
4. Women's Rights
5. Children's Rights
6. Minority Rights
7. Refugee and Displacement Rights
8. Freedom of Expression
9. Right to Life and Security
10. Due Process and Legal Rights

### Severity Levels
- **Critical (4)**: Life-threatening violations, mass atrocities
- **High (3)**: Serious violations affecting fundamental rights
- **Medium (2)**: Significant rights restrictions or abuses
- **Low (1)**: Minor violations or procedural issues

## Technical Implementation

### Smart Contract Language
- Built using Clarity smart contract language
- Deployed on Stacks blockchain
- Leverages Bitcoin's security through Proof of Transfer

### Data Storage
- On-chain metadata and incident records
- Off-chain evidence storage via IPFS
- Hash-based integrity verification
- Encrypted sensitive information

### Access Control
- Role-based permissions system
- Multi-signature verification requirements
- Reputation-based trust scoring
- Anonymous reporting capabilities

## Security Considerations

### Data Integrity
- Cryptographic hashing of all evidence
- Merkle tree verification for batch submissions
- Immutable audit logs
- Consensus-based validation

### Privacy Protection
- Zero-knowledge proof options for sensitive cases
- Selective disclosure mechanisms
- Anonymous reporting pathways
- Encryption for victim protection

## Development Setup

### Prerequisites
- Clarinet CLI tool
- Node.js and npm
- Stacks wallet for testing

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd RightsNet

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Deployment
```bash
# Deploy to devnet
clarinet deploy --devnet

# Deploy to testnet  
clarinet deploy --testnet
```

## Contributing

This project aims to support human rights documentation and accountability. Contributions should focus on:
- Enhanced privacy protections
- Improved verification mechanisms
- Better user experience for victims and advocates
- Integration with existing human rights organizations
- Multi-language support

## License

This project is released under an open-source license to maximize accessibility for human rights organizations worldwide.

## Disclaimer

This system is designed to support human rights documentation but should be used in conjunction with existing legal and advocacy frameworks. Users should consider local laws and safety implications when documenting sensitive information.

## Contact & Support

For technical support or human rights organization partnerships, please refer to the project maintainers or relevant human rights advocacy groups in your region.

---

**Building a more transparent and accountable world through immutable human rights documentation.**