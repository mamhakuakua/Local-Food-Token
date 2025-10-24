# ðŸŒ¾ Local Food Token (LFT)

A Clarity smart contract that powers local food networks by connecting farmers directly with consumers through a blockchain-based token economy.

## ðŸŽ¯ Overview

The Local Food Token creates a sustainable ecosystem where:
- ðŸ‘©â€ðŸŒ¾ **Farmers** can register, list products, and earn rewards
- ðŸ›’ **Consumers** can purchase fresh local produce and earn loyalty points  
- ðŸ† **Community** benefits from transparent, traceable food supply chains

## âœ¨ Features

### ðŸŒ± For Farmers
- **Registration System**: Register as a verified local farmer
- **Product Management**: List products with detailed information (organic status, harvest dates, etc.)
- **Inventory Control**: Update quantities and deactivate sold-out items
- **Reward Earnings**: Earn LFT tokens for each sale (20% of purchase value)
- **Verification Benefits**: Get bonus tokens when verified by the platform

### ðŸ›ï¸ For Consumers
- **Direct Purchases**: Buy directly from local farmers using LFT tokens
- **Loyalty Program**: Earn loyalty points with every purchase (10% of spend)
- **Point Redemption**: Convert loyalty points back to LFT tokens
- **Purchase History**: Track all transactions and spending patterns

### ðŸª Token Economy
- **Fungible Token**: SIP-010 compliant LFT token
- **Initial Supply**: 10,000,000 LFT tokens
- **Farmer Incentives**: Registration bonus + verification bonus
- **Consumer Rewards**: Loyalty points convertible to tokens

## ðŸš€ Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Stacks wallet for testing

### Installation
1. Clone this repository
2. Run `clarinet check` to verify contract compilation
3. Use `clarinet console` to interact with the contract

### Basic Usage

#### Register as a Farmer
```clarity
(contract-call? .local-food-token register-farmer "Green Valley Farm" "123 Farm Road, Localtown")
```

#### Add a Product
```clarity
(contract-call? .local-food-token add-product 
  "Organic Tomatoes"
  "Fresh heirloom tomatoes, pesticide-free"
  u5000000  ;; 5 LFT per unit
  u100      ;; 100 units available
  "Vegetables"
  true      ;; Organic
  u1234567) ;; Harvest date (block height)
```

#### Purchase Products
```clarity
(contract-call? .local-food-token purchase-product u1 u5) ;; Buy 5 units of product #1
```

#### Redeem Loyalty Points
```clarity
(contract-call? .local-food-token redeem-loyalty-points u1000)
```

## ðŸ“‹ Contract Functions

### Public Functions
| Function | Description |
|----------|-------------|
| `register-farmer` | Register as a farmer (gets 1 LFT bonus) |
| `verify-farmer` | Admin function to verify farmers (gives 2 LFT bonus) |
| `add-product` | List a new product for sale |
| `update-product-quantity` | Update available quantity |
| `deactivate-product` | Remove product from active listings |
| `purchase-product` | Buy products with LFT tokens |
| `redeem-loyalty-points` | Convert loyalty points to LFT tokens |
| `transfer` | Transfer LFT tokens between users |
| `mint` | Admin function to mint new tokens |
| `burn` | Burn your own tokens |

### Read-Only Functions
| Function | Description |
|----------|-------------|
| `get-farmer` | Get farmer profile information |
| `get-product` | Get product details |
| `get-purchase` | Get purchase transaction details |
| `get-user-stats` | Get user purchase statistics |
| `get-balance` | Get LFT token balance |
| `get-contract-info` | Get contract statistics |


*Built with love for local food communities*
