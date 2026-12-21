# Module map

Distribution `tigr_scheduler`. Original code; no upstream port. Implements
TANN contract set 1.0.0 `task-lifecycle.md` §1–3, §5–6, `capability.md` §4–5
and `common.md` §4.2.

| Import | Source | Imports outside the package |
| --- | --- | --- |
| `tigr_scheduler` (core) | `__init__`, `model`, `node`, `lease`, `admission`, `quota`, `placement`, `retry`, `prefetch`, `scheduler` | `tigr_wire.errors` |
| `tigr_scheduler.cachebridge` | `cachebridge.tg` | `tigr_modelcache` |
| `tigr_scheduler.wire_adapter` | `wire_adapter.tg` | `tigr_wire.json`, `tigr_wire.envelope` (not `--strict` clean) |

| Capability | Public API |
| --- | --- |
| Task view | `TaskSpec`, `Reservation`, `ArtifactRef`, `TaskBudget`, `TaskNeeds`, `TASK_*` states |
| Node view | `NodeReport`, `ClaimEntry`, `CacheView`, `NodeMemory`, `NodeThermal`, `NodeLoad` |
| Leases, fencing, ledger | `LeaseTable`, `Lease`, `LeaseIds`, `DISPOSITION_*` |
| Admission | `AdmissionQueue` |
| `admit` hook | `admit`, `eligibility`, `thermal_check`, `memory_check`, `tenant_check`, `QuotaPolicy`, `AdmitContext` |
| `score` hook, placement | `score`, `choose`, `round_robin_pick`, `CostModel`, `Placement`, `CostComponent` |
| `prefetch` / `evict_candidates` hooks | `prefetch`, `evict_candidates`, `Forecast`, `PrepareCmd` |
| Retry | `RetryPolicy`, `RetryDecision` |
| State machine | `Scheduler`, `Offer`, `TaskRecord`, `SchedConfig` |
