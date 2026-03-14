DockX is a blockchain-based cross-dock logistics system that optimizes hub-to-hub transfer operations. The system enables efficient tracking, verification, and management of cargo transfers between distribution hubs using smart contracts on the Stacks blockchain.

## Purpose

Traditional cross-dock operations suffer from inefficiencies in tracking shipments, verifying transfers, and managing hub capacity. DockX provides a transparent, immutable ledger for all cross-dock operations, ensuring accountability and real-time visibility across the supply chain.

## Core Features

- **Hub Management**: Register and manage cross-dock hubs with capacity limits
- **Shipment Tracking**: Create and track shipments through the transfer process
- **Transfer Verification**: Verify and confirm hub-to-hub transfers with timestamps
- **Capacity Management**: Monitor and enforce hub capacity constraints
- **Status Updates**: Real-time status tracking for all shipments
- **Operator Authorization**: Role-based access control for hub operators

## Smart Contract Architecture

The DockX contract implements:

1. **Hub Registration**: Hubs can be registered with unique IDs, locations, and capacity limits
2. **Shipment Creation**: Authorized operators can create shipments with origin, destination, and metadata
3. **Transfer Processing**: Track shipments as they move between hubs with verification
4. **Status Management**: Update shipment status throughout the transfer lifecycle
5. **Query Functions**: Read-only functions to retrieve hub and shipment information

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd dockx
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

## Contract Functions

### Public Functions

- `register-hub`: Register a new cross-dock hub
- `create-shipment`: Create a new shipment for transfer
- `update-shipment-status`: Update the status of a shipment
- `transfer-shipment`: Transfer a shipment from one hub to another
- `authorize-operator`: Grant operator permissions to a principal
- `revoke-operator`: Remove operator permissions

### Read-Only Functions

- `get-hub`: Retrieve hub information by ID
- `get-shipment`: Retrieve shipment information by ID
- `get-hub-current-load`: Get current shipment count at a hub
- `is-operator`: Check if a principal is an authorized operator
- `get-shipment-count`: Get total number of shipments created

## Use Cases

1. **Logistics Companies**: Track cargo movements across distribution networks
2. **Supply Chain Managers**: Monitor hub utilization and transfer efficiency
3. **Auditors**: Verify transfer records with immutable blockchain data
4. **Hub Operators**: Manage inbound and outbound shipments with capacity awareness

## Security Features

- Operator authorization required for critical operations
- Hub capacity enforcement to prevent overloading
- Immutable transfer records for audit trails
- Principal-based access control

## License

MIT

## Contributing

Contributions welcome. Please follow Clarity best practices and include tests for new features.
