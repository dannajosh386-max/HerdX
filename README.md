## Overview

HerdX is a decentralized livestock marketplace built on the Stacks blockchain using Clarity smart contracts. The platform enables verified cattle trades with transparent ownership records, health certifications, and secure transactions.

## Features

### Core Functionality
- **Livestock Registration**: Register cattle with detailed information including breed, age, weight, and health status
- **Ownership Management**: Transparent tracking of livestock ownership with verified transfers
- **Health Verification**: Record and verify health certificates and veterinary inspections
- **Marketplace Trading**: Buy and sell livestock with secure escrow-based transactions
- **Price Discovery**: Track market prices and trading history
- **Verification System**: Multi-level verification for livestock authenticity and health status

### Smart Contract Features
- Livestock asset registration and management
- Secure ownership transfers with escrow protection
- Health certificate management and verification
- Marketplace listing and trading functionality
- Transaction history and audit trails
- Access control and permissions management

## Technical Architecture

### Contract Structure
- **livestock-marketplace.clar**: Main contract handling all livestock trading operations

### Data Models
- **Livestock Records**: Complete cattle information with unique IDs
- **Ownership Registry**: Current and historical ownership data
- **Health Certificates**: Veterinary records and health status
- **Market Listings**: Active sale listings with pricing and conditions
- **Transaction History**: Complete audit trail of all trades

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm/yarn
- Stacks Wallet for testing

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd HerdX

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development
```bash
# Create new contracts
clarinet contract new <contract-name>

# Check contracts
clarinet check

# Deploy to local devnet
clarinet deploy --devnet
```

## Contract Interface

### Public Functions
- `register-livestock`: Register new cattle in the system
- `transfer-ownership`: Transfer livestock ownership
- `list-for-sale`: Create marketplace listing
- `purchase-livestock`: Buy listed livestock
- `add-health-certificate`: Add veterinary health records
- `verify-livestock`: Verify livestock authenticity

### Read-Only Functions
- `get-livestock-info`: Retrieve complete livestock information
- `get-owner`: Get current livestock owner
- `get-market-listing`: Get marketplace listing details
- `get-health-status`: Get health certificate status
- `get-transaction-history`: Retrieve trading history

## Usage Examples

### Registering Livestock
```clarity
(contract-call? .livestock-marketplace register-livestock 
  u1001 
  "Angus" 
  u24 
  u1200 
  "Healthy" 
  "Premium Grade A cattle")
```

### Listing for Sale
```clarity
(contract-call? .livestock-marketplace list-for-sale 
  u1001 
  u50000000 
  "Premium Angus bull, certified healthy")
```

### Purchasing Livestock
```clarity
(contract-call? .livestock-marketplace purchase-livestock u1001)
```

## Security Features

- **Ownership Verification**: Only verified owners can transfer livestock
- **Escrow Protection**: Secure payment handling during transactions
- **Health Validation**: Required health certificates for all trades
- **Access Control**: Role-based permissions for different user types
- **Audit Trail**: Complete transaction history for transparency

## Testing

The project includes comprehensive tests covering:
- Livestock registration and management
- Ownership transfers and verification
- Marketplace operations
- Health certificate management
- Security and access control

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/livestock-marketplace_test.ts
```

## Deployment

### Local Development
```bash
clarinet deploy --devnet
```

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue on GitHub
- Join our Discord community
- Check the documentation wiki

## Roadmap

- [ ] Mobile application integration
- [ ] IoT device integration for real-time livestock monitoring
- [ ] Insurance smart contract integration
- [ ] Multi-chain deployment support
- [ ] Advanced analytics and reporting
- [ ] Automated health monitoring systems