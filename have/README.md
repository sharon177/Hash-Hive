# HashHive

HashHive is a decentralized autonomous organization (DAO) built on the [Stacks](https://stacks.co) blockchain that lets Bitcoin miners pool mining rewards and govern their allocation on-chain using Clarity smart contracts. Every decision — from treasury withdrawals to membership changes — is voted on by HIVE token holders and executed transparently on Bitcoin-anchored Stacks blocks.

---

##  Features

- **Mining Pool Treasury** — Members deposit STX/sBTC rewards into a shared treasury. Contributions are tracked and share percentages are calculated on-chain.
- **HIVE Governance Token** — SIP-010 compliant fungible token earned proportional to mining contributions. HIVE is the voting power of the DAO.
- **On-Chain Proposals** — Any member holding ≥ 10K HIVE can create a governance proposal (treasury withdrawal, membership change, parameter update).
- **Time-locked Voting** — Proposals go through a full lifecycle: `PENDING → ACTIVE → SUCCEEDED/DEFEATED → EXECUTED`, with configurable voting delays, periods, and timelocks.
- **Quorum Protection** — Proposals require minimum participation (100K HIVE) to pass, preventing low-turnout attacks.
- **Proposer Cancellation** — Proposers can cancel their own proposals before execution.

---

##  Architecture
```
hashhive/
├── contracts/
│   ├── hashhive-token.clar     # HIVE SIP-010 governance token
│   ├── hashhive-treasury.clar  # Pooled mining reward vault
│   └── hashhive-dao.clar       # Core DAO governance logic
├── tests/
│   ├── hashhive-dao_test.clar  # Clarity unit tests
│   └── hashhive-dao.test.ts    # TypeScript integration tests
└── Clarinet.toml
```

### Contract Relationships
```
                     ┌────────────────────┐
                     │   hashhive-dao     │  ← HIVE holders interact here
                     │   (Governance)     │
                     └────────┬───────────┘
                              │ reads balances     │ authorized calls
                              ▼                    ▼
                   ┌──────────────────┐  ┌──────────────────────┐
                   │  hashhive-token  │  │  hashhive-treasury   │
                   │  (HIVE SIP-010)  │  │  (STX Vault)         │
                   └──────────────────┘  └──────────────────────┘
```

---

##  Proposal Lifecycle
```
PENDING  ──(voting-delay blocks)──►  ACTIVE
ACTIVE   ──(voting-period blocks)──► SUCCEEDED | DEFEATED
SUCCEEDED ─(timelock-delay blocks)─► EXECUTED
ANY      ──(proposer cancels)──────► CANCELLED
```

| Parameter            | Value       | ~Real Time |
|----------------------|-------------|------------|
| `voting-delay`       | 144 blocks  | 1 day      |
| `voting-period`      | 1008 blocks | 7 days     |
| `timelock-delay`     | 288 blocks  | 2 days     |
| `quorum-votes`       | 100K HIVE   | —          |
| `proposal-threshold` | 10K HIVE    | —          |

---

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.8.0+
- [Deno](https://deno.land/) v1.30+
```bash
brew install clarinet
```

### Clone & Run
```bash
git clone https://github.com/sharon177/Hash-Hive.git
cd hashhive
clarinet check
clarinet test
```

---

##  Usage

### 1. Initialize the DAO
```clarity
(contract-call? .hashhive-dao initialize
  .hashhive-token
  .hashhive-treasury
  'SP...FOUNDER
)
```

### 2. Deposit STX
```clarity
(contract-call? .hashhive-treasury deposit u5000000)
```

### 3. Create a Proposal
```clarity
(contract-call? .hashhive-dao create-proposal
  "Fund ASIC Upgrade"
  u"Purchase 10 new Antminer S21 units."
  u0
  (some 'SP...RECIPIENT)
  (some u50000000)
  none
)
```

### 4. Vote
```clarity
(contract-call? .hashhive-dao activate-proposal u1)
(contract-call? .hashhive-dao cast-vote u1 u1) ;; 1 = for
```

### 5. Finalize & Execute
```clarity
(contract-call? .hashhive-dao finalize-proposal u1)
(contract-call? .hashhive-dao execute-proposal u1)

##  Roadmap

- [ ] sBTC treasury support
- [ ] Vote delegation
- [ ] Balance snapshot (anti flash-loan)
- [ ] Frontend dApp (React + Stacks.js)
- [ ] Multi-sig emergency guardian