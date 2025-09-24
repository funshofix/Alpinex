# Alpinex - Decentralized Alpine Expedition Management Protocol

## Overview

Alpinex is a sophisticated smart contract system built on the Stacks blockchain that manages succession protocols and resource allocation for mountain climbing expeditions. The protocol provides a decentralized approach to expedition safety, enabling automated succession protocols when climbers lose contact with basecamp.

## Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Constants & Validation](#constants--validation)
- [Core Functions](#core-functions)
- [Data Structures](#data-structures)
- [Error Codes](#error-codes)
- [Usage Examples](#usage-examples)
- [Security Considerations](#security-considerations)
- [Deployment](#deployment)

## Features

### Core Capabilities
- **Expedition Management**: Launch and manage alpine expeditions with designated guides
- **Resource Allocation**: Distribute supplies and rations among expedition members
- **Succession Protocol**: Automated emergency protocols when contact is lost
- **Supply Chain Tracking**: Track various supply types (oxygen, gear, survival kits, etc.)
- **Basecamp Communication**: Regular check-in system with configurable intervals
- **Climb Logging**: Optional expedition logging for documentation and safety

### Safety Features
- **Timeout Monitoring**: Automatic protocol activation after missed check-ins
- **Guide Authorization**: Only designated mountain guides can execute succession protocols
- **Resource Validation**: Comprehensive input validation for all expedition parameters
- **Anti-Manipulation**: Protection against unauthorized access and resource manipulation

## Architecture

The Alpinex protocol consists of three main data structures:

1. **Expeditions Map**: Core expedition data and status
2. **Climbers Map**: Individual climber assignments and resources
3. **Leader Metrics**: Communication tracking and rotation schedules

## Constants & Validation

### Supply Types
The protocol supports six validated supply categories:
- `OXYGEN-TANKS`
- `CLIMBING-GEAR` 
- `SURVIVAL-KITS`
- `MAPPING-TOOLS`
- `SHELTER-PODS`
- `WEATHER-DATA`

### Time Constraints
- **Minimum Climb Duration**: 30 days (2,592,000 seconds)
- **Maximum Climb Duration**: 365 days (31,536,000 seconds)
- **Ration Ratio Range**: 1-100 units

## Core Functions

### Public Functions

#### `launch-expedition`
```clarity
(launch-expedition (mountain-guide principal))
```
Launches a new alpine expedition with a designated mountain guide.

**Parameters:**
- `mountain-guide`: Principal address of the assigned guide (cannot be expedition leader)

**Returns:** `(response bool uint)`

---

#### `assign-climber`
```clarity
(assign-climber (climber principal) (ration uint) (supply string-ascii) (log optional))
```
Assigns a climber to an expedition with resource allocation.

**Parameters:**
- `climber`: Principal address of the climber
- `ration`: Supply ration amount (1-100)
- `supply`: Supply type from valid list
- `log`: Optional expedition log entry (max 256 UTF-8 characters)

**Returns:** `(response bool uint)`

---

#### `submit-basecamp-report`
```clarity
(submit-basecamp-report (optional-rotation optional))
```
Submits a basecamp contact report with optional rotation period update.

**Parameters:**
- `optional-rotation`: Optional climb rotation period in seconds

**Returns:** `(response bool uint)`

---

#### `execute-succession-protocol`
```clarity
(execute-succession-protocol (expedition-leader principal))
```
Executes the emergency succession protocol (guide-only function).

**Parameters:**
- `expedition-leader`: Principal address of the expedition leader

**Returns:** `(response bool uint)`

**Requirements:**
- Must be called by designated mountain guide
- Expedition must be active (climbing = true)
- Protocol must not be already initiated
- Must exceed communication timeout period
- Expedition must have allocated rations

---

#### `descend-expedition`
```clarity
(descend-expedition)
```
Safely concludes an expedition (leader-only function).

**Returns:** `(response bool uint)`

---

#### `update-mountain-guide`
```clarity
(update-mountain-guide (new-guide principal))
```
Updates the designated mountain guide for an expedition.

**Parameters:**
- `new-guide`: Principal address of the new guide

**Returns:** `(response bool uint)`

### Read-Only Functions

#### `get-expedition`
Returns expedition details for a given leader.

#### `get-climber`
Returns climber details for a specific expedition member.

#### `is-expedition-climbing`
Checks if an expedition is currently active.

#### `get-leader-metrics`
Returns communication metrics for an expedition leader.

#### `get-valid-supply-types`
Returns the list of supported supply types.

## Data Structures

### Expedition Data
```clarity
{
    climbing: bool,              // Active expedition status
    mountain-guide: principal,   // Designated guide address
    last-protocol-check: uint,   // Last protocol validation block
    protocol-initiated: bool,    // Emergency protocol status
    total-rations: uint         // Total allocated rations
}
```

### Climber Data
```clarity
{
    supply-ration: uint,         // Allocated ration amount
    supply-type: string-ascii,   // Supply category
    climb-log: optional-string   // Expedition log entry
}
```

### Leader Metrics
```clarity
{
    last-basecamp-contact: uint, // Last communication block
    climb-rotation: uint         // Check-in frequency (seconds)
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-ACCESS-DENIED | Unauthorized access attempt |
| 101 | ERR-EXPEDITION-ALREADY-LAUNCHED | Expedition already exists |
| 102 | ERR-EXPEDITION-NOT-FOUND | Expedition does not exist |
| 103 | ERR-INVALID-CLIMBER | Invalid climber assignment |
| 104 | ERR-PROTOCOL-INITIATED | Emergency protocol active |
| 105 | ERR-INSUFFICIENT-SUPPLIES | Inadequate supply allocation |
| 106 | ERR-INVALID-CLIMB-DURATION | Invalid time duration |
| 107 | ERR-ZERO-RATION | Invalid ration amount |
| 108 | ERR-INVALID-GUIDE | Invalid guide assignment |
| 109 | ERR-INVALID-SUPPLY-TYPE | Unsupported supply category |
| 110 | ERR-INVALID-CLIMB-LOG | Invalid log entry |
| 111 | ERR-INVALID-RATION-RATIO | Ration exceeds limits |

## Usage Examples

### Starting an Expedition
```clarity
;; Launch expedition with guide
(contract-call? .alpinex launch-expedition 'SP2GUIDE123...)

;; Assign climbers with supplies
(contract-call? .alpinex assign-climber 
    'SP3CLIMBER1... 
    u25 
    "OXYGEN-TANKS" 
    (some u"Day 1: Base camp established"))

;; Submit basecamp report
(contract-call? .alpinex submit-basecamp-report (some u2592000))
```

### Emergency Protocol
```clarity
;; Guide executes succession protocol after timeout
(contract-call? .alpinex execute-succession-protocol 'SP1LEADER123...)
```

### Query Functions
```clarity
;; Check expedition status
(contract-call? .alpinex is-expedition-climbing 'SP1LEADER123...)

;; Get climber details
(contract-call? .alpinex get-climber 'SP1LEADER123... 'SP3CLIMBER1...)
```

## Security Considerations

### Access Control
- **Leader-only functions**: Most expedition management requires leader authentication
- **Guide-only functions**: Emergency protocols restricted to designated guides
- **Immutable assignments**: Prevents unauthorized resource reallocation during active expeditions

### Validation & Sanitization
- **Input sanitization**: All user inputs are validated and sanitized
- **Range checking**: Numerical values are constrained to safe ranges
- **Type validation**: Supply types must match predefined categories
- **Length limits**: String inputs are bounded to prevent overflow

### Emergency Safeguards
- **Timeout monitoring**: Automatic succession activation after communication loss
- **Resource protection**: Prevents protocol manipulation when resources are allocated
- **State consistency**: Protocol state changes are atomic and validated

## Deployment

### Prerequisites
- Stacks blockchain node
- Clarity development environment
- Sufficient STX tokens for contract deployment

### Deployment Steps
1. Compile the Clarity contract
2. Deploy to Stacks testnet for testing
3. Validate all functions with test scenarios
4. Deploy to Stacks mainnet
5. Verify contract deployment and initialization

### Configuration
- Set appropriate `minimum-climb-rotation` for expedition type
- Configure `mountain-rescue` address for emergency contacts
- Validate supply type constants match expedition requirements

## Contributing

Contributions to the Alpinex protocol are welcome. Please ensure all contributions include:
- Comprehensive testing
- Security analysis
- Documentation updates
- Gas optimization considerations
