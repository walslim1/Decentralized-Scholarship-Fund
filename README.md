# 🎓 Decentralized Scholarship Fund

A DAO-based scholarship funding platform built on Stacks blockchain where donors contribute STX to a treasury and students submit scholarship proposals that get voted on by the community.

## 📋 Overview

The Decentralized Scholarship Fund enables transparent, democratic scholarship distribution through:

- 💰 **Donor Treasury**: Stake STX to become a voting member
- 📝 **Proposal System**: Students submit scholarship applications
- 🗳️ **Weighted Voting**: Vote power based on donation amount
- ✅ **Automated Execution**: Approved proposals automatically transfer funds

## ✨ Features

- **Minimum Donation**: 1 STX (1,000,000 microSTX)
- **Voting Period**: 144 blocks (~24 hours)
- **Quorum Requirement**: 30% of treasury must participate
- **Weighted Voting**: Voting power proportional to stake
- **Withdrawal Support**: Donors can withdraw unused funds

## 🚀 Usage

### For Donors

#### Donate to Treasury
```clarity
(contract-call? .Decentralized-Scholarship-Fund donate u5000000)
```
Contributes 5 STX and grants voting rights.

#### Check Your Stake
```clarity
(contract-call? .Decentralized-Scholarship-Fund get-donor-stake tx-sender)
```

#### Withdraw Funds
```clarity
(contract-call? .Decentralized-Scholarship-Fund withdraw-donation u2000000)
```
Withdraws 2 STX from your stake.

### For Students

#### Create Scholarship Proposal
```clarity
(contract-call? .Decentralized-Scholarship-Fund create-proposal 
  'ST1RECIPIENT-ADDRESS
  u3000000
  "Computer Science Degree"
  "Requesting 3 STX for tuition assistance for my CS degree at University")
```

#### Check Proposal Status
```clarity
(contract-call? .Decentralized-Scholarship-Fund get-proposal-status u1)
```

### For Voters

#### Vote on Proposal
```clarity
(contract-call? .Decentralized-Scholarship-Fund vote u1 true)
```
Vote `true` for approval, `false` for rejection on proposal #1.

#### Check Voting Record
```clarity
(contract-call? .Decentralized-Scholarship-Fund get-vote u1 tx-sender)
```

### Execute Approved Proposals

#### Execute Proposal
```clarity
(contract-call? .Decentralized-Scholarship-Fund execute-proposal u1)
```
Anyone can execute a proposal after voting ends if it passed.

#### Check Execution Eligibility
```clarity
(contract-call? .Decentralized-Scholarship-Fund can-execute-proposal u1)
```

## 📊 Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-proposal` | Retrieve full proposal details |
| `get-donor-stake` | Check a donor's voting power |
| `get-vote` | View a specific vote record |
| `get-treasury-balance` | Current treasury amount |
| `get-proposal-count` | Total proposals created |
| `get-proposal-status` | Detailed proposal voting status |
| `can-execute-proposal` | Check if proposal is ready for execution |

## 🔐 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Amount is invalid or below minimum |
| u102 | ERR-PROPOSAL-NOT-FOUND | Proposal ID doesn't exist |
| u103 | ERR-ALREADY-VOTED | Voter has already cast vote |
| u104 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u105 | ERR-PROPOSAL-NOT-PASSED | Proposal didn't meet requirements |
| u106 | ERR-ALREADY-EXECUTED | Proposal already executed |
| u107 | ERR-INSUFFICIENT-FUNDS | Not enough funds available |
| u108 | ERR-INVALID-PROPOSAL | Proposal parameters invalid |
| u109 | ERR-VOTING-CLOSED | Voting period closed |

## 🏗️ Contract Architecture

### Data Structures

**Proposals** store:
- Proposer and recipient addresses
- Requested amount and metadata
- Vote tallies (for/against)
- Voting period (start/end blocks)
- Execution status

**Donors** map tracks:
- Individual stakes (voting power)

**Votes** map records:
- Vote decisions per proposal per voter

### Governance Rules

1. **Voting Power**: Proportional to STX staked
2. **Quorum**: 30% of treasury must participate
3. **Approval**: More votes-for than votes-against
4. **Execution**: Only after voting period ends

## 🧪 Testing

Run tests with Clarinet:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## 📦 Deployment

Deploy to testnet:
```bash
clarinet integrate
```

Deploy to mainnet:
```bash
clarinet deploy
```

## 🤝 Contributing

Contributions welcome! Please submit issues or pull requests.

## 📄 License

MIT License

## 🔗 Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Blockchain](https://www.stacks.co)
