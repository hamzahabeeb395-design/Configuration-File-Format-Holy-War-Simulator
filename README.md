# Configuration File Format Holy War Simulator

A Clarity smart contract system that gamifies the eternal developer debate: which configuration format is best? This project tracks the endless cycle of config format migrations and package manager decision paralysis that plague modern development.

## Overview

This smart contract suite implements two core tracking systems:

1. **Config Format Migration Tracker** - Monitors the churn rate of developers migrating between YAML, TOML, JSON5, and .env files
2. **Package Manager Decision Paralysis Meter** - Records time spent comparing npm, yarn, and pnpm instead of writing actual code

## Problem Statement

Every developer has been there: spending hours debating configuration file formats, rewriting configs between YAML, TOML, and JSON, and reading endless package manager comparisons. This project immortalizes that struggle on the blockchain.

## Smart Contracts

### 1. config-format-migration-churn-rate
Tracks configuration format migrations and rewrites across different formats:
- Records migration events between formats (JSON → YAML → TOML → .env)
- Maintains migration history per developer
- Calculates churn metrics
- Awards points for coming full circle back to original format

### 2. npm-vs-yarn-vs-pnpm-decision-paralysis
Monitors the time developers spend researching package managers instead of coding:
- Tracks research time per package manager
- Records comparison sessions
- Maintains developer paralysis scores
- Implements shame thresholds for excessive research time

## Features

- **Migration History**: Complete audit trail of all format changes
- **Time Tracking**: Precise measurement of decision paralysis duration
- **Developer Rankings**: Leaderboards for most migrations and longest research sessions
- **Blockchain Immutability**: Your configuration format shame, permanently recorded

## Technical Stack

- **Language**: Clarity (Stacks Blockchain)
- **Development Tool**: Clarinet
- **Testing**: Clarinet Test Suite
- **Network**: Stacks Blockchain

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment

### Installation

```bash
git clone https://github.com/hamzahabeeb395-design/Configuration-File-Format-Holy-War-Simulator.git
cd Configuration-File-Format-Holy-War-Simulator
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Contract Functions

### Config Format Migration Tracker

- `record-migration`: Log a format change event
- `get-migration-count`: Retrieve total migrations for a developer
- `get-churn-rate`: Calculate migration frequency
- `check-full-circle`: Detect if developer returned to original format

### Package Manager Decision Paralysis

- `start-research-session`: Begin tracking a comparison session
- `end-research-session`: Complete session and calculate wasted time
- `get-total-paralysis-time`: Retrieve cumulative research time
- `check-shame-threshold`: Determine if threshold exceeded

## Use Cases

1. **Developer Accountability**: Track your own format migration patterns
2. **Team Metrics**: Monitor configuration churn across projects
3. **Comedy**: Immortalize development anti-patterns on blockchain
4. **Learning**: Educational example of Clarity smart contracts

## Project Structure

```
Configuration-File-Format-Holy-War-Simulator/
├── contracts/
│   ├── config-format-migration-churn-rate.clar
│   └── npm-vs-yarn-vs-pnpm-decision-paralysis.clar
├── tests/
│   ├── config-format-migration-churn-rate_test.ts
│   └── npm-vs-yarn-vs-pnpm-decision-paralysis_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Why Blockchain?

Because if you're going to waste time on configuration bikeshedding, you might as well make it permanent and decentralized.

## Contributing

Contributions welcome! Whether you prefer YAML, TOML, JSON5, or .env files - we accept all formats (ironically).

## License

MIT License - Feel free to fork and track your own configuration chaos.

## Acknowledgments

- To every developer who has rewritten their config files more than once
- To the eternal npm vs yarn vs pnpm debate
- To the 6 hours spent deciding on a configuration format before starting the actual project

---

**Note**: This is a satirical project that highlights common developer behaviors. No actual productivity was harmed in the making of this smart contract.
