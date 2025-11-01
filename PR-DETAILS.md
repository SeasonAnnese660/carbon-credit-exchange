## Description

This PR implements the Credit Vault smart contract for a decentralized carbon credit marketplace. The contract manages the complete lifecycle of carbon credits from issuance through verification, trading, and retirement on the Stacks blockchain.

## Features Implemented

### Core Functionality
- **Credit Issuance**: Authorized issuers can create carbon credits with project details, vintage year, and type classification
- **Verification System**: Contract owner can verify pending credits, enabling them for trading
- **Credit Trading**: Secure peer-to-peer transfers with price recording for transparency
- **Credit Retirement**: Permanent retirement of credits with reason tracking and beneficiary information
- **Issuer Authorization**: Granular control over who can issue credits with authorization management
- **Balance Tracking**: Real-time balance management for all users
- **Metadata Storage**: Comprehensive metadata including methodology, validators, and certification details

### Data Structures
- Carbon credit records with full lifecycle tracking
- Authorized issuer registry with statistics
- User balance management system
- Retirement records with complete audit trail
- Transfer history with pricing information
- Credit metadata for detailed information
- Transfer count tracking per credit

### Security Features
- Issuer authorization required for credit creation
- Verification requirement before trading
- Owner-only operations for transfers and retirement
- Prevention of double-spending through retirement
- Balance validation on all transfers
- Immutable audit trail of all operations
- Status validation preventing invalid state transitions

## Contract Details

**Contract Name**: `credit-vault`
**Lines of Code**: 391
**Language**: Clarity

### Public Functions
1. `authorize-issuer` - Grant credit issuance permissions
2. `revoke-issuer` - Remove issuance permissions
3. `issue-credit` - Create new carbon credits
4. `verify-credit` - Verify pending credits
5. `transfer-credit` - Trade credits with price recording
6. `retire-credit` - Permanently retire credits
7. `set-credit-metadata` - Store additional credit information

### Read-Only Functions
1. `get-credit` - Retrieve credit information
2. `get-retirement-record` - Get retirement details
3. `get-transfer-record` - Get specific transfer history
4. `get-user-balance` - Check user's credit balance
5. `check-issuer-authorization` - Verify issuer status
6. `get-credit-metadata` - Retrieve metadata
7. `get-total-credits-issued` - Get system-wide issuance total
8. `get-total-credits-retired` - Get system-wide retirement total
9. `get-current-credit-id` - Get current ID counter
10. `verify-credit-ownership` - Verify ownership claims
11. `get-issuer-stats` - Get issuer statistics

## Testing

Contract passes `clarinet check` with no errors. All syntax is valid and ready for deployment.

## Technical Notes

- Uses `stacks-block-height` for timestamp tracking
- Implements multi-status verification system (pending, verified, rejected, retired)
- Automatic balance management on transfers and retirements
- Sequential transfer history with pricing data
- Issuer statistics tracking for transparency
- No cross-contract calls or trait implementations (standalone contract)
- Comprehensive error code definitions for all edge cases

## Environmental Impact

This contract enables:
- Transparent carbon offset markets
- Prevention of double-counting through retirement tracking
- Verifiable environmental impact through blockchain records
- Support for global climate initiatives
- Corporate sustainability goal tracking

## Use Cases

- Carbon offset marketplaces
- Corporate emissions offsetting programs
- Environmental project funding
- Regulatory compliance tracking
- Voluntary carbon markets
- Sustainability reporting platforms
