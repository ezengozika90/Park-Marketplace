# Decentralized Parking Space Management System

A comprehensive blockchain-based smart contract for parking space allocation, reservation, and payment processing built on the Stacks blockchain using Clarity.

## Overview

This smart contract enables property owners to list parking spots, allows users to reserve and pay for parking sessions, and provides automated revenue distribution with reputation tracking and performance analytics. The system operates as a decentralized platform for managing parking resources with transparent pricing and automated payments.

## Key Features

### For Parking Spot Owners
- Register and list parking spaces with custom pricing
- Configure spot categories (standard, accessible, electric vehicle, premium)
- Set hourly rates and enable/disable spots
- Automatic revenue distribution (90% to owner, 10% platform fee)
- Performance analytics for each parking spot

### For Users
- Search and reserve available parking spots
- Advance reservations with prepayment
- Real-time parking session management
- Account balance system for seamless payments
- Reputation scoring based on parking behavior

### Platform Features
- Automated payment processing
- Overstay penalty calculation
- Reservation management with partial refunds
- Historical session tracking
- User activity metrics and reputation system
- Emergency spot release capabilities

## Parking Spot Categories

The system supports four parking spot categories:

1. **Standard** (category-standard: u1) - Regular parking spaces
2. **Accessible** (category-accessible: u2) - Handicapped-accessible spaces
3. **Electric Vehicle** (category-electric-vehicle: u3) - EV charging spots
4. **Premium** (category-premium: u4) - Premium parking locations

## Error Codes

- `u100` - Unauthorized access
- `u101` - Parking spot not found
- `u102` - Parking spot occupied
- `u103` - Parking spot available (when expecting occupied)
- `u104` - Invalid amount
- `u105` - Reservation already exists
- `u106` - Reservation not found
- `u107` - Reservation expired
- `u108` - Insufficient funds
- `u109` - Invalid timestamp
- `u110` - Parking spot disabled
- `u111` - Already checked out
- `u112` - Invalid spot category
- `u113` - Invalid parameters

## Core Functions

### Parking Spot Management

#### register-new-parking-spot
Registers a new parking spot with location and pricing details.

**Parameters:**
- `location-description` (string-ascii 100) - Physical location description
- `category-type` (uint) - Spot category (1-4)
- `hourly-rate` (uint) - Hourly parking rate in microSTX

**Returns:** Assigned spot ID

**Example:**
```clarity
(register-new-parking-spot "123 Main St, Downtown" u1 u1000000)
```

#### modify-parking-spot-settings
Updates pricing and operational status for an existing spot (owner only).

**Parameters:**
- `spot-id` (uint) - Parking spot identifier
- `updated-rate` (uint) - New hourly rate
- `enabled-status` (bool) - Operational status

**Returns:** Success boolean

### Account Management

#### add-funds-to-account
Deposits funds into user account for parking transactions.

**Parameters:**
- `deposit-amount` (uint) - Amount to deposit in microSTX

**Returns:** Success boolean

#### withdraw-account-balance
Withdraws available balance from user account.

**Parameters:**
- `withdrawal-amount` (uint) - Amount to withdraw in microSTX

**Returns:** Transaction result

### Reservation Management

#### create-parking-reservation
Creates an advance reservation for a parking spot.

**Parameters:**
- `spot-id` (uint) - Parking spot identifier
- `reservation-start` (uint) - Start time (block height)
- `reservation-duration` (uint) - Duration in blocks

**Returns:** Reservation ID

**Notes:**
- Maximum reservation duration configurable by administrator
- Prepayment required based on calculated cost
- 80% refund available for cancellations before start time

#### cancel-parking-reservation
Cancels an existing reservation with partial refund.

**Parameters:**
- `reservation-id` (uint) - Reservation identifier

**Returns:** Refund amount

### Parking Session Management

#### initiate-parking-session
Checks into a parking spot and starts a session.

**Parameters:**
- `spot-id` (uint) - Parking spot identifier

**Returns:** Session ID

**Notes:**
- Validates reservation if one exists
- Must match reservation holder if spot is reserved
- Records start timestamp for billing

#### complete-parking-session
Completes parking session and processes final payment.

**Parameters:**
- `spot-id` (uint) - Parking spot identifier

**Returns:** Object containing total cost, duration, and penalties

**Payment Distribution:**
- 90% to spot owner
- 10% platform commission
- Additional penalties for overstays or insufficient funds

### Read-Only Functions

#### get-parking-spot-details
Retrieves complete information about a parking spot.

**Parameters:**
- `spot-id` (uint) - Parking spot identifier

**Returns:** Spot details or none

