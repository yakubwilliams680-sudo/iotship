
## Overview

IoTShip is a blockchain-based supply chain tracking system that verifies and records IoT sensor data on the Stacks blockchain using Clarity smart contracts. The system enables transparent, immutable tracking of shipments with real-time sensor readings including temperature, humidity, location, and shock detection.

## Features

- **Shipment Registration**: Create and manage shipments with unique identifiers
- **IoT Sensor Data Recording**: Store verified sensor readings on-chain
- **Multi-Sensor Support**: Track temperature, humidity, location coordinates, and shock events
- **Carrier Management**: Register and manage authorized carriers
- **Shipment Lifecycle**: Track shipments from origin to destination with status updates
- **Data Verification**: Cryptographic verification of sensor data integrity
- **Alert System**: Automated alerts for threshold violations (temperature, humidity, shock)
- **Audit Trail**: Complete immutable history of all sensor readings and status changes

## Contract Features

### Shipment Management
- Create new shipments with origin/destination details
- Update shipment status (pending, in-transit, delivered, cancelled)
- Assign carriers to shipments
- Track shipment timeline

### Sensor Data Recording
- Record temperature readings with timestamps
- Track humidity levels
- Log GPS coordinates (latitude/longitude)
- Detect and record shock/impact events
- Validate sensor data ranges

### Access Control
- Owner-only administrative functions
- Carrier authorization system
- Shipment-specific permissions

### Data Queries
- Retrieve shipment details
- Get latest sensor readings
- Query historical sensor data
- Check alert status
- Verify data integrity

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Data Storage**: On-chain immutable records
- **Precision**: Fixed-point arithmetic for sensor values

## Use Cases

1. **Pharmaceutical Supply Chain**: Monitor temperature-sensitive medications
2. **Food & Beverage**: Track perishable goods with real-time conditions
3. **Electronics Shipping**: Detect shock/impact during transit
4. **Cold Chain Logistics**: Ensure compliance with temperature requirements
5. **International Trade**: Provide verifiable proof of shipment conditions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone or navigate to project
cd iotship

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Usage

Deploy the contract and interact with it to:
1. Register carriers
2. Create shipments
3. Record sensor data
4. Track shipment progress
5. Query historical data

## Project Structure

```
iotship/
├── contracts/
│   └── iot-tracker.clar       # Main smart contract
├── tests/
│   └── iot-tracker.test.ts    # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/                       # Documentation
├── Clarinet.toml              # Project configuration
├── package.json
└── README.md
```

## Security Considerations

- Only authorized carriers can update sensor data
- Shipment owners control shipment lifecycle
- Immutable audit trail prevents data tampering
- Range validation prevents erroneous sensor readings

## License

MIT

## Contributing

Contributions welcome! Please ensure all tests pass and clarinet check succeeds before submitting PRs.
