# Decision Note — <title>

> Required for CRITICAL changes. Keep it short; it exists so the next person understands why.
> Reference: `../SKILL.md` §5 Phase 4

**Date:** **Author:** **Risk class:** CRITICAL / HIGH
**Related:** <impact analysis, tickets, PRs>

---

## Context
<What problem, what constraints, what already exists. 3–5 lines.>

## Decision
<What was chosen. One paragraph.>

## Alternatives considered
| Option | Why not |
| --- | --- |
| | |
| | |

## Financial assumptions
| Assumption | Label | If wrong |
| --- | --- | --- |
| Money representation is <minor units / decimal(20,4)> | CONFIRMED (migration 012) | |
| Rounding is HALF_EVEN at the fee step | ASSUMED | Fees differ by 1 minor unit |
| Provider dedupes on Idempotency-Key for 24h | UNKNOWN — verify with vendor | Retry could double-pay |

## Correctness strategy
- **Atomicity:** <what is in the transaction; what is deliberately outside>
- **Concurrency:** <guard, lock, or constraint; the interleaving it defeats>
- **Idempotency:** <key, scope, constraint, replay behaviour>
- **Ledger impact:** <accounts debited/credited per event>
- **Unknown-outcome handling:** <state, resolver, SLA>

## Security considerations
- **Authorization:** <who, checked where>
- **New surface / trust boundary:**
- **Sensitive data:**

## Failure behaviour
| Failure | Result | User sees | Operator sees |
| --- | --- | --- | --- |
| | | | |

## Testing strategy
<What proves this correct; what was actually executed.>

## Migration and rollback
- **Migration steps:**
- **Reversible?** <yes/no; if no, why, and what the recovery is instead>
- **Rollback plan:**

## Consequences
- **Accepted trade-offs:**
- **What this makes harder later:**
- **Follow-up work required:**
