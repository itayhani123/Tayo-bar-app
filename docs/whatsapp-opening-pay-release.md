# Opening-shift pay: local release candidate (035)

Base: 790f528153379f37cb3d3351208bfd81597eac67. Branch: feature/whatsapp-opening-premium. No commit or Production action is authorized by this document. AI fallback, Cron, Edge Functions and migrations 029/031/032 are unchanged and are not dependencies.

## Pay and permission rules

The source line, not model output or free notes, supplies the opening flag per employee. Whole-word negative/ambiguous flags require clarification. Ordinary closing/manager cleanup matches the base. The model cannot supply a wage. Owner-only preview computes employee default hourly rate plus exactly 5.00 ILS. SQL locks and rechecks the snapshot, employee default, assignment, owner, sender and Auth status. An existing fixed/custom rate requires clarification unless a prior successful opening audit proves that exact rate. Confirmation writes hours, absolute rate and audit atomically. Repeated approval cannot add another premium. Unmarked follow-up reports preserve the rate. Employee defaults never change. Existing payroll/event-cost calculations use assignment hourly_rate and existing duration/rounding rules, including overnight shifts.

## Database transport fence

035 modifies only register_ai_attendance and confirm_ai_attendance from recognized exact bodies. It adds two private RLS metadata tables (control and exact grandfathered proposal IDs), fifteen protocol functions, a provenance helper, five triggers and three protected states to each existing receipt/decision status CHECK. No business wage columns are added. Existing claim/ACK/execute functions, including 034, are not replaced.

Control is OFF by default. Only active owner may change it. New raw opening reports cannot bind an unmarked old-worker proposal, including a worker that claimed before installation. Already prepared approvals are grandfathered by exact inbox/proposal ID, preserving legacy approvals. New opening proposals cannot be confirmed through an old executor: only the private protected decision bridge can confirm them. Ordinary attendance and inventory remain on the unchanged RPC paths.

Payroll requirement, recipient, actor, proposal, body and payload are immutable on the stored receipt. Protected states cannot be claimed by legacy claimers. Deferred decision sealing preserves receiver metadata and fast clicks before ACK, but exposes only protected state after commit. New workers alternate ordinary/protected claims. Final authorization checks the stored receipt, current sender, owner, active Auth, feature state and lease immediately before Meta. The only new SECURITY DEFINER helper has empty search_path, returns an Auth-activity boolean and grants no Auth-table access. All protocol RPC EXECUTE is service_role only. Unknown body/ACL/mode/config/owner or inconsistent metadata causes installation rollback.

Receipt/decision leases last two minutes with at most five attempts. Expired leases can transfer; stale ACKs are rejected. Exhaustion marks the report failed and queues nonfinancial recovery feedback for existing retry/reanalysis. Late provider ACK is recorded even after revocation/disable, but cannot renew a now invalid confirmation. Fast clicks wait for receipt ACK. Concurrent confirmations save once; late-row failures roll back the complete report.

## Installation (future approval required)

1. Preserve the verified source backup and identify the actual Vercel Current deployment for rollback. This is a source backup, not a Production database backup.
2. Run all of docs/sql/035-opening-preflight.sql in SQL Editor as postgres. It is a single read-only SELECT. Stop on any FAIL or unknown definition; assess WARNING operationally. Never edit hashes to force a pass.
3. Install supabase/migrations/035_whatsapp_opening_shift_pay.sql as one transaction. It embeds preflight and postflight. On failure nothing commits. Feature remains OFF; normal reports continue.
4. Run docs/sql/035-opening-verify.sql; require no FAIL and control enabled=false. Do not enable the feature yet.
5. Deploy only the manifest-listed candidate after normal separate release approval. Verify Current source and the actual reporting worker target, not just main. No Cron/Edge/AI changes are required.
6. Test ordinary attendance, selection, cancel, approval and existing-product inventory. No opening wage is applied with control OFF.
7. After separate activation approval, review docs/sql/035-opening-enable.sql, set its explicit operator verification boolean true, and run it. It requires exactly one active owner. Test one approved opening report and an unmarked report, then payroll/event costs. Do not publish wage summaries to unauthorized users.

## Disable and recovery

Review/run docs/sql/035-opening-disable.sql only with operator authorization. It disables opening pay only. Existing approved wages, hours and audits remain. Pending protected reviews become failed; unsent protected receipts expire. An already issued Meta send cannot be cancelled; its ACK is retained. Durable clicks are not dropped, but cannot save an invalidated proposal. After reenabling, use a fresh report and approval. Ordinary attendance/inventory and AI control remain unchanged.

For a delivery/decision failure, use the existing failed-report retry/reanalysis workflow. Old buttons do not authorize a different proposal. Investigate bounded retry exhaustion; do not manually reset financial queue states or remove immutable markers.

