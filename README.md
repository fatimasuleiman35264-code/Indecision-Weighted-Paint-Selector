# Indecision-Weighted Paint Selector

A blockchain-based decision paralysis detection system for paint selection, built with Clarity smart contracts on the Stacks blockchain.

## Overview

The Indecision-Weighted Paint Selector transforms the overwhelming experience of choosing paint colors into a quantifiable, blockchain-verified process. This system monitors decision fatigue through sample card analysis and predicts color appearance regret under various lighting conditions.

## Problem Statement

Choosing paint colors has become increasingly complex with modern paint manufacturers offering hundreds of "off-white" variations. This leads to:

- **Decision Paralysis**: Customers comparing 48+ shades simultaneously
- **Lighting Regret**: Perfect showroom colors appearing drastically different at home
- **Cognitive Overload**: Sample cards exceeding human comparison limits
- **Post-Purchase Anxiety**: "Why does it look green at sunset?" syndrome

## Solution Architecture

This project implements two interconnected smart contracts that provide transparency and verification for the paint selection process:

### 1. Swatch Fatigue Detector
Monitors and quantifies decision fatigue by tracking:
- Number of swatches being compared
- Time spent on each comparison session
- Cognitive load scoring based on sample quantity
- Fatigue threshold alerts

### 2. Lighting Regret Simulator
Predicts color appearance issues by analyzing:
- Base color values (RGB/hex)
- Lighting conditions (natural, LED, incandescent, sunset)
- Room orientation and window exposure
- Historical regret patterns

## Smart Contract Features

### Core Functionality
- **Immutable Decision Records**: All paint selection sessions stored on-chain
- **Fatigue Scoring Algorithm**: Calculates decision paralysis risk (0-100 scale)
- **Lighting Simulation**: Predicts color shifts under 10+ lighting scenarios
- **Regret Prediction**: Machine learning-inspired scoring for buyer's remorse likelihood
- **Session Management**: Track multiple selection sessions per user
- **Historical Analytics**: Query past decisions and outcomes

### Data Structures
- User session tracking with timestamps
- Swatch comparison matrices
- Lighting condition databases
- Regret probability calculations
- Fatigue threshold configurations

## Technical Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Clarinet built-in test suite

## Project Structure

```
Indecision-Weighted-Paint-Selector/
├── contracts/
│   ├── swatch-fatigue-detector.clar
│   └── lighting-regret-simulator.clar
├── tests/
│   ├── swatch-fatigue-detector.test.ts
│   └── lighting-regret-simulator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ (for testing)
- Git

### Setup
```bash
# Clone the repository
git clone https://github.com/fatimasuleiman35264-code/Indecision-Weighted-Paint-Selector.git

# Navigate to project directory
cd Indecision-Weighted-Paint-Selector

# Install dependencies
npm install

# Run syntax check
clarinet check

# Run tests
clarinet test
```

## Usage

### Detecting Swatch Fatigue

```clarity
;; Start a new comparison session
(contract-call? .swatch-fatigue-detector start-session)

;; Add swatches to current session
(contract-call? .swatch-fatigue-detector add-swatch u1 "Off-White #1" 0xFFFFF0)

;; Calculate current fatigue score
(contract-call? .swatch-fatigue-detector calculate-fatigue tx-sender)
```

### Simulating Lighting Regret

```clarity
;; Register a paint color
(contract-call? .lighting-regret-simulator register-color "Perfect White" 0xFFFFFF)

;; Predict appearance under sunset lighting
(contract-call? .lighting-regret-simulator predict-regret u1 "sunset")

;; Get regret probability score
(contract-call? .lighting-regret-simulator get-regret-score u1)
```

## Contract Details

### Swatch Fatigue Detector

**Key Functions:**
- `start-session`: Initialize new comparison session
- `add-swatch`: Register swatch for comparison
- `calculate-fatigue`: Compute decision paralysis score
- `get-session-stats`: Retrieve session analytics
- `update-threshold`: Modify fatigue alert thresholds

**Constants:**
- `COGNITIVE-LIMIT`: Maximum recommended swatches (8)
- `FATIGUE-THRESHOLD`: Alert trigger point (75/100)
- `TIME-DECAY-FACTOR`: Session freshness weight

### Lighting Regret Simulator

**Key Functions:**
- `register-color`: Store paint color data
- `predict-regret`: Calculate appearance shift
- `add-lighting-scenario`: Configure custom lighting
- `get-regret-score`: Retrieve prediction results
- `record-actual-outcome`: Log real-world feedback

**Lighting Scenarios:**
- Natural daylight (north/south/east/west facing)
- LED cool white (5000K+)
- LED warm white (2700-3000K)
- Incandescent (2400K)
- Sunset/golden hour
- Overcast/cloudy conditions

## Development

### Running Tests
```bash
clarinet test
```

### Checking Contract Syntax
```bash
clarinet check
```

### Deploying to Testnet
```bash
clarinet integrate
```

## Use Cases

1. **Paint Retailers**: Provide data-driven guidance to overwhelmed customers
2. **Interior Designers**: Quantify and communicate color selection risks
3. **Paint Manufacturers**: Analyze decision fatigue patterns across product lines
4. **Homeowners**: Make informed decisions with regret probability scores
5. **Insurance Providers**: Offer "paint regret" coverage based on verified predictions

## Future Enhancements

- Integration with AR visualization tools
- Community voting on actual vs. predicted outcomes
- NFT certificates for "confident color choices"
- Multi-room color harmony analysis
- Seasonal lighting condition updates
- Integration with smart home lighting systems

## Contributing

Contributions welcome! Please submit pull requests with:
- Clear contract modifications
- Comprehensive test coverage
- Updated documentation
- Clarinet syntax validation passing

## License

MIT License - See LICENSE file for details

## Support

For questions or issues:
- Open a GitHub issue
- Contact: 237128165+fatimasuleiman35264-code@users.noreply.github.com

## Acknowledgments

Built with Clarity on the Stacks blockchain, bringing transparency and verifiability to the age-old challenge of paint selection.

---

*"Converting choosing 'off-white' into a 48-shade comparative analysis with decision paralysis scoring."*
