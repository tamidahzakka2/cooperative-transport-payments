A blockchain-based payment system for cooperative transportation services where passengers pay directly through on-chain wallets and revenue automatically splits among drivers, operators, and the cooperative.

## Overview

This smart contract manages a decentralized payment infrastructure for transport cooperatives. Passengers deposit funds, book rides, complete journeys, and payments are automatically distributed to drivers and cooperative operators based on predefined revenue-sharing rules.

## Key Features

- **Passenger Wallet Management**: On-chain balance tracking for all passengers
- **Ride Booking System**: Create and manage transport bookings with fare calculations
- **Automatic Revenue Distribution**: Configurable split between drivers and cooperative
- **Driver Registration**: Onboard and manage active drivers in the network
- **Ride Completion Verification**: Secure payment release upon journey completion
- **Balance Withdrawals**: Drivers and cooperative can withdraw earned revenue
- **Configurable Parameters**: Adjustable minimum fares, revenue splits, and booking fees
- **Comprehensive Tracking**: Journey history, earnings reports, and activity logs

## Contract Features

### For Passengers
- Deposit STX tokens to transport wallet
- Book rides with transparent pricing
- Cancel bookings (if not yet started)
- View booking history and status

### For Drivers
- Register with the cooperative
- Accept and complete ride assignments
- Track total earnings and completed rides
- Withdraw accumulated payments

### For Cooperative Operators
- Configure revenue split percentages
- Set minimum fare requirements
- Add or deactivate drivers
- Withdraw cooperative's share of revenue
- Monitor overall platform statistics

## Revenue Distribution Model

Each completed ride automatically distributes payment:
- Driver receives their configured percentage (default: 75%)
- Cooperative receives the remainder (default: 25%)

All splits are customizable by the contract owner to adapt to different business models.

## Security

- Owner-only administrative functions
- Driver verification for ride completion
- Passenger verification for bookings
- Balance checks prevent overdrafts
- Immutable ride records for transparency

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
# Clone and navigate to project
cd cooperative-transport-payments

# Check contract syntax
clarinet check

# Run tests
npm install
npm test
```

### Configuration

Default parameters can be modified through admin functions:
- Minimum fare amount
- Driver revenue percentage
- Cooperative revenue percentage
- Booking deposit requirements

## Usage Examples

### Passenger Flow
1. Deposit funds to transport wallet
2. Book ride by providing pickup/dropoff and driver
3. Driver completes the journey
4. Payment automatically distributed

### Driver Flow
1. Register with cooperative
2. Get assigned rides from passengers
3. Complete journeys to earn revenue
4. Withdraw accumulated balance

## Technical Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: STX (native)
- **Contract Size**: ~200+ lines
- **Testing Framework**: Clarinet + Vitest

## Development

```bash
# Add new contract
clarinet contract new <name>

# Syntax validation
clarinet check

# Run test suite
npm test

# Local console
clarinet console
```

## License

MIT License - Open source cooperative transport infrastructure
