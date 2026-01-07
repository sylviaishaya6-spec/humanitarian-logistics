A blockchain-based solution for tracking and verifying humanitarian aid distribution, ensuring transparency and accountability in getting relief supplies to those who need them most.

## Overview

This smart contract system provides an immutable record of humanitarian aid distribution, from initial donation registration through final delivery confirmation. Organizations can track supplies, beneficiaries can verify receipt, and donors can confirm their contributions reached the intended recipients.

## Core Features

### Supply Management
- Register incoming aid shipments with detailed metadata
- Track supply quantities, types, and expiration dates
- Monitor real-time inventory levels across distribution centers

### Beneficiary Registration
- Securely register individuals and families requiring assistance
- Store verification status and need categories
- Maintain privacy while ensuring authenticity

### Distribution Tracking
- Record every distribution event with timestamps
- Link supplies to specific beneficiaries
- Create verifiable proof of delivery

### Organization Management
- Register humanitarian organizations and field workers
- Assign role-based permissions
- Track organizational activity and performance

### Transparency & Auditing
- Public verification of distribution records
- Statistical reporting on aid effectiveness
- Immutable audit trail for accountability

## Contract Architecture

The system uses a single comprehensive contract that manages:
- Supply inventory and tracking
- Beneficiary registry and verification
- Distribution event logging
- Organization and worker management
- Statistical reporting and analytics

## Data Structures

### Supplies
Each supply entry contains identification, quantity, category, storage location, status, and timestamps.

### Beneficiaries
Registered individuals with verification status, need categories, and distribution history.

### Distributions
Immutable records linking supplies to beneficiaries with quantities, timestamps, and verification signatures.

### Organizations
Registered entities with authorization levels and activity tracking.

## Key Functions

- **register-supply**: Add new aid supplies to inventory
- **register-beneficiary**: Add verified recipients to the system
- **record-distribution**: Log aid distribution events
- **verify-delivery**: Confirm successful delivery
- **get-supply-status**: Check current supply information
- **get-beneficiary-history**: View recipient's distribution record
- **generate-report**: Create statistical summaries

## Usage

### For Aid Organizations
1. Register organization and field workers
2. Log incoming supply shipments
3. Register verified beneficiaries
4. Record distributions as they occur
5. Monitor inventory and generate reports

### For Auditors
1. Query distribution records
2. Verify supply chain integrity
3. Generate transparency reports
4. Confirm beneficiary authenticity

### For Donors
1. Track donated supplies
2. Verify final distribution
3. View impact statistics

## Security Features

- Role-based access control
- Cryptographic verification of distributions
- Immutable record keeping
- Privacy protection for beneficiaries
- Anti-fraud mechanisms

## Development

Built with Clarity smart contract language for Stacks blockchain, ensuring security, predictability, and transparency.

### Setup
```bash
clarinet check
clarinet test
```

### Testing
The contract includes comprehensive test coverage for all critical functions.

## License

MIT License - see LICENSE file for details
