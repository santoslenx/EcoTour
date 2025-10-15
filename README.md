# EcoTour - On-Chain Wildlife Tourism DAO 🗂️

EcoTour is a decentralized autonomous organization (DAO) for sustainable wildlife tourism built on the Stacks blockchain. It connects eco-conscious travelers with verified wildlife guides while ensuring conservation impact tracking and community-driven governance.

## Overview

EcoTour revolutionizes wildlife tourism by combining blockchain transparency with conservation accountability. Our platform enables:

- **Decentralized Governance**: Community-driven decision making on conservation initiatives and platform policies
- **Sustainable Tour Management**: Verified eco-guides offering wildlife experiences with measurable conservation impact
- **Conservation Tracking**: Real-time monitoring of environmental benefits from tourism activities
- **Token-Based Incentives**: Reward system for sustainable practices and conservation contributions
- **Transparent Fund Management**: On-chain treasury for conservation projects and guide compensation

## Core Features

### DAO Governance System
- **Proposal Creation**: Members can submit conservation proposals and platform improvements
- **Democratic Voting**: Token-weighted voting on all major decisions
- **Treasury Management**: Community control over conservation fund allocation
- **Member Management**: Decentralized membership verification and role assignment
- **Governance Token**: ECO tokens for voting rights and platform incentives

### Wildlife Tour Management
- **Guide Registration**: Verified eco-guides can register and offer tour services
- **Tour Booking System**: Secure booking with escrow-based payments
- **Conservation Impact Tracking**: Measurable environmental benefits from each tour
- **Rating & Review System**: Community feedback for guide accountability
- **Carbon Offset Integration**: Automatic carbon footprint calculation and offsetting

## Smart Contracts

### 1. DAO Governance Contract (`dao-governance.clar`)
Manages the decentralized governance of the EcoTour platform.

**Key Functions:**
- `create-proposal`: Submit new governance proposals
- `vote-on-proposal`: Cast votes on active proposals
- `execute-proposal`: Execute approved proposals
- `manage-membership`: Add/remove DAO members
- `distribute-tokens`: Manage ECO token distribution

**Governance Features:**
- Proposal voting with configurable thresholds
- Time-locked execution for security
- Treasury fund management
- Member role-based permissions
- Proposal categorization (Conservation, Platform, Treasury)

### 2. Tour Management Contract (`tour-management.clar`)
Handles tour bookings, guide management, and conservation tracking.

**Key Functions:**
- `register-guide`: Register as a verified eco-guide
- `create-tour`: List new wildlife tour offerings
- `book-tour`: Reserve and pay for tours
- `complete-tour`: Mark tours as completed with impact data
- `rate-guide`: Provide feedback on guide performance

**Tour Features:**
- Guide verification and certification tracking
- Escrow-based secure payments
- Conservation impact measurement
- Group size management for sustainability
- Seasonal availability tracking

## Data Structures

### Proposal Structure
```clarity
{
  creator: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  category: (string-ascii 20),
  votes-for: uint,
  votes-against: uint,
  total-votes: uint,
  status: (string-ascii 20),
  created-at: uint,
  voting-ends: uint,
  execution-delay: uint,
  conservation-impact: (optional uint)
}
```

### Tour Structure
```clarity
{
  guide: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  location: (string-ascii 100),
  duration-days: uint,
  max-participants: uint,
  price-per-person: uint,
  conservation-fee: uint,
  available-from: uint,
  available-to: uint,
  carbon-offset-included: bool,
  wildlife-species: (list 10 (string-ascii 30)),
  conservation-activities: (list 5 (string-ascii 50))
}
```

### Booking Structure
```clarity
{
  tour-id: uint,
  tourist: principal,
  participants: uint,
  total-cost: uint,
  conservation-contribution: uint,
  booking-date: uint,
  tour-date: uint,
  status: (string-ascii 20),
  payment-escrowed: bool,
  carbon-offset-amount: uint
}
```

## Usage Examples

### For DAO Members

1. **Create a Conservation Proposal**
```clarity
(contract-call? .dao-governance create-proposal 
  "Gorilla Habitat Protection"
  "Fund protection of 100 hectares of gorilla habitat in Rwanda"
  "conservation"
  u7200  ; 30 days voting period
  u86400) ; 1 day execution delay
```

2. **Vote on Proposals**
```clarity
(contract-call? .dao-governance vote-on-proposal u1 true u1000) ; proposal-id, support, token-weight
```

### For Eco-Guides

1. **Register as a Guide**
```clarity
(contract-call? .tour-management register-guide
  "Jane Wildlife Expert"
  "Certified wildlife biologist with 10 years experience"
  (list "Tanzania" "Kenya" "Rwanda")
  u95) ; guide rating
```

