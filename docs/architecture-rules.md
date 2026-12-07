# Domain Rules & Cross-Module Consistency

This document summarizes the consolidated business rules and key lifecycle transitions implemented in Manufex (local-first Hive + Supabase sync).

## Work order lifecycle (`WorkOrderStatus`)

Centralized in `lib/features/production/domain/rules/work_order_rules.dart`.

- **Start**: allowed when `status.canStart` (`released` or legacy `open`) → `inProgress`.
- **Progress**: when produced > 0 and startable → `inProgress`; when `produced >= target` → `closed`.
- **Complete (explicit)**: only valid when `produced >= target` (idempotent if already `closed`).

Implication: production progress/target is the source of truth for closure; modules must not bypass these guards.

## Production box lifecycle (`ProductionBoxStatus`)

Centralized in `lib/features/production/domain/rules/production_box_rules.dart` and applied by production, QC, and warehouse services.

| From | Action | To | Notes |
|---|---|---|---|
| `inProduction` | Seal full box | `inTransit` | QR/payload finalized; next box may open if WO target not met |
| `inTransit` | QC pass | `qcPassed` | Eligible for FG/warehouse flow |
| `inTransit` | QC lock/fail | `locked` | Quarantined; not receivable |
| `inTransit` | QC rework | `inTransit` | Inspection recorded; re-inspection possible |
| `inTransit` / `qcPassed` | Warehouse receive/confirm | `completed` | Inbound recorded; idempotent receive supported |
| `completed` (and receivable states per rule) | Putaway | — | Location assignment allowed when not locked |

Guards:
- `inProduction`/`locked` boxes cannot be received by warehouse.
- Only `inTransit` boxes enter the QC inspection queue/transition path.

## Cross-module flow (reference)

`SO (Sales, pendingPlanning)` → `PPIC plan/MRP/PR & WO (pendingPlanning → released)` → `Production scan/seal (inProgress/closed, inTransit boxes)` → `QC inspection (qcPassed/locked)` → `Warehouse receipt (completed) + putaway/pick/dispatch`.

A regression/integration example is covered by `test/cross_module_flow_test.dart`.

## Transactional consistency notes

- Hive is local-first without ACID multi-record transactions. Consistency is improved by: centralized precondition checks, consistent status/timestamp/sync-field updates in local services, safer operation ordering, and idempotent receive behavior.
- Sync is best-effort/asynchronous in parts of the system; offline multi-device edits still require conflict/idempotency handling at the sync layer and server-side (Supabase/RLS) enforcement.
- SOP-adjacent records (e.g. plans/events/docs stored via JSON store) should be promoted to strongly validated domain models as flows become production-critical.
