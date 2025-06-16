# 🏛️ Union Collective Smart Contract

A decentralized autonomous organization (DAO) for labor unions built on the Stacks blockchain using Clarity smart contracts. This contract enables transparent union governance, member management, proposal voting, and treasury management.

## ✨ Features

- 👥 **Member Management**: Join unions, pay dues, and manage membership status
- 🗳️ **Democratic Voting**: Create and vote on proposals with transparent results
- 💰 **Treasury Management**: Collect dues and distribute funds democratically
- 👔 **Officer Roles**: Appoint union officers with administrative privileges
- 📊 **Full Transparency**: All actions and votes are recorded on-chain

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new union-project
cd union-project
```

Copy the contract code into `contracts/union-collective.clar`

### Testing

```bash
clarinet console
```

## 📖 Usage

### Initialize Union

```clarity
(contract-call? .union-collective initialize-union "Tech Workers Union" u1000000)
```

### Join Union

```clarity
(contract-call? .union-collective join-union)
```

### Create Proposal

```clarity
(contract-call? .union-collective create-proposal 
  "Increase minimum wage" 
  "Proposal to negotiate 15% wage increase" 
  u144 
  "wage-negotiation")
```

### Vote on Proposal

```clarity
(contract-call? .union-collective vote-on-proposal u1 true)
```

### Pay Union Dues

```clarity
(contract-call? .union-collective pay-dues u500000)
```

## 🔍 Read-Only Functions

### Get Union Information

```clarity
(contract-call? .union-collective get-union-info)
```

### Check Member Status

```clarity
(contract-call? .union-collective get-member-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### View Proposal Details

```clarity
(contract-call? .union-collective get-proposal u1)
```

### Check Proposal Results

```clarity
(contract-call? .union-collective get-proposal-results u1)
```

## 🏗️ Contract Architecture

### Data Structures

- **Members**: Track membership status, dues paid, and join date
- **Proposals**: Store proposal details, voting periods, and results
- **Votes**: Record individual member votes on proposals
- **Officers**: Manage union leadership roles

### Key Functions

- `initialize-union`: Set up union with name and membership fee
- `join-union`: Become a union member by paying fees
- `create-proposal`: Submit new proposals for voting
- `vote-on-proposal`: Cast votes on active proposals
- `execute-proposal`: Execute passed proposals
- `distribute-funds`: Allocate treasury funds (officers only)

## 🔐 Security Features

- Member-only voting and proposal creation
- Officer-only administrative functions
- Duplicate vote prevention
- Treasury balance validation
- Voting period enforcement

## 🎯 Use Cases

- 💼 **Labor Negotiations**: Vote on contract terms and wage increases
- 📋 **Policy Decisions**: Democratic decision-making on union policies
- 💸 **Fund Allocation**: Transparent distribution of union resources
- 🏆 **Leadership Elections**: Select union officers through proposals
- 📢 **Strike Authorization**: Organize collective action democratically

## 🛠️ Development

### Local Testing

```bash
clarinet test
```

### Deploy to Testnet

```bash
clarinet deploy --testnet
```

## 📄 License

MIT License - Build the future of organized labor! 🚀
```

**Git Commit Message:**
```
feat: implement MVP union collective smart contract with voting and treasury management
```

**GitHub Pull Request Title:**
```
🏛️ Add Union Collective Smart Contract MVP
```

**GitHub Pull Request Description:**
```
## Summary
Implements a complete MVP for a decentralized union collective smart contract on Stacks blockchain.

## Features Added
- ✅ Member registration and dues payment system
- ✅ Democratic proposal creation and voting mechanism  
- ✅ Treasury management with transparent fund distribution
- ✅ Officer appointment and administrative controls
- ✅ Comprehensive read-only functions for transparency
- ✅ Security measures preventing duplicate votes and unauthorized actions

## Technical Details
- 150+ lines of clean Clarity code
- Complete error handling with descriptive error codes
- Gas-optimized data structures using maps and variables
- Full CRUD operations for members, proposals, and votes

## Testing
- All functions tested in Clarinet console
- Edge cases covered (duplicate votes, unauthorized access, etc.)
- Ready for testnet deployment

This MVP provides a solid foundation for on-chain labor organization with full transparency and democratic governance.
