# WarrantyPool

A low-priority pool for warranty claim payments, securing tokenized funds that are released only when a product failure is confirmed by authorized validators.

## Overview

WarrantyPool is a Clarity smart contract built on the Stacks blockchain that manages warranty claim payments through a decentralized pool system. The contract enables manufacturers to register products with warranty coverage, customers to contribute funds to the warranty pool, and authorized validators to confirm product failures before payments are released.

## Features

- **Decentralized Warranty Fund Management**: Secure pooled funds for warranty claims using blockchain technology
- **Product Registration**: Manufacturers can register products with specified warranty amounts
- **Customer Contributions**: Anyone can deposit STX tokens into the warranty pool
- **Claim Submission**: Customers can submit warranty claims for registered products
- **Validator Authorization**: Contract owner can authorize trusted validators to confirm product failures
- **Claim Confirmation**: Authorized validators review and confirm legitimate warranty claims
- **Automated Payment Release**: Confirmed claims trigger automatic payment from the pool to claimants
- **Contribution Tracking**: Track individual customer contributions to the warranty pool
- **Emergency Withdrawal**: Contract owner has emergency withdrawal capability
- **Transparent Accounting**: All transactions and balances are publicly verifiable on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Token Standard**: STX (native Stacks token)

### Contract Architecture

The contract manages four primary data structures:

1. **Products Map**: Stores registered warranty products with manufacturer info and warranty amounts
2. **Warranty Claims Map**: Tracks all submitted claims with status and validation data
3. **Validators Map**: Maintains list of authorized validators
4. **Customer Contributions Map**: Records individual customer deposits to the pool

### State Variables

- `pool-balance`: Current total balance of STX in the warranty pool
- `total-claims-paid`: Cumulative amount paid out for warranty claims
- `claim-counter`: Incrementing counter for unique claim IDs

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WarrantyPool
```

2. Navigate to the contract directory:
```bash
cd WarrantyPool_contract
```

3. Install dependencies (if applicable):
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### 1. Deposit Funds to Pool

Customers or manufacturers can deposit STX tokens into the warranty pool:

```clarity
(contract-call? .WarrantyPool deposit-to-pool u1000000)
```

This deposits 1 STX (1,000,000 micro-STX) into the warranty pool.

### 2. Register a Product

Manufacturers register products with warranty coverage:

```clarity
(contract-call? .WarrantyPool register-product u1 u500000)
```

Registers product with ID 1 and a warranty amount of 0.5 STX.

### 3. Submit a Warranty Claim

Customers submit claims for product failures:

```clarity
(contract-call? .WarrantyPool submit-claim u1 u500000 "Screen malfunction after 3 months")
```

Submits a claim for product ID 1 requesting 0.5 STX with a description.

### 4. Authorize a Validator

Contract owner authorizes a validator to confirm claims:

```clarity
(contract-call? .WarrantyPool set-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM true)
```

### 5. Confirm a Claim

Authorized validator confirms a legitimate claim:

```clarity
(contract-call? .WarrantyPool confirm-claim u1)
```

Confirms claim ID 1 as valid.

### 6. Release Payment

Once confirmed, anyone can trigger the payment release:

```clarity
(contract-call? .WarrantyPool release-payment u1)
```

Releases payment for claim ID 1 to the claimant.

### 7. Query Pool Balance

Check the current warranty pool balance:

```clarity
(contract-call? .WarrantyPool get-pool-balance)
```

### 8. Query Claim Information

Retrieve details about a specific claim:

```clarity
(contract-call? .WarrantyPool get-claim u1)
```

## Contract Functions Documentation

### Public Functions

#### deposit-to-pool
```clarity
(define-public (deposit-to-pool (amount uint)))
```
Deposits STX tokens into the warranty pool.
- **Parameters**: `amount` - Amount in micro-STX to deposit
- **Returns**: `(response uint uint)` - Amount deposited or error code
- **Errors**: `err-invalid-amount` (u106) if amount is zero or negative

#### register-product
```clarity
(define-public (register-product (product-id uint) (warranty-amount uint)))
```
Registers a new product with warranty coverage.
- **Parameters**:
  - `product-id` - Unique identifier for the product
  - `warranty-amount` - Maximum warranty claim amount in micro-STX
- **Returns**: `(response uint uint)` - Product ID or error code
- **Errors**:
  - `err-already-exists` (u102) if product ID already registered
  - `err-invalid-amount` (u106) if warranty amount is zero

#### deactivate-product
```clarity
(define-public (deactivate-product (product-id uint)))
```
Deactivates a product's warranty coverage.
- **Parameters**: `product-id` - Product to deactivate
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-not-found` (u101) if product doesn't exist
  - `err-unauthorized` (u105) if caller is not the manufacturer
- **Access**: Manufacturer only

#### submit-claim
```clarity
(define-public (submit-claim (product-id uint) (claim-amount uint) (description (string-ascii 256))))
```
Submits a warranty claim for a product failure.
- **Parameters**:
  - `product-id` - Product under warranty
  - `claim-amount` - Amount claimed in micro-STX
  - `description` - Description of the failure (max 256 characters)
- **Returns**: `(response uint uint)` - New claim ID or error code
- **Errors**:
  - `err-not-found` (u101) if product doesn't exist or is inactive
  - `err-invalid-amount` (u106) if claim amount exceeds warranty amount or is zero

