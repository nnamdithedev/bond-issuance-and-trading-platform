# BondForge - Decentralized Bond Protocol

**Where Trust Bonds with Capital**

## Overview

BondForge is a decentralized bond issuance and trading platform on the Stacks blockchain. It enables trustless bond creation, subscription, and maturity management through smart contracts, eliminating traditional intermediaries.

## Features

- **Bond Issuance**: Create customizable bond offerings with flexible terms
- **Yield Investment**: Investors can subscribe to bond offerings
- **Automatic Maturity**: Smart contract handles bond maturation and payouts
- **Treasury Management**: Transparent fund management for all participants

## Contract Functions

### Public Functions

- `issue-bond-offering(principal-amount, coupon-rate, maturity-period)`: Issue a new bond offering
- `subscribe-to-bond(instrument-id)`: Subscribe to an available bond offering
- `redeem-at-maturity(instrument-id)`: Redeem matured bonds for principal plus yield

### Read-Only Functions

- `get-bond-details(instrument-id)`: Retrieve bond instrument information
- `get-treasury-balance(participant)`: Check user's treasury balance
- `get-bondforge-overview()`: View platform overview and statistics

## Bond Status Flow

1. `OPEN_FOR_SUBSCRIPTION` - Bond offering available for investment
2. `ACTIVE` - Bond has been subscribed and is earning yield
3. `MATURED` - Bond has reached maturity and been redeemed

## Getting Started

1. Deploy the contract to your Stacks network
2. Bond issuers call `issue-bond-offering` to create new bond instruments
3. Investors use `subscribe-to-bond` to invest in available offerings
4. At maturity, issuers call `redeem-at-maturity` to complete the bond lifecycle

## Bond Parameters

- **Principal Amount**: The face value of the bond
- **Coupon Rate**: Annual interest rate (in basis points)
- **Maturity Period**: Duration in blocks until bond maturity

## Use Cases

- **Corporate Funding**: Companies can raise capital through bond issuance
- **DeFi Lending**: Decentralized fixed-income investment opportunities
- **Treasury Management**: Institutional treasury management solutions
- **Yield Farming**: Structured yield-generating instruments

## Error Codes

- `u100`: Not bond issuer
- `u101`: Bond already subscribed
- `u102`: Insufficient funds
- `u103`: Bond inactive
- `u104`: Bond not matured

## Security Measures

- Issuer-only redemption rights
- Fund sufficiency checks before transactions
- Block-height based maturity validation
- Atomic treasury operations