# Sleep Optimization Overthinker

**Analyzes every micro-wake so you can be tired with data.**

## Overview

Sleep Optimization Overthinker is a blockchain-based sleep tracking and analysis system built with Clarity smart contracts on the Stacks blockchain. This platform provides granular control over sleep data, circadian rhythm calibration, and environmental factor analysis to help users understand their sleep patterns with unprecedented detail.

## Features

### Circadian Calibration Console
- Configure multiple bedtime alarms with customizable timing
- Track alarm effectiveness and snooze patterns
- Analyze sleep preparation routines and their impact
- Store historical alarm data on-chain for long-term pattern recognition
- Gracefully manage missed alarms with automatic rescheduling

### Blue Light Blame Allocator
- Monitor screen time across multiple devices before bedtime
- Track environmental light exposure and its sources
- Allocate blame distribution between artificial and natural light
- Calculate blue light impact scores on sleep quality
- Generate accountability reports for sleep disruption factors

## Smart Contracts

This project consists of two main smart contracts:

1. **circadian-calibration-console.clar** - Manages bedtime routines, alarm configurations, and sleep preparation tracking
2. **blue-light-blame-allocator.clar** - Handles environmental monitoring, device tracking, and sleep disruption analysis

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet for contract deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/alaminbashir52-web/Sleep-Optimization-Overthinker.git

# Navigate to project directory
cd Sleep-Optimization-Overthinker

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific test file
npm test -- circadian-calibration-console.test.ts
```

## Contract Architecture

### Data Structures

Both contracts utilize efficient data maps for storing user-specific information:
- User profiles with sleep preferences
- Historical tracking data
- Device and environmental sensor logs
- Calculated metrics and scores

### Security Features

- Principal-based access control
- Input validation for all public functions
- Safe arithmetic operations to prevent overflow
- Read-only functions for data querying

## Usage Examples

### Setting Up Alarms

```clarity
(contract-call? .circadian-calibration-console set-alarm u21 u30 "Primary Sleep")
```

### Recording Blue Light Exposure

```clarity
(contract-call? .blue-light-blame-allocator log-device-exposure "smartphone" u45 u850)
```

### Querying Sleep Data

```clarity
(contract-call? .circadian-calibration-console get-user-profile tx-sender)
```

## Development Workflow

1. Write contracts in `contracts/` directory
2. Run `clarinet check` to validate syntax
3. Write tests in `tests/` directory
4. Run `clarinet test` to execute test suite
5. Deploy to devnet for integration testing
6. Deploy to testnet for staging
7. Deploy to mainnet for production

## Project Structure

```
Sleep-Optimization-Overthinker/
├── contracts/
│   ├── circadian-calibration-console.clar
│   └── blue-light-blame-allocator.clar
├── tests/
│   ├── circadian-calibration-console.test.ts
│   └── blue-light-blame-allocator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

### Development Guidelines

- Follow Clarity best practices
- Write comprehensive tests for new features
- Update documentation for API changes
- Use descriptive commit messages

## Roadmap

- [ ] Integration with wearable devices
- [ ] Machine learning-based sleep quality predictions
- [ ] Social sleep comparison features (anonymous)
- [ ] NFT-based achievement system for sleep milestones
- [ ] Mobile app integration
- [ ] Export data to standard health formats

## License

MIT License - see LICENSE file for details

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

## Disclaimer

This project is for educational and analytical purposes. Always consult healthcare professionals for serious sleep concerns. Blockchain data is permanent and public - do not store sensitive health information.

---

*Be tired, but be tired with data.* 📊😴
