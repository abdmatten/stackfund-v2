# StackFund v2 (Clarity)

Simple crowdfunding smart contract written in Clarity for the Stacks blockchain.

## Overview

StackFund v2 implements basic crowdfunding primitives:
- create-campaign: create a campaign with a target and duration
- fund-campaign: contribute STX to a campaign
- withdraw-funds: campaign owner withdraws funds (once target met)
- refund: contributors request refunds if target not reached

Error codes are returned as err values to indicate failure reasons (see "Error codes" below).

## Repository layout

- contracts/stackfund-v2.clar — main Clarity contract
- tests/ — (suggested) Clarinet tests
- README.md — this document

## Error codes

- u100 (ERR-NOT-FOUND): campaign not found
- u101 (ERR-INVALID): invalid input (amounts/duration)
- u102 (ERR-NO-FUNDS): not enough funds / nothing to withdraw
- u103 (ERR-DEADLINE): deadline/preconditions not met
- u104 (ERR-TARGET): target-related error (target not met or already met)
- u105 (ERR-LOCKED): campaign id already in use / locked
- u106 (ERR-OVERFLOW): arithmetic overflow (precaution)

## Contract functions

Read-only
- get-campaign(id uint) -> (optional campaign)
- get-balance(id uint, who principal) -> uint

Public
- create-campaign(target uint, duration uint) -> (ok id) or err
  - Creates a campaign; duration is a block-height value (or relative block count depending on use)
- fund-campaign(id uint, amount uint) -> (ok ...) or err
  - Contribute STX; updates contributions and campaign.funded
- withdraw-funds(id uint, amount uint) -> (ok ...) or err
  - Owner-only; only allowed if funded >= target
- refund(id uint) -> (ok ...) or err
  - Allows contributor to claim refund if target not reached

Notes:
- All public functions validate inputs and return err codes on failure.
- STX transfers use as-contract and stx-transfer? patterns; confirm semantics in your runtime before deploy.

## Quick start (Windows)

Prerequisites
- Node.js (for tooling like Clarinet or clarity-lint if used)
- Clarinet (recommended) — local Clarity test runner
- Stacks CLI / local testnet (optional for deploy)

Suggested commands (example):
1. Install Clarinet (if using npm toolchain)
   - npm install -g @hirosystems/clarinet
2. Run tests
   - clarinet test
3. Compile / lint
   - clarity-lint contracts/stackfund-v2.clar
4. Local deploy (Clarinet)
   - clarinet run
   - follow Clarinet docs to call contract functions from test harness

Adjust commands to your installed toolchain; check Clarinet / Clarity tooling docs for current install instructions.

## Testing

- Write unit/integration tests using Clarinet.
- Test corner cases:
  - funding zero or negative amounts
  - funding after deadline
  - owner withdraw before target
  - multiple contributions and refunds
  - map-set and unwrap edge cases

## Security & Auditing

- Validate caller checks (owner vs contributor) are strict.
- Carefully review STX transfer logic: as-contract and stx-transfer? usage must match desired behavior.
- Ensure deadlines use a consistent block-height policy.
- Prefer explicit checks before performing arithmetic; avoid unchecked under/overflow.

## Contact / Contribution

Open issues or PRs in the repository. Add Clarinet tests and CI to ensure contract compiles and passes tests before merging.
