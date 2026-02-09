
## Overview

This platform creates a transparent and trustless job referral ecosystem where:
- Companies post job openings with predefined referral rewards
- Referrers submit candidate recommendations on-chain
- Candidates apply through verified referral links
- Companies verify successful hires, triggering automatic reward distribution
- All actions are immutably recorded on the blockchain

## Core Features

### Job Management
- Companies create job listings with reward amounts and requirements
- Each job has a unique identifier and metadata
- Jobs can be activated, paused, or closed by the company
- Maximum number of hires can be specified per job

### Referral System
- Referrers submit candidates with supporting information
- Each referral is tracked with timestamps and status
- Referrals are linked to specific jobs and candidates
- Duplicate referrals are prevented automatically

### Verification Process
- Companies verify successful hires on-chain
- Verification triggers immediate reward distribution
- Failed hires are recorded without reward distribution
- Dispute mechanisms for edge cases

### Reward Distribution
- Rewards are held in escrow until verification
- Automatic distribution upon successful verification
- Partial rewards for multiple referrers (first referrer priority)
- Transparent reward history for all participants

## Technical Architecture

### Data Structures
- Job postings with metadata and reward pools
- Referral records with candidate and referrer information
- Verification records with timestamps and outcomes
- Company and referrer reputation metrics

### Access Control
- Only job creators can verify hires
- Referrers must be registered users
- Companies must deposit rewards upfront
- Admin functions for platform management

### Economic Model
- Companies deposit STX tokens for reward pools
- Platform fee (2%) on successful referrals
- Rewards locked until verification
- Unused rewards can be withdrawn by companies

## Usage

### For Companies
1. Register as a company on the platform
2. Create job listings with reward amounts
3. Receive referrals from the network
4. Verify successful hires on-chain
5. Rewards are automatically distributed

### For Referrers
1. Register as a referrer
2. Browse open job listings
3. Submit qualified candidate referrals
4. Track referral status
5. Receive rewards upon successful hires

### For Candidates
1. Receive referral links from referrers
2. Apply through verified channels
3. Get hired based on qualifications
4. Employment verified on-chain

## Smart Contract Functions

### Public Functions
- `create-job`: Post new job opening with reward pool
- `submit-referral`: Submit candidate for job
- `verify-hire`: Confirm successful hire and distribute rewards
- `record-failed-hire`: Record unsuccessful hire
- `close-job`: Close job listing and withdraw remaining rewards
- `register-company`: Register as hiring company
- `register-referrer`: Register as referrer

### Read-Only Functions
- `get-job-details`: Retrieve job information
- `get-referral-details`: View referral status
- `get-company-stats`: Company metrics and history
- `get-referrer-stats`: Referrer performance metrics
- `calculate-rewards`: Preview potential rewards

## Security Features

- Reentrancy protection on all state-changing operations
- Access control for sensitive functions
- Input validation on all parameters
- Escrow system for reward security
- Timestamp verification for referral ordering

## Development

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity language
- STX tokens for testing

### Commands
```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License - See LICENSE file for details
