# FertilizerTrack

A comprehensive supply chain tracking smart contract for fertilizer composition and application verification built on the Stacks blockchain using Clarity.

## Overview

FertilizerTrack enables end-to-end tracking of fertilizer batches from production to field application, ensuring transparency, quality control, and verification throughout the supply chain. The contract facilitates tracking of fertilizer composition (NPK ratios), batch management, shipping records, and field application verification.

## Features

- **Batch Registration**: Manufacturers can register new fertilizer batches with detailed composition data
- **Quality Certification**: Built-in quality control processes for batch certification
- **Supply Chain Tracking**: Complete tracking from manufacturer to end-user
- **Application Recording**: Field application tracking with location and crop data
- **Verification System**: Third-party verification of fertilizer applications
- **Authorization Management**: Role-based access control for manufacturers and verifiers
- **Composition Validation**: Automatic validation of NPK (Nitrogen, Phosphorus, Potassium) percentages
- **Weight Tracking**: Monitor fertilizer quantities throughout the supply chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract Name**: FertilizerTrack
- **Version**: 1.0.0

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (for development tools)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd FertilizerTrack
```

2. Navigate to the contract directory:
```bash
cd FertilizerTrack_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

## Contract Functions

### Administrative Functions

#### `authorize-manufacturer`
Authorizes a principal to register and manage fertilizer batches.
```clarity
(authorize-manufacturer (manufacturer principal))
```
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success

#### `authorize-verifier`
Authorizes a principal to verify fertilizer applications.
```clarity
(authorize-verifier (verifier principal))
```
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success

### Manufacturer Functions

#### `register-batch`
Registers a new fertilizer batch with composition details.
```clarity
(register-batch
  (batch-number (string-ascii 32))
  (nitrogen-percent uint)
  (phosphorus-percent uint)
  (potassium-percent uint)
  (weight-kg uint))
```
- **Access**: Authorized manufacturers only
- **Parameters**:
  - `batch-number`: Unique identifier for the batch
  - `nitrogen-percent`: Nitrogen percentage * 100 (e.g., 1500 = 15.00%)
  - `phosphorus-percent`: Phosphorus percentage * 100
  - `potassium-percent`: Potassium percentage * 100
  - `weight-kg`: Total weight in kilograms
- **Returns**: Batch ID on success
- **Validation**: Total NPK percentage cannot exceed 100%

#### `certify-batch-quality`
Certifies the quality of a manufactured batch.
```clarity
(certify-batch-quality (batch-id uint))
```
- **Access**: Batch manufacturer only
- **Returns**: `(ok true)` on success

#### `ship-batch`
Records the shipment of a certified batch to a recipient.
```clarity
(ship-batch (batch-id uint) (recipient principal))
```
- **Access**: Batch manufacturer only
- **Prerequisites**: Batch must be quality certified
- **Returns**: `(ok true)` on success

### User Functions

#### `record-application`
Records the application of fertilizer in the field.
```clarity
(record-application
  (batch-id uint)
  (farm-location (string-ascii 64))
  (amount-applied-kg uint)
  (crop-type (string-ascii 32)))
```
- **Access**: Batch recipient only
- **Prerequisites**: Batch must be shipped
- **Validation**: Applied amount cannot exceed batch weight
- **Returns**: Application ID on success

#### `verify-application`
Verifies a recorded fertilizer application.
```clarity
(verify-application (application-id uint))
```
- **Access**: Authorized verifiers only
- **Returns**: `(ok true)` on success

### Read-Only Functions

#### `get-batch-info`
Retrieves complete information about a fertilizer batch.
```clarity
(get-batch-info (batch-id uint))
```

#### `get-application-info`
Retrieves complete information about a fertilizer application.
```clarity
(get-application-info (application-id uint))
```

#### `is-authorized-manufacturer`
Checks if an address is an authorized manufacturer.
```clarity
(is-authorized-manufacturer (address principal))
```

#### `is-authorized-verifier`
Checks if an address is an authorized verifier.
```clarity
(is-authorized-verifier (address principal))
```

#### `get-batch-counter`
Returns the current batch counter (total batches registered).
```clarity
(get-batch-counter)
```

#### `get-application-counter`
Returns the current application counter (total applications recorded).
```clarity
(get-application-counter)
```

#### `get-contract-owner`
Returns the contract owner's address.
```clarity
(get-contract-owner)
```

## Usage Examples

### 1. Register a New Fertilizer Batch

```clarity
;; Register a batch with 15% N, 10% P, 5% K, weighing 1000kg
(contract-call? .FertilizerTrack register-batch
  "BATCH-2024-001"
  u1500
  u1000
  u500
  u1000)
```

### 2. Complete Batch Lifecycle

```clarity
;; 1. Register batch
(contract-call? .FertilizerTrack register-batch "BATCH-001" u1500 u1000 u500 u1000)

;; 2. Certify quality
(contract-call? .FertilizerTrack certify-batch-quality u1)

;; 3. Ship to farmer
(contract-call? .FertilizerTrack ship-batch u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; 4. Record application
(contract-call? .FertilizerTrack record-application
  u1
  "Farm Location: 40.7128,-74.0060"
  u500
  "Corn")

;; 5. Verify application
(contract-call? .FertilizerTrack verify-application u1)
```

## Data Structures

### Fertilizer Batch
```clarity
{
  manufacturer: principal,
  batch-number: (string-ascii 32),
  production-date: uint,
  nitrogen-percent: uint,
  phosphorus-percent: uint,
  potassium-percent: uint,
  weight-kg: uint,
  quality-certified: bool,
  shipped: bool,
  shipped-to: (optional principal),
  shipped-date: (optional uint)
}
```

### Fertilizer Application
```clarity
{
  batch-id: uint,
  applicator: principal,
  farm-location: (string-ascii 64),
  application-date: uint,
  amount-applied-kg: uint,
  crop-type: (string-ascii 32),
  verified: bool,
  verifier: (optional principal)
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Caller lacks required authorization |
| 101 | ERR-BATCH-NOT-FOUND | Specified batch does not exist |
| 102 | ERR-BATCH-ALREADY-EXISTS | Batch with this ID already exists |
| 103 | ERR-INVALID-COMPOSITION | Invalid NPK composition (exceeds 100%) |
| 104 | ERR-BATCH-ALREADY-SHIPPED | Batch has already been shipped |
| 105 | ERR-BATCH-NOT-SHIPPED | Batch has not been shipped yet |
| 106 | ERR-INVALID-APPLICATION | Invalid application parameters |

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Interact with functions:
```clarity
(contract-call? .FertilizerTrack get-contract-owner)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --network testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments apply --network mainnet
```

## Security Considerations

### Access Control
- Only authorized manufacturers can register and ship batches
- Only batch manufacturers can certify their own batches
- Only batch recipients can record applications
- Only authorized verifiers can verify applications
- Only contract owner can authorize manufacturers and verifiers

### Data Validation
- NPK composition percentages are validated (total ≤ 100%)
- Application amounts cannot exceed batch weight
- Batch must be quality certified before shipping
- Batch must be shipped before application recording

### Immutability
- All batch and application data is immutable once recorded
- Shipping and verification status can only be updated, not reversed
- Block height is used for timestamps to ensure accuracy

### Best Practices
- Regularly audit authorized manufacturers and verifiers
- Monitor for unusual application patterns
- Verify NPK composition claims through external testing
- Maintain off-chain backup of critical data
- Implement multi-signature requirements for critical operations in production

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.