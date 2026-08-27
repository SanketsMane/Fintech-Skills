# Circuit Breakers and Resilience

## Purpose
Prevent a failing dependency from consuming your capacity, cascading into a full outage, or generating a flood of unresolvable money operations.

## Principles
- Failing fast is kinder than timing out slowly — to users and to your own system.
- Every external dependency will be down at some point. Decide in advance what your system does then.
- Degradation is a product decision: which features stay up, which are disabled, and what the user is told.

## Patterns

### Circuit breaker
States: **CLOSED** (normal) → **OPEN** (fail fast, no calls) → **HALF_OPEN** (limited probes) → CLOSED or back to OPEN.

```ts
class CircuitBreaker {
  private state: 'CLOSED'|'OPEN'|'HALF_OPEN' = 'CLOSED';
  private failures = 0; private openedAt = 0; private probes = 0;
  constructor(private readonly o = { threshold: 5, windowMs: 60_000, cooldownMs: 30_000, probeLimit: 3 }) {}

  async exec<T>(fn: () => Promise<T>, now: number): Promise<T> {
    if (this.state === 'OPEN') {
      if (now - this.openedAt < this.o.cooldownMs) throw new CircuitOpen();
      this.state = 'HALF_OPEN'; this.probes = 0;
    }
    if (this.state === 'HALF_OPEN' && this.probes >= this.o.probeLimit) throw new CircuitOpen();
    if (this.state === 'HALF_OPEN') this.probes++;
    try {
      const r = await fn();
      this.failures = 0; this.state = 'CLOSED';
      return r;
    } catch (e) {
      if (isInfrastructureFailure(e)) {          // business declines must NOT open the circuit
        this.failures++;
        if (this.failures >= this.o.threshold) { this.state = 'OPEN'; this.openedAt = now; alert('circuit.open'); }
      }
      throw e;
    }
  }
}
```
**Only infrastructure failures count toward the threshold.** A provider correctly declining cards must not open the circuit.

### Bulkheads
Isolate resources per dependency: separate connection pools, separate thread pools, separate concurrency limits. One slow provider must not consume every worker and take down unrelated endpoints.

### Timeouts (the prerequisite)
A circuit breaker cannot protect you without timeouts. Set connect and read timeouts on every client, and a total request budget in the API layer that is shorter than the client's.

### Fallbacks — with care
| Operation | Acceptable fallback |
| --- | --- |
| Read reference data | Cached value with a staleness indicator |
| Display balance | Last known value, clearly labelled as of a time |
| FX rate for display | Cached rate with timestamp |
| **Money movement** | **None.** Fail clearly and preserve the ability to retry later |
| Authorization decision | **None.** Fail closed |
| KYC verification | Queue for later; never auto-approve |

Never fall back to a "default" that permits money to move.

## Rules

1. Every external call has a timeout, a circuit breaker (or equivalent) and a bulkhead.
2. Circuit state is observable and alertable; opening a circuit is an incident-level event.
3. Business errors never trip the breaker.
4. When a circuit is open on a payment provider, either route to a healthy alternative (if multi-provider and the operation has not started) or reject the *new* operation cleanly — never queue money operations indefinitely into an unbounded backlog.
5. Operations already in flight when the circuit opens go to the unknown/reconcile path, not to failure.
6. Graceful degradation is designed and tested: define, per feature, what happens when each dependency is down.
7. Health of dependencies is exposed in a status/health signal so support can answer "is it us or them".
8. Load shedding: when saturated, reject new low-priority work early rather than degrading everything.

## Multi-provider failover
Attractive but dangerous:
- Only fail over **before** the operation reaches the first provider, or after a confirmed terminal failure. Never after a timeout — the first provider may have succeeded.
- Reconciliation must handle a transaction with references at two providers.
- Fee, limit and settlement differences per provider must be modelled, not assumed identical.

## Common mistakes
- Circuit breaker counting `402 declined` and opening on normal business volume.
- No timeouts, so the breaker never sees a failure and the pool exhausts instead.
- Shared connection pool across all providers: one slow provider stalls everything.
- Falling back to "assume success" or "assume authorized".
- Failing over to a second PSP after a timeout, double-charging the customer.
- Circuit state invisible; on-call cannot tell whether calls are even being attempted.
- Unbounded retry queue that replays thousands of stale money operations when the provider recovers.

## Review checklist
- [ ] Timeouts on every external call, at connect and read level
- [ ] Circuit breaker per dependency, tripped only by infrastructure failures
- [ ] Bulkheads/isolated pools and concurrency limits
- [ ] Degradation behaviour defined and tested per dependency
- [ ] No fallback that permits money movement or authorization
- [ ] In-flight operations routed to reconciliation when a circuit opens
- [ ] Failover rules prevent double-execution
- [ ] Circuit state and dependency health observable and alerting
- [ ] Load shedding for saturation
