
The Property Fraction Protocol enables fractional ownership of real estate assets on the Stacks blockchain. Property owners can tokenize their real estate holdings into divisible ownership units, allowing multiple investors to co-own properties and receive proportional rental income distributions.

## Core Functionality

### Property Tokenization
- Property owners register real estate assets with detailed metadata
- Each property is divided into a fixed number of ownership fractions
- Fractions represent tradeable ownership stakes in the underlying asset

### Ownership Management
- Investors purchase fractions to become co-owners
- Ownership stakes are tracked on-chain with complete transparency
- Transfer mechanisms allow fractions to change hands between participants

### Rental Income Distribution
- Property managers deposit rental revenue into the contract
- Dividends are calculated proportionally based on fraction ownership
- Co-owners can claim their share of accumulated rental income at any time

### Governance & Controls
- Property listing requires manager authorization
- Price setting and fraction allocation controlled by property managers
- Withdrawal system ensures fair distribution of rental proceeds

## Technical Architecture

### Data Structures
- **Properties**: Comprehensive records of tokenized real estate assets
- **Ownership Registry**: Mapping of fractions to owner addresses
- **Dividend Pools**: Accumulated rental income per property
- **Claim Tracking**: Individual owner dividend withdrawal history

### Key Operations
- Property registration and initialization
- Fraction purchase and ownership transfer
- Rental deposit and dividend calculation
- Claim processing and balance updates

## Use Cases

1. **Real Estate Investment**: Lower barrier to entry for property investment
2. **Liquidity Enhancement**: Convert illiquid real estate into tradeable fractions
3. **Passive Income**: Automated distribution of rental revenue to co-owners
4. **Portfolio Diversification**: Own fractions across multiple properties

## Getting Started

### Prerequisites
- Clarinet CLI installed
- STX tokens for transaction fees and property purchases

### Installation
```bash
clarinet console
```

### Register a Property
Property managers can list real estate assets by calling the registration function with property details, total fractions, and price per fraction.

### Purchase Fractions
Investors buy ownership stakes by specifying the property ID and number of fractions desired, transferring the required STX amount.

### Claim Dividends
Co-owners withdraw their accumulated rental income based on their ownership percentage and rental deposits made to date.

## Security Considerations

- Only authorized property managers can register assets
- Ownership verification prevents unauthorized transfers
- Arithmetic operations protected against overflow/underflow
- Dividend calculations ensure accurate proportional distribution

## Development

### Run Syntax Check
```bash
clarinet check
```

### Execute Tests
```bash
npm test
```

## License

MIT License