#### get-user-account-balance
Checks user account balance.

**Parameters:**
- `user-account` (principal) - User address

**Returns:** Balance in microSTX

#### calculate-parking-cost
Calculates cost for a parking duration at a specific spot.

**Parameters:**
- `spot-id` (uint) - Parking spot identifier
- `parking-duration` (uint) - Duration in blocks

**Returns:** Calculated cost

#### check-spot-availability
Verifies if a spot is available for a time range.

**Parameters:**
- `spot-id` (uint) - Parking spot identifier
- `requested-start` (uint) - Start time
- `requested-end` (uint) - End time

**Returns:** Availability boolean

#### get-user-activity-history
Retrieves user parking statistics and reputation.

**Parameters:**
- `user-account` (principal) - User address

**Returns:** Activity metrics object

#### get-spot-performance-metrics
Fetches performance analytics for a parking spot.

**Parameters:**
- `spot-id` (uint) - Parking spot identifier

**Returns:** Performance data object

### Administrative Functions

#### emergency-spot-release
Forcibly releases a parking spot (administrator only).

**Parameters:**
- `spot-id` (uint) - Parking spot identifier

**Returns:** Success boolean

#### update-system-pricing
Adjusts system-wide pricing parameters (administrator only).

**Parameters:**
- `updated-base-rate` (uint) - New default hourly rate
- `updated-penalty-rate` (uint) - New penalty rate

**Returns:** Success boolean

#### configure-reservation-time-limit
Sets maximum reservation duration (administrator only).

**Parameters:**
- `maximum-duration` (uint) - Maximum duration in blocks

**Returns:** Success boolean

## Data Structures

### Parking Spot Registry
Stores comprehensive information about each parking spot:
- Owner principal
- Geographic location
- Category type
- Hourly pricing
- Occupancy status
- Current occupant (if any)
- Active reservation ID (if any)

### Reservation Registry
Tracks all parking reservations:
- Customer principal
- Reserved spot ID
- Start and end times
- Prepaid amount
- Active and utilized status

### User Account Balances
Maintains prepaid balances for users

### Parking Session History
Archives completed and ongoing parking sessions

### User Activity Metrics
Tracks user behavior and reputation:
- Completed sessions count
- Lifetime expenditure
- Accumulated penalties
- Reputation score (0-200 scale)

### Spot Performance Analytics
Monitors parking spot utilization:
- Total sessions hosted
- Total revenue generated
- Average session duration
- Last maintenance timestamp

## Pricing Model

### Base Pricing
- Hourly rates set by spot owners
- Minimum 1-hour billing increments
- Time calculated in blocks (approximate hours)

### Revenue Distribution
- 90% to parking spot owner
- 10% platform commission

### Penalties
- Overstay penalties calculated when session exceeds prepaid amount
- Penalty rate configurable by administrator
- Impacts user reputation score

### Refund Policy
- 80% refund for cancellations before reservation start
- No refund for cancellations after start time
- Partial refunds processed automatically

## Reputation System

Users accumulate reputation scores (0-200) based on:
- Completed sessions (positive impact)
- On-time checkouts (positive impact)
- Overstays and penalties (negative impact)

Reputation formula:
- Base score: 100
- Adjustment: 105% for clean sessions, 95% for penalties
- Capped at 200 maximum

## Configuration Variables

### Default Values
- Default hourly rate: 1,000,000 microSTX (1 STX)
- Overstay penalty rate: 500,000 microSTX (0.5 STX)
- Maximum reservation duration: 86,400 blocks (approximately 24 hours)

### Validation Limits
- Maximum spot ID: 1,000,000
- Maximum location description length: 100 characters
- Minimum amounts: Greater than 0

## Security Features

- Owner-only spot management
- User-only session completion
- Administrator emergency controls
- Reservation validation
- Balance verification before transactions
- Timestamp validation
- Category validation

## Usage Workflow

### For Spot Owners
1. Call `register-new-parking-spot` with location and pricing
2. Receive spot ID for management
3. Update settings with `modify-parking-spot-settings` as needed
4. Receive automatic revenue distribution to account balance
5. Withdraw earnings with `withdraw-account-balance`

### For Parking Users
1. Deposit funds with `add-funds-to-account`
2. Check availability with `check-spot-availability`
3. Create reservation with `create-parking-reservation` (optional)
4. Check in with `initiate-parking-session`
5. Complete session with `complete-parking-session`
6. View history with `get-user-activity-history`

## Technical Notes

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Uses block height as timestamp approximation
- All monetary values in microSTX (1 STX = 1,000,000 microSTX)
- Immutable contract administrator set at deployment