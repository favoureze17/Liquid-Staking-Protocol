# AquaFlow Liquid Staking Protocol

AquaFlow is a next-generation liquid staking protocol built on the Stacks blockchain that allows users to earn yield on their STX tokens while maintaining liquidity through the innovative AquaFlow token system.

## 🌊 Overview

AquaFlow revolutionizes STX staking by providing users with liquid tokens (aquaFlow tokens) that represent their staked STX. This enables users to:

- **Maintain Liquidity**: Continue using staked assets through liquid tokens
- **Earn Yield**: Generate consistent returns on deposited STX
- **Flexible Withdrawals**: Withdraw partially or completely at any time
- **Emergency Safety**: Access emergency withdrawal functionality
- **Pool Participation**: Join specialized yield pools with enhanced rewards

## ✨ Key Features

### 🔄 Liquid Staking
- Deposit STX and receive aquaFlow tokens at a 1:1 ratio
- Use aquaFlow tokens while earning yield on original STX
- Seamless conversion back to STX when needed

### 📈 Yield Generation
- Configurable yield rates with block-based reward calculation
- Automatic compound yield through continuous accrual
- Harvest rewards independently of principal withdrawal

### 🛡️ Security & Flexibility
- Emergency withdrawal functionality
- Pause/unpause protocol controls
- Owner-only administrative functions
- Minimum deposit requirements for security

### 🏊 Yield Pools
- Create specialized pools with custom reward multipliers
- Enhanced yields for different staking strategies
- Pool-specific position tracking

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro, Xverse, etc.)
- STX tokens for staking
- Basic understanding of liquid staking concepts

### Deployment
1. Deploy the AquaFlow contract to Stacks blockchain
2. Initialize the protocol using `initialize-protocol`
3. Configure yield rates and minimum deposits as needed

### Usage

#### Depositing STX
```clarity
;; Deposit 10 STX and receive 10 aquaFlow tokens
(contract-call? .aquaflow-protocol deposit-stx u10000000)
```

#### Harvesting Yield
```clarity
;; Claim accumulated yield rewards
(contract-call? .aquaflow-protocol harvest-yield)
```

#### Withdrawing STX
```clarity
;; Withdraw 5 STX by burning 5 aquaFlow tokens
(contract-call? .aquaflow-protocol withdraw-stx u5000000)
```

## 📊 Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `deposit-stx` | Stake STX and receive aquaFlow tokens | `amount: uint` |
| `increase-deposit` | Add more STX to existing position | `additional-amount: uint` |
| `harvest-yield` | Claim pending yield rewards | None |
| `withdraw-stx` | Withdraw STX using aquaFlow tokens | `aqua-token-amount: uint` |
| `emergency-withdraw` | Instant withdrawal (forfeit rewards) | None |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-staker-position` | Get user's staking position | Position details |
| `get-total-deposited` | Total STX in protocol | `uint` |
| `calculate-pending-yield` | Calculate user's pending rewards | `uint` |
| `get-aqua-balance` | Get user's aquaFlow token balance | `uint` |
| `get-protocol-info` | Get protocol statistics | Protocol info object |

### Administrative Functions

| Function | Description | Access |
|----------|-------------|--------|
| `set-yield-rate` | Update yield rate | Owner only |
| `set-minimum-deposit` | Update minimum deposit | Owner only |
| `pause-protocol` | Pause all operations | Owner only |
| `unpause-protocol` | Resume operations | Owner only |
| `create-yield-pool` | Create new yield pool | Owner only |

## 🏗️ Architecture

### Core Components

1. **Staker Positions**: Track individual user deposits and metadata
2. **AquaFlow Tokens**: Fungible tokens representing staked STX
3. **Yield Calculation**: Block-based reward accrual system  
4. **Yield Pools**: Enhanced reward mechanisms
5. **Emergency Systems**: Safety mechanisms for user protection

### Data Structures

```clarity
;; Staker position tracking
(define-map staker-positions
  { staker: principal }
  {
    deposit-amount: uint,
    deposit-block: uint,
    last-harvest-block: uint,
    aqua-tokens: uint
  }
)

;; Yield pool configuration  
(define-map yield-pools
  { pool-id: uint }
  {
    pool-deposits: uint,
    multiplier: uint,
    is-active: bool
  }
)
```

## 🔒 Security Features

- **Owner Controls**: Critical functions restricted to contract owner
- **Pause Mechanism**: Ability to halt operations in emergencies  
- **Minimum Deposits**: Prevent dust attacks and ensure viable positions
- **Emergency Withdrawals**: Always allow users to exit positions
- **Balance Validations**: Comprehensive checks on all token operations

## 📈 Yield Mechanics

### Reward Calculation
```
Pending Yield = (Deposit Amount × Yield Rate × Blocks Elapsed) / 100,000
```

### Default Parameters
- **Yield Rate**: 100 (1% per 1000 blocks)
- **Minimum Deposit**: 1,000,000 microSTX (1 STX)
- **Token Ratio**: 1:1 (STX to aquaFlow tokens)

## 🧪 Testing

### Test Coverage
- Unit tests for all public functions
- Integration tests for complete user flows
- Edge case testing for security scenarios
- Gas optimization validation

### Test Commands
```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/aquaflow_test.ts

# Check contract syntax
clarinet check
```

## 🤝 Contributing

We welcome contributions to AquaFlow! Please see our contributing guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Setup
```bash
# Install Clarinet
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.8.0/clarinet-linux-x64.tar.gz | tar xz

# Clone repository
git clone https://github.com/your-org/aquaflow-protocol.git
cd aquaflow-protocol

# Initialize project
clarinet new aquaflow-protocol
```

## 🙏 Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language developers
- DeFi community for liquid staking innovations
- Beta testers and early contributors
