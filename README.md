# 🚗 Vehicle Sale Escrow + Title Coordination

A secure Clarity smart contract for vehicle sales that holds funds in escrow until VIN/title transfer and inspections are confirmed on the Stacks blockchain.

## ✨ Features

- 🔒 **Secure Fund Escrow** - Holds buyer funds safely until all conditions are met
- 📋 **Inspection Verification** - Confirms vehicle inspection before fund release
- 📄 **Title Transfer Tracking** - Verifies proper title/VIN documentation
- ⏰ **Time-based Expiration** - Built-in escrow expiration for buyer protection
- 🔧 **Flexible Extension** - Parties can extend escrow duration if needed
- ❌ **Cancellation Support** - Safe fund recovery for cancelled transactions

## 🏗️ Contract Structure

### Core Functions

#### `create-escrow`
Creates a new vehicle sale escrow with buyer funds held in contract.

**Parameters:**
- `seller` - Principal address of the vehicle seller
- `inspector` - Optional inspector principal (can be none)
- `amount` - STX amount to hold in escrow (microSTX)
- `vin` - Vehicle identification number (17 characters)
- `title-number` - Title document number (minimum 5 characters)
- `duration` - Escrow duration in blocks

#### `confirm-inspection`
Marks vehicle inspection as passed. Can be called by buyer, seller, or designated inspector.

**Parameters:**
- `escrow-id` - Unique escrow identifier

#### `confirm-title-transfer`
Confirms VIN/title transfer completion. Can be called by buyer or seller.

**Parameters:**
- `escrow-id` - Unique escrow identifier

#### `cancel-escrow`
Cancels escrow and refunds buyer. Available to buyer/seller or automatically after expiration.

**Parameters:**
- `escrow-id` - Unique escrow identifier

#### `extend-escrow`
Extends escrow expiration by additional blocks. Requires buyer or seller authorization.

**Parameters:**
- `escrow-id` - Unique escrow identifier
- `additional-blocks` - Number of blocks to add to expiration

## 📖 Usage Example

```clarity
;; 1. Create escrow (buyer calls this)
(contract-call? .Vehicle-Sale-Escrow create-escrow 
  'SP1SELLER123...
  (some 'SP1INSPECTOR456...)
  u1000000  ;; 1 STX in microSTX
  "1HGBH41JXMN109186"
  "TX12345ABC"
  u1008)  ;; ~7 days at 10 min blocks

;; 2. Confirm inspection passed
(contract-call? .Vehicle-Sale-Escrow confirm-inspection u1)

;; 3. Confirm title transferred  
(contract-call? .Vehicle-Sale-Escrow confirm-title-transfer u1)

;; Funds automatically released to seller when both conditions met!
```

## 🔍 Read-Only Functions

- `get-escrow` - Returns full escrow details
- `get-escrow-funds` - Returns held fund amount
- `get-total-escrows` - Returns total number of escrows created
- `is-escrow-ready` - Checks if all conditions are met
- `is-escrow-expired` - Checks if escrow has expired
- `get-escrow-status` - Returns current escrow status

## 🚨 Error Codes

- `u100` - Owner only operation
- `u101` - Escrow not found
- `u102` - Invalid state transition
- `u103` - Insufficient funds
- `u104` - Unauthorized access
- `u105` - Escrow already exists
- `u106` - Escrow expired

## 🛡️ Security Features

- **Multi-party Authorization** - Critical actions require proper party authorization
- **State Validation** - Prevents invalid state transitions
- **Expiration Protection** - Automatic buyer fund recovery after expiration
- **Input Validation** - VIN and title number format requirements
- **Fund Safety** - Contract holds funds securely until completion

## 🚀 Deployment

1. Install Clarinet CLI
2. Clone this repository
3. Run `clarinet check` to validate contract
4. Deploy using `clarinet deploy`

## 🧪 Testing

Run the test suite with:
```bash
clarinet test
```

## 📝 License

MIT License - Vehicle sale transactions made secure and trustworthy! 🤝