2. **Create a Tour Offering**
```clarity
(contract-call? .tour-management create-tour
  "Serengeti Migration Safari"
  "5-day sustainable safari tracking the Great Migration"
  "Serengeti National Park"
  u5      ; 5 days
  u8      ; max 8 participants  
  u500    ; $500 per person
  u50     ; $50 conservation fee
  u1640995200  ; available from timestamp
  u1672531200  ; available to timestamp
  true    ; carbon offset included
  (list "Wildebeest" "Zebra" "Lion" "Cheetah")
  (list "Anti-poaching support" "Community education"))
```

### For Tourists

1. **Book a Wildlife Tour**
```clarity
(contract-call? .tour-management book-tour
  u1          ; tour-id
  u2          ; number of participants
  u1656633600) ; preferred tour date
```

2. **Rate and Review Guide**
```clarity
(contract-call? .tour-management rate-guide
  u1    ; booking-id
  u95   ; rating (1-100)
  "Exceptional knowledge and commitment to conservation")
```

## Conservation Impact Tracking

EcoTour tracks and rewards measurable conservation impacts:

- **Habitat Protection**: Funding allocated per hectare protected
- **Community Benefits**: Local employment and income generation
- **Wildlife Monitoring**: Species population and health data
- **Carbon Offsetting**: CO2 reduction from sustainable practices
- **Education Impact**: Tourist education and awareness metrics

## Tokenomics

### ECO Token Distribution
- **Community Treasury**: 40% for conservation projects
- **Guide Rewards**: 25% for verified sustainable guides
- **Tourist Incentives**: 20% for eco-conscious travelers
- **Development Team**: 10% for platform development
- **Marketing & Partnerships**: 5% for ecosystem growth

### Token Utilities
- **Governance Voting**: Vote weight proportional to token holdings
- **Tour Discounts**: Token holders receive booking discounts
- **Conservation Staking**: Stake tokens for conservation project funding
- **Guide Certification**: Guides stake tokens for verification status
- **Carbon Credits**: Purchase carbon offsets with ECO tokens

## Security Features

- **Escrow Payments**: Tourist payments held securely until tour completion
- **Guide Verification**: Multi-step verification process for eco-guides
- **Conservation Auditing**: Third-party verification of impact claims
- **Dispute Resolution**: Community-driven conflict resolution
- **Time-locked Governance**: Execution delays for security

## Installation & Setup

1. **Prerequisites**
   - Clarinet CLI installed
   - Stacks wallet for testing
   - Node.js for testing environment

2. **Clone and Setup**
```bash
git clone <your-repo>
cd EcoTour
clarinet check
```

3. **Testing**
```bash
clarinet test
```

4. **Deployment**
```bash
clarinet deploy --testnet
```

## Contract Verification

Run contract syntax check:
```bash
clarinet check
```

## Project Structure

```
EcoTour/
├── contracts/
│   ├── dao-governance.clar        # DAO governance and voting
│   └── tour-management.clar       # Tour booking and guide management
├── tests/
│   ├── dao-governance_test.ts     # Governance contract tests
│   └── tour-management_test.ts    # Tour management tests
├── settings/
│   ├── Devnet.toml               # Development settings
│   ├── Testnet.toml              # Testnet settings
│   └── Mainnet.toml              # Mainnet settings
├── Clarinet.toml                 # Project configuration
├── package.json                  # Node.js dependencies
└── README.md                     # This file
```

## Roadmap

### Phase 1: Core Platform (Q4 2024)
- DAO governance implementation
- Basic tour booking system
- Guide registration and verification
- Initial conservation impact tracking

### Phase 2: Enhanced Features (Q1 2025)
- Mobile app integration
- Advanced conservation metrics
- Partnership with conservation organizations
- Multi-language support

### Phase 3: Ecosystem Expansion (Q2 2025)
- Integration with other eco-tourism platforms
- NFT certificates for conservation contributions
- Advanced analytics and reporting
- Global guide network expansion

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for your changes
4. Ensure `clarinet check` passes
5. Submit a pull request

## Conservation Partners

We collaborate with leading conservation organizations:
- WWF (World Wildlife Fund)
- WCS (Wildlife Conservation Society)
- African Wildlife Foundation
- Rainforest Alliance
- Local conservation communities

## License

MIT License - see LICENSE file for details

## Support

For support and questions:
- Create an issue in the repository
- Join our Discord community
- Visit our documentation at [docs.ecotour.org]

## Impact Metrics

Since launch (targets):
- **$500K+** raised for conservation projects
- **50+** verified eco-guides onboarded
- **1000+** sustainable tours completed
- **10K acres** of habitat protected
- **5K tons** CO2 offset through sustainable tourism

---

**Building sustainable wildlife tourism through blockchain innovation** 🌍🦁🌱