If code deployment fails after SQL, keep control OFF and retain the current ordinary reporting code. Its opening attempts are safely rejected rather than saved at ordinary pay. Deploy the verified new worker later. Do not enable before the actual worker is verified.

Rollback SQL: docs/sql/035-opening-rollback.sql. It takes an exclusive upgrade barrier, refuses active approvals and timely queued clicks (including pre-ACK), permits cancelled/expired proposals, disables control and restores only the two recognized original save functions. It retains protocol tables, fences, helper and audit/business data. Keep the new maintenance-capable code until protected receipts/decisions have drained to terminal states; reverting code alone while protected work remains can strand it. Approved opening wages are not reversed. Do not DROP retained guards or rewrite queue states. Rollback is not a database restore.

## Remaining limits

Authorization can change in the unavoidable interval between the last database check and an issued Meta request. Already sent messages cannot be recalled. A provider success followed by lost ACK may lead to another transport attempt; database wage confirmation remains idempotent. No claim of exactly-once network delivery is made. All local transport tests use fake Meta; Production behavior/actual function signatures still require the supplied preflight and controlled manual tests. No Production reads or writes were made for this work.

Local evidence is under ignored test-results/review-035 and test-results/native-opening. Native tests use independent PostgreSQL 17 connections on 127.0.0.1:55435 with observed real lock contention, not single-connection PGlite. Final test counts and file hashes are recorded in the manifest. Known baseline template failures and repository lint errors must remain explicit release exceptions, not be silently called a clean full suite.

## Verified source backup

Before the coordinated extension: D:/Tayo-bar/tayo-bar-app/test-results/opening-coordinated-backup-20261202/verified.json (18 files, count and SHA-256 verified). Earlier backups remain intact. The worktree is isolated; the root working files are untouched.

## Final readiness guard completion

The final preflight returns 223 PASS rows, zero WARNING/FAIL in a supported database; verify returns 212 PASS rows. The same catalog checks run inside the install transaction and postflight. They cover required column types/nullability, source CHECK/FK constraints, valid full unique keys (key columns only, excluding INCLUDE columns), service privileges, audit sequences and schema/RLS capability. Unknown bodies, configurations, overloads or ACLs of all four unchanged legacy RPCs now fail closed. Reviewed versions are 022/024 decision claim, 026 or 034 report claim, original 028 or the reviewed merged Production decision target, and 028 ACK. No legacy RPC is replaced.

Focused readiness regression: 39/39 PASS; real PostgreSQL protocol/transition rerun: 6/6 PASS against 034 plus the reviewed Production executor and 022 decision claim. Missing column, privilege, CHECK, unique key and all four unknown legacy bodies reject installation without partial metadata. Production backup and manual Production preflight remain installation prerequisites. Earlier full-suite/build results are historical; the current follow-up changes only SQL guards, offline generation and local test fixtures. No AI, scheduler, Edge or application runtime behavior was changed in this follow-up.

## Exact Production register variant (approved adaptation)

The user-supplied function body (CRLF) has raw body MD5 bdd646e5b9c817f6bbb7737b8243d4fd and normalized MD5 2506ca86b4e327937182a74099363aeb. Compared with local 019, its lookup omits actor_role and allow_new filters and reuses succeeded imports without checking saved assignment clocks. Authorization, actor/fingerprint lock, 100-preview/hour quota, insert and JSON response are unchanged.

035 retains that exact lookup for ordinary reports. Only structured opening payloads use the existing pay-aware reuse conditions; control/upgrade fencing and the shared rollback lock are added. Production source 2506ca86b4e327937182a74099363aeb maps to target 789275960c1f857292d6e4e2c0543958. Original 019 source 1c0711fc87404751e3f6c4c9e1db8d1a independently maps to af79664ef92713c966756a46847dab63. Rollback selects the matching original body from the installed target hash; it cannot silently restore 019 over the Production variant. Owner, ACL, config and SECURITY INVOKER remain unchanged. The confirmation body/target are unchanged. The provenance helper only gains recognition of the second installed register target. Unknown bodies still stop and roll back.

Latest focused run: 40/40 PASS, including exact Production CRLF input, ordinary pending reuse with changed allow_new, succeeded reuse after saved-clock change, feature default OFF, explicit approval/pay atomicity, duplicate approval, audit proof, repeated installation, active-approval rollback refusal, source-specific rollback retaining approved wages, and unknown-body installation rollback. Native protected-protocol rerun: 6/6 PASS against that register source plus 034 and the reviewed Production decision executor. Preflight remains 223 PASS expected; verify remains 212 PASS expected. No Production action or AI change was made.
