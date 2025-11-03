# Legal Aid Case Management

A blockchain-based case tracking platform for legal aid organizations managing pro-bono cases, client intake, and attorney assignments.

## Overview

This smart contract system provides a decentralized solution for legal aid organizations to manage their case workflow, from client intake through case resolution. The platform ensures transparency, accountability, and efficient tracking of pro-bono legal services.

## Features

### Case Management
- **Client Intake**: Register new clients with intake details and eligibility verification
- **Case Creation**: Create cases with client information, case type, and urgency level
- **Attorney Assignment**: Assign qualified attorneys to cases based on expertise
- **Case Status Tracking**: Monitor case progress through various stages (intake, assigned, active, resolved, closed)

### Attorney Management
- **Attorney Registration**: Onboard attorneys with specialization areas and capacity
- **Workload Tracking**: Monitor attorney caseloads and availability
- **Performance Metrics**: Track case outcomes and attorney effectiveness

### Hearing & Documentation
- **Hearing Scheduling**: Schedule court hearings and appointments with automated tracking
- **Document Management**: Link case documents and evidence to specific cases
- **Outcome Recording**: Document case resolutions and legal impact

### Impact Measurement
- **Service Metrics**: Track total cases served, clients helped, and hours provided
- **Outcome Analysis**: Measure success rates and legal impact across case types
- **Reporting**: Generate comprehensive reports for stakeholders and funders

## Contract: case-coordinator

The main smart contract that coordinates all case management operations.

### Key Functions

#### Client & Case Operations
- `register-client`: Register new clients seeking legal aid
- `create-case`: Create new legal aid cases
- `assign-attorney`: Assign attorneys to cases
- `update-case-status`: Update case progress status
- `close-case`: Mark cases as resolved with outcome documentation

#### Attorney Operations
- `register-attorney`: Onboard new pro-bono attorneys
- `update-attorney-capacity`: Modify attorney availability
- `record-hours`: Log attorney hours worked on cases

#### Scheduling & Documentation
- `schedule-hearing`: Create hearing appointments
- `update-hearing`: Modify hearing details
- `add-case-note`: Add case notes and updates

#### Analytics
- `get-case-details`: Retrieve comprehensive case information
- `get-attorney-stats`: View attorney performance metrics
- `get-organization-metrics`: Access system-wide statistics

## Technical Details

### Data Structures

**Cases**: Stores case ID, client principal, attorney principal, case type, status, urgency, creation date, and resolution details.

**Attorneys**: Tracks attorney principals, specialization areas, active cases, total cases handled, and availability.

**Clients**: Maintains client information, eligibility status, and case history.

**Hearings**: Manages hearing schedules with case linkage, dates, locations, and outcomes.

### Security Features
- Principal-based authorization
- Contract owner administrative controls
- Status validation for state transitions
- Capacity checks for attorney assignments

## Deployment

1. Install Clarinet: Follow [Clarinet installation guide](https://docs.hiro.so/clarinet)
2. Clone this repository
3. Run tests: `clarinet test`
4. Check contracts: `clarinet check`
5. Deploy: `clarinet deploy`

## Usage Example

```clarity
;; Register a client
(contract-call? .case-coordinator register-client 
  "John Doe" 
  "Housing dispute" 
  true)

;; Create a case
(contract-call? .case-coordinator create-case 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "housing"
  "Unlawful eviction"
  u3)

;; Assign attorney
(contract-call? .case-coordinator assign-attorney
  u1
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Impact

This system enables legal aid organizations to:
- Increase case handling efficiency
- Improve attorney-client matching
- Provide transparent service delivery
- Demonstrate impact to funders
- Scale pro-bono services effectively

## License

MIT License

## Contributing

Contributions are welcome! Please submit pull requests or open issues for improvements.

## Support

For questions or support, please open an issue in this repository.