#### confirm-claim
```clarity
(define-public (confirm-claim (claim-id uint)))
```
Confirms a warranty claim as valid after verification.
- **Parameters**: `claim-id` - ID of claim to confirm
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-not-found` (u101) if claim doesn't exist
  - `err-unauthorized` (u105) if caller is not an authorized validator
  - `err-claim-already-processed` (u104) if claim already confirmed or paid
- **Access**: Authorized validators only

#### release-payment
```clarity
(define-public (release-payment (claim-id uint)))
```
Releases payment for a confirmed warranty claim.
- **Parameters**: `claim-id` - ID of confirmed claim
- **Returns**: `(response uint uint)` - Amount paid or error code
- **Errors**:
  - `err-not-found` (u101) if claim doesn't exist
  - `err-claim-not-confirmed` (u107) if claim not yet confirmed
  - `err-claim-already-processed` (u104) if already paid
  - `err-insufficient-funds` (u103) if pool balance is too low

#### set-validator
```clarity
(define-public (set-validator (validator principal) (authorized bool)))
```
Authorizes or deauthorizes a validator.
- **Parameters**:
  - `validator` - Principal address to authorize/deauthorize
  - `authorized` - True to authorize, false to deauthorize
- **Returns**: `(response bool uint)`
- **Errors**: `err-owner-only` (u100) if caller is not contract owner
- **Access**: Contract owner only

#### emergency-withdraw
```clarity
(define-public (emergency-withdraw (amount uint)))
```
Emergency withdrawal function for contract owner.
- **Parameters**: `amount` - Amount to withdraw in micro-STX
- **Returns**: `(response uint uint)`
- **Errors**:
  - `err-owner-only` (u100) if caller is not contract owner
  - `err-insufficient-funds` (u103) if amount exceeds pool balance
- **Access**: Contract owner only

### Read-Only Functions

#### get-pool-balance
```clarity
(define-read-only (get-pool-balance))
```
Returns the current warranty pool balance in micro-STX.

#### get-total-claims-paid
```clarity
(define-read-only (get-total-claims-paid))
```
Returns the total amount paid out for all claims in micro-STX.

#### get-product
```clarity
(define-read-only (get-product (product-id uint)))
```
Returns product information including manufacturer, warranty amount, and active status.

#### get-claim
```clarity
(define-read-only (get-claim (claim-id uint)))
```
Returns complete claim information including status, amounts, and validator details.

#### is-validator
```clarity
(define-read-only (is-validator (validator principal)))
```
Checks if a principal is an authorized validator.

#### get-contribution
```clarity
(define-read-only (get-contribution (contributor principal)))
```
Returns the total contribution amount for a specific contributor.

#### get-contract-owner
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner's principal address.

#### get-claim-counter
```clarity
(define-read-only (get-claim-counter))
```
Returns the current claim counter value.

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet for testnet
2. Fund your wallet with testnet STX from the [faucet](https://explorer.hiro.so/sandbox/faucet?chain=testnet)
3. Deploy using Clarinet:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure your wallet has sufficient STX for deployment costs
2. Update the mainnet configuration in `settings/Mainnet.toml`
3. Deploy to mainnet:

```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. **Authorize Validators**: Call `set-validator` to authorize trusted validators
2. **Fund the Pool**: Initial deposit to the warranty pool using `deposit-to-pool`
3. **Register Products**: Manufacturers should register their products with `register-product`
4. **Verify Deployment**: Use read-only functions to verify contract state

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to authorize validators and perform emergency withdrawals
- **Manufacturers**: Can only deactivate their own registered products
- **Validators**: Must be explicitly authorized by contract owner to confirm claims
- **Public Functions**: Pool deposits, product registration, claim submission, and payment release are public

### Security Considerations

1. **Validator Trust**: The security of the system depends on the integrity of authorized validators. Choose validators carefully.

2. **Emergency Withdrawal**: The contract owner has emergency withdrawal capability. This is a centralization point that should be managed responsibly, potentially through a multi-sig wallet.

3. **Pool Solvency**: Ensure the warranty pool maintains sufficient balance to cover potential claims. Monitor pool balance regularly.

4. **Claim Validation**: Claims must be confirmed by authorized validators before payment release. This two-step process prevents fraudulent claims.

5. **No Refunds**: The current implementation does not include a refund mechanism for contributions. Contributors should be aware funds are locked in the warranty pool.

6. **Amount Validation**: All amount parameters are validated to prevent zero or negative values and ensure claims don't exceed warranty amounts.

7. **Immutable Product Registration**: Once registered, product IDs cannot be reused even after deactivation.

### Recommended Practices

- Use multi-signature wallets for contract owner account
- Implement off-chain validation processes before on-chain claim confirmation
- Regularly audit validator performance and authorization status
- Monitor pool balance and contribution patterns for anomalies
- Maintain adequate pool funding relative to outstanding warranty coverage
- Document and communicate validator criteria and claim validation processes
- Consider implementing time-locks for claim confirmation and payment release
- Set up monitoring and alerting for contract events

### Error Codes Reference

- `u100` - Owner-only function called by non-owner
- `u101` - Resource not found (product or claim)
- `u102` - Resource already exists (duplicate product ID)
- `u103` - Insufficient funds in warranty pool
- `u104` - Claim already processed (confirmed or paid)
- `u105` - Unauthorized action
- `u106` - Invalid amount (zero or exceeds warranty)
- `u107` - Claim not confirmed by validator

## License

This project's license should be specified by the project maintainers.

## Contributing

Contributions are welcome. Please ensure all tests pass and follow Clarity best practices when submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
