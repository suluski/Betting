# Betting - Decentralized Betting Oracle

A secure, decentralized smart contract for creating and managing cryptocurrency price prediction markets on the Stacks blockchain.

## Overview

Betcast enables users to create prediction markets for cryptocurrency price movements and place wagers on outcomes. The contract implements robust validation, configurable parameters, and a settlement mechanism for resolving markets.

## Features

- **Market Creation**: Create prediction markets with custom prompts and deadlines
- **Decentralized Wagering**: Place bets on market outcomes with STX tokens
- **Configurable Parameters**: Adjust settlement windows and wager limits
- **Admin Controls**: Secure administrative functions with ownership verification
- **Input Validation**: Comprehensive validation to prevent invalid operations

## Contract Architecture

### Constants

#### Error Codes
- `ERR-BAD-DEADLINE (u1)`: Invalid market deadline
- `ERR-MARKET-INACTIVE (u2)`: Market is not active
- `ERR-MARKET-CLOSED (u3)`: Market has been closed
- `ERR-BAD-WAGER (u4)`: Invalid wager amount
- `ERR-MARKET-MISSING (u5)`: Market does not exist
- `ERR-LOW-BALANCE (u6)`: Insufficient balance
- `ERR-MARKET-LIVE (u7)`: Market is still live
- `ERR-WAGER-MISSING (u8)`: Wager not found
- `ERR-MARKET-UNRESOLVED (u9)`: Market outcome not resolved
- `ERR-WAGER-FAILED (u10)`: Wager operation failed
- `ERR-MARKET-LAPSED (u11)`: Market has expired
- `ERR-MARKET-CURRENT (u12)`: Market is currently active
- `ERR-NOT-ALLOWED (u13)`: Unauthorized operation
- `ERR-WAGER-TOO-SMALL (u14)`: Wager below minimum
- `ERR-WAGER-TOO-LARGE (u15)`: Wager above maximum
- `ERR-BAD-PARAMS (u16)`: Invalid parameters

#### Validation Limits
- `BLOCKS-MAX-DEADLINE (52560)`: Maximum ~1 year for market deadline
- `BLOCKS-MIN-DEADLINE (144)`: Minimum ~1 day for market deadline
- `BLOCKS-MAX-EXPIRY (105120)`: Maximum ~2 years for settlement period
- `CHARS-MIN-QUERY (10)`: Minimum query length

### Data Structures

#### Markets (`price-markets`)
```clarity
{
  market-id: uint,
  prompt: string-ascii 256,
  outcome: optional bool,
  close-height: uint,
  settle-height: uint,
  arbiter: principal
}
```

#### Wagers (`user-wagers`)
```clarity
{
  market-id: uint,
  bettor: principal,
  wager-size: uint,
  bet-direction: bool
}
```

### Configuration Variables

- `settle-window`: Default settlement window (default: 10,000 blocks)
- `wager-floor`: Minimum wager amount (default: 10 STX)
- `wager-ceiling`: Maximum wager amount (default: 1,000,000 STX)

## Public Functions

### Market Management

#### `init-price-market`
Creates a new prediction market.

**Parameters:**
- `prompt` (string-ascii 256): Market question/description (10-256 characters)
- `close-height` (uint): Block height when market closes for new wagers

**Returns:** Market ID

**Validations:**
- Prompt length between 10-256 characters
- Deadline between 144-52,560 blocks in the future
- Settlement period within valid range

```clarity
(init-price-market "Will BTC reach $100k by block 500000?" u500000)
```

### Wagering

#### `submit-wager`
Place or increase a wager on a market outcome.

**Parameters:**
- `market-id` (uint): ID of the target market
- `bet-direction` (bool): Prediction (true/false)
- `wager-size` (uint): Amount to wager in STX

**Returns:** Transaction result

**Validations:**
- Market exists and is open
- Wager size within floor/ceiling limits
- Combined wagers don't exceed ceiling
- Sufficient balance

```clarity
(submit-wager u1 true u100)
```

### Administrative Functions

#### `update-settle-window`
Update the default settlement window.

**Parameters:**
- `new-window` (uint): New settlement window in blocks (1,000-52,560)

**Access:** Admin only

```clarity
(update-settle-window u15000)
```

#### `update-wager-floor`
Update the minimum wager amount.

**Parameters:**
- `new-amount` (uint): New minimum wager (1 - wager-ceiling)

**Access:** Admin only

```clarity
(update-wager-floor u50)
```

#### `update-wager-ceiling`
Update the maximum wager amount.

**Parameters:**
- `new-amount` (uint): New maximum wager (wager-floor - 1,000,000,000,000)

**Access:** Admin only

```clarity
(update-wager-ceiling u5000000)
```

#### `reassign-admin`
Transfer administrative rights to a new address.

**Parameters:**
- `new-admin` (principal): New administrator address

**Access:** Admin only

```clarity
(reassign-admin 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Read-Only Functions

### `fetch-admin-address`
Returns the current administrator address.

```clarity
(fetch-admin-address)
```

## Security Features

1. **Input Validation**: All parameters validated against defined limits
2. **Access Control**: Admin-only functions protected by sender verification
3. **Balance Checks**: Ensures users have sufficient funds before transfers
4. **Market State Validation**: Prevents operations on closed/invalid markets
5. **Overflow Protection**: Combined wager limits prevent excessive positions

## Usage Example

```clarity
;; Create a market
(contract-call? .betcast init-price-market 
  "Will ETH surpass $5000 by block 600000?" 
  u600000)

;; Place a wager
(contract-call? .betcast submit-wager u1 true u1000)

;; Admin: Update configuration
(contract-call? .betcast update-wager-floor u25)
```

## Development & Testing

### Prerequisites
- Clarity CLI
- Stacks blockchain node or testnet access

### Deployment
1. Deploy contract to Stacks blockchain
2. Verify admin address is set correctly
3. Configure settlement window and wager limits as needed

### Testing Considerations
- Test with various prompt lengths
- Verify deadline validation with edge cases
- Test wager accumulation and limits
- Verify admin access controls

## Limitations & Future Enhancements

**Current Limitations:**
- Market resolution not fully implemented
- No payout mechanism included
- Single administrator model

**Potential Enhancements:**
- Multi-signature admin controls
- Automated oracle integration for resolution
- Payout distribution mechanism
- Market cancellation functionality
- Fee structure implementation

