# tigr_scheduler

Coordinator scheduling logic for the TANN v1 contract
(`TigrAI/contracts/v1/task-lifecycle.md`, `capability.md`, `common.md` §4.2), in
Tigr. Single process; clocks and telemetry are injected so every scenario is
reproducible.

- **Leases and fencing** (`LeaseTable`): per-task strictly increasing fence,
  coordinator epoch, worker boot id; `match`/`classify_result` give
  ACCEPTED, DUPLICATE or STALE, and a stale message never changes state.
  Includes the reservation ledger (released at once on NACK, ACK timeout or
  an accepted terminal result; after TTL expiry or a coordinator restart only
  once the worker's heartbeat stops listing the lease).
- **Admission** (`AdmissionQueue`): bounded FIFO with a per-tenant cap.
  A full queue returns `NO_CAPACITY/queue.full`; tasks that no node can take
  for capacity or thermal reasons stay queued instead of failing.
- **`admit` hook** (`quota.admit`): capability eligibility (capability.md
  §4, only `VERIFIED` claims count, with the §5 compiler-commit downgrade),
  availability, thermal quota (`UNKNOWN` is conservative), memory, lanes,
  storage and tenant quotas.
- **`score` hook and placement** (`placement.score`/`choose`): the docs/01
  §6 cost terms in integer ms; a WARM model costs no load or transfer.
  `round_robin_pick` is the cache-blind baseline.
- **`prefetch`/`evict_candidates` hooks**: MODEL_PREPARE to `COLD` or `WARM`
  only, never into memory reserved for active work, bounded by
  `max_prefetches`; eviction excludes pinned and active models.
- **Retry** (`RetryPolicy`): common.md §4.2 table, `max_attempts` 1..3,
  capped exponential backoff with deterministic jitter, deadline-aware.
- **`Scheduler`**: the §3.1 coordinator state machine over all of the above.

Optional bridges: `tigr_scheduler.cachebridge` (a real tigr_modelcache
`ModelCache` → node cache view) and `tigr_scheduler.wire_adapter` (tigr_wire
`Envelope` → `LeaseIds`, CapabilityReport JSON → `NodeReport`).

## Tests

```
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_tests.ps1 [-Arm]
```

Needs checkouts of tigr_wire and tigr_modelcache beside this one (or pass
`-Wire` and `-ModelCache`). The wire integration test also needs the contract
fixtures and is reported as skipped without them. The strict native run must
end with no live allocations.

Install with `daomai install tigr_scheduler-0.1.0`.

## Out of scope

Real device telemetry (C02), real multi-process/network coordination (C04),
the planner's DAG (`PENDING` and dependencies), and durable journaling of
coordinator state.
