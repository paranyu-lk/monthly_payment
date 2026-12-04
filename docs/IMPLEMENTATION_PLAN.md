# Single-Sheet Calculator Implementation Plan

Date: 3 December 2026

Requirements: [PRD](PRD.md). Verification ownership: [test matrix](TEST_MATRIX.md). Working agreement: [AGENTS](../AGENTS.md).

This plan replaces the [archived monthly-planner plan](archive/monthly-planner/IMPLEMENTATION_PLAN.md). New rounds 0-4 and `WS-` identifiers refer to the calculator, not the original rounds 0-11.

## Confirmed baseline and scope boundary

- The user committed/pushed the previous work as checkpoint `9039096` (`chore: checkpoint monthly planner before scope reduction`). The working tree was clean when new round 0 started.
- Existing code includes exact Money, two-level category CRUD/picker, Riverpod/Drift infrastructure, recurrence generation, and scoped-change services. The visible summary still has a month label and five zero totals; financial entry and a real summary have not been implemented.
- The legacy schema is version 1, stored as `monthly_payment.sqlite`, with categories, template/version tables, and calendar-keyed income/expense rows. It cannot simply become a timeless worksheet by hiding a selector.
- Reuse monetary arithmetic, useful category interactions/validation, persistence patterns, test infrastructure, and quality tooling. Retire calendar/recurrence/history/payment application logic under the new scope after preserving the checkpoint. Keep historical schema evidence needed for the compatibility reader/tests.
- New round 0 is documentation-only. The current app does not yet meet the worksheet PRD, and old test results do not prove worksheet acceptance.

## Target architecture

Continue Flutter 3.47.5 / Dart 3.13.4, Riverpod, and Drift/SQLite using the pinned SDK and lockfile unless a justified implementation change is needed. Keep domain/application/data/presentation boundaries; UI does not execute SQL. Keep each commit buildable: round 1 may retain minimal legacy UI/storage dependencies still in use until round 2 replaces the shell and connects the worksheet store. Retire only unused code, then complete cleanup as its callers are replaced. No fake calendar identity belongs in the new worksheet.

- **Core/domain:** exact Money and shared category identities. Checked money multiplication and totals belong in the domain, along with installment count/type and category validation.
- **Worksheet domain:** immutable IncomeItem, ExpenseItem, and computed summary/group totals. Expense type is Regular/Installment; months remaining is nullable only for Regular. Completed is derived from an Installment count of zero, not a separately writable payment status.
- **Application:** validated CRUD through a shared UnitOfWork. Save validates new item fields, relationships, and all affected arithmetic ranges before atomic persistence. Deletion is individual and confirmed in the UI. No recurrence, calendar source IDs, scoped revisions, or clock-dependent worksheet identity.
- **Data:** worksheet repositories, source-item queries/streams, category references, and one-time legacy category handoff. Store source data, not editable duplicate summary totals.
- **Presentation:** one main screen with Income/Expenses/Balance, income items, expandable category/subcategory expense groups, add actions, and short add/edit forms. Totals refresh after commit. English/THB remains explicit even on a Thai device.

Proposed source ownership follows `lib/features/worksheet/` (calculation domain/summary), `income/`, `expenses/`, existing `categories/`, and shared `lib/core/`. Names may follow repository conventions during implementation; tests must link to real final paths rather than leave assumed paths marked passed.

## Storage transition decision

Use a separate calculator database, proposed `worksheet_calculator.sqlite`, instead of coercing the legacy database's calendar fields into a fake worksheet month. The legacy `monthly_payment.sqlite` remains preserved. This isolates worksheet category references from legacy template/payment references, so a legacy-only reference cannot block deleting an unused worksheet category.

The new store contains worksheet categories, income items, expense items, and minimal initialization metadata if needed for an atomic handoff marker. It has its own schema version/snapshot and supported-upgrade tests. Exact table/API names are implementation details to finalize in round 1.

Handoff contract:

1. A fresh installation with no legacy file initializes an empty worksheet normally.
2. When legacy storage exists, inspect it using a minimal read-only compatibility path. Preserve its schema and all financial records; do not run recurrence, scoped edits, or writes against it.
3. Copy main/subcategories and relationships into the new store in one transaction, preserving names and stable identities or a tested deterministic identity mapping. New income/expense lists start empty.
4. Commit the handoff marker with the imported categories. Reopening or retrying after a crash does not duplicate rows or overwrite worksheet edits. Never treat an intentionally empty worksheet as a reason to re-import categories.
5. Failed or unsupported/corrupt reads and interrupted writes leave legacy data intact and new writes consistent. Surface a recoverable initialization error and retry; do not silently reset either store or claim import success.
6. Do not use real user financial data in tests. Test old version-1 fixtures, absent/empty input, Unicode/two-level categories, legacy financial references, and populated destination stores using isolated SQLite files.

A separate store is an implementation choice for the approved compatibility behavior, not a backup/restore or archive-browser feature. Preserve historical snapshots and checkpoint references while simplifying active schema/code/tooling. Update schema consistency verification for every active schema and any compatibility artifacts retained; do not disable the gate.

## New delivery rounds

| Round | Suggested commit | Implementation and same-round tests | Main acceptance |
| --- | --- | --- | --- |
| 0 | `docs: redefine single-sheet calculator scope` | Archive old contracts/evidence, write English worksheet PRD, plan, test matrix, README, and active AGENTS. Validate decisions, IDs, formulas, links, archive provenance, and unchanged code. | Documentation only; no worksheet product pass. |
| 1 | `feat: establish worksheet data and calculations` | Add worksheet models/calculations/repositories/store/handoff. Adapt category repositories to worksheet references. Retire unused calendar/recurrence/scoped/payment code and obsolete tests together, keeping needed legacy compatibility evidence. Tests: integer money/counts/multiplication/overflow, Completed/type changes, exact-once grouping, SQLite constraints, handoff/rollback/retry/reopen, legacy preservation, and provider isolation. Add native storage/handoff integration. | WS-AC03-17 domain/data portions; WS-AC18-22 storage portions. |
| 2 | `feat: add worksheet summary and income entry` | Replace month/five-total shell with three totals and calendar-independent identity. Add income list/forms/edit/delete, shared pending/failure/confirmation behavior, and category UI connection to the new store. Tests: income sum/edit/delete, explicit zero, input/aggregate errors, failures/duplicate submit, unsaved guard, empty state, persistence, English/THB and scaled text. Add native income flow. | WS-AC01-02; WS-AC13-15 and WS-AC18-23 income/summary portions. |
| 3 | `feat: add regular and installment expenses` | Add expense list/forms/types/category selection, manual months, remaining amount, Completed/reactivation, and full category/global summaries. Tests: every expense/type/count transition, financial fixture, direct category/child ownership, arithmetic errors, guarded category/expense deletion including Completed references, retained input, rollback/reopen, and native expense/category flows. | WS-AC03-17; complete worksheet flows for WS-AC18-23. |
| 4 | `test: verify single-sheet offline mobile acceptance` | Run complete cross-feature flows, supported upgrade/handoff and controlled process restart, offline, date-independence, narrow/large-text UI, builds and device acceptance. Fix defects with reproducing regressions in this round. This supplements tests shipped in rounds 1-3. | Complete WS-AC01-24; physical Android and iOS evidence. |

Do not resume the original rounds 6-11. Every new round stops for user-owned staging/commit/push and the next instruction. The checkpoint already preserves old code; do not delete it from Git history or mutate commits.

## Financial fixtures and validation ownership

Use the exact fixture in the PRD as independent test data: income 32,000, Expenses 16,000, Balance 16,000, Food 6,000, Phone 2,000 x 6 = 12,000, and an excluded Completed installment. Test six-to-five leaves headline totals unchanged, zero excludes at every level, and zero-to-three reactivates. Direct Food 500 changes global Expenses by exactly 500.

Test standalone negative Balance and exact 0.10 + 0.20. Validate item amounts, aggregate sums, and amount-times-count bounds before committing, including when an individual valid amount would overflow a total/product. Changing type must clear incompatible installment state. Root/child selections are revalidated at save time, including after concurrent category changes.

Forms retain invalid/unsaved values, block duplicate submissions while pending, and show errors near fields. Updates to lists/totals follow successful storage. Save failure must leave previously saved data/summary intact and permit retry without duplicate records. Completed is visible text and not paid/unpaid tracking.

## Test strategy and quality gates

- **U:** pure monetary/count/type/calculation invariants, property-style deterministic input sets, grouping, and range boundaries.
- **R:** real SQLite memory/files for constraints, foreign keys, completed references, transactions, failed writes, reopen, schema/version consistency, and legacy category handoff.
- **P:** new containers/providers per test; shared UnitOfWork and destination store; loading/error/retry and stream refresh after commit.
- **W:** real interactions, field/type/category changes, empty states, invalid values, confirmations, immediate unsaved back, pending/failure retention, English/THB, long Unicode, and 320x640 at 2.5x text where applicable.
- **I/D:** complete delivered UI/native flows on isolated test data; Android/iOS build, native category handoff, offline process relaunch without reinstall/clearing proof state, and physical Android acceptance.

Every code round runs `dart run tool/verify.dart`: pinned SDK, formatting, analyzer, schema artifacts, full unit/widget/repository/tool tests, and coverage. Run affected native suites with `dart run tool/verify.dart mobile android DEVICE_ID` and `dart run tool/verify.dart mobile ios SIMULATOR_UDID`.

Keep coverage floors of 95% for domain/application/core monetary rules and 85% across all handwritten production Dart. Existing legacy files still count while in `lib/`; retire them intentionally with their obsolete tests, not by exclusions or skips. Keep critical branch assertions regardless of percentages. Generated exclusions and missing-file checks remain strict; preserve CI parity.

Round 0 runs document checks only and records exactly what was checked. Historical 162-test/coverage/native evidence belongs to checkpoint `9039096`; it is not a run of the worksheet scope. Tests/acceptance begin as planned until implementation and actual evidence exist. Reuse components only after testing their new contracts and storage adapters.

## Round 0 exit criteria (completed at 1e8327a)

- All 15 interview decisions are reflected in the new scope and rules.
- Eight WS-FR, 24 WS-AC, regression ownership, and round/test mapping are complete and unambiguous.
- Old PRD/plan/matrix/agreements/README remain archived with checkpoint/hash provenance; historical source paths do not masquerade as current code evidence.
- Active documents agree on the five new rounds and worksheet behavior; no stale active calendar/planner instructions remain.
- Document links and tables are valid; no application, test, schema, generated, snapshot, dependency, CI, or Git staging changes occur.
- Only documentation checks are marked passed; no worksheet product acceptance is claimed.

## New round 1 implementation record - 2 December 2026

- Started from clean checkpoint `1e8327a` after the user committed the new scope documentation. No user changes were overwritten; staging/commits/pushes remain user-owned.
- Added IncomeItem/ExpenseItem, Regular/Installment, manual count parsing, derived Completed/contribution/remaining amount, checked Money multiplication, and immutable WorksheetSummary with exact-once main/subcategory totals. Validation rejects invalid identities/relationships, negative inputs/counts, duplicate persisted input identities, and arithmetic overflow.
- Replaced the active database with `worksheet_calculator.sqlite`, version 1, four tables: categories, income_items, expense_items, worksheet_initialization. Counts/type/amount/root/child constraints and non-cascading references are enforced by real SQLite; raw SQL cannot store an overflowing installment product.
- AppDatabase.ready performs integrity/foreign-key checks before trusting an existing marker. Category import and the marker commit together, preserving original category IDs/names/relationships. Existing marker or destination data prevents re-import or overwrite. The read-only worker-isolate reader never creates/migrates/changes the old file or copies legacy financial rows. Failed/unsupported/corrupt handoff remains retryable without reset.
- Repositories await readiness. Financial save/delete uses transactions and validates the complete summary before commit, including aggregate sums; shared UnitOfWork spans multiple writes. WorksheetService and Riverpod dependencies use the same worksheet database. Existing category UI now uses worksheet references, including Completed protection.
- Retired unused recurrence/scoped-change models, services, providers, tests, and fixtures. Their code remains at checkpoint 9039096. Kept only the clock/calendar types/providers used by the existing summary shell, with their tests/coverage, until round 2 replaces that UI.
- Preserved the old snapshot/helpers byte-for-byte under drift_schemas/legacy and test/drift/legacy. Added new worksheet snapshot/helpers under drift_schemas/worksheet and test/drift/generated; build.yaml and the shared schema check cover both artifact sets. No delivered snapshot was overwritten with the new store's schema.
- Promoted the already-locked sqlite3 3.9.2 dependency from dev to runtime for the compatibility reader; no package versions changed. CI entry points and coverage floors are unchanged.
- Added a reproducing WS-RG15 regression before fixing the destination integrity gap: a stored initialization marker previously let a foreign-key-corrupt destination open successfully. Readiness now validates even initialized stores; tests also cover failed CHECK constraints while preserving the corrupt source for recovery.
- The visible summary is still the old month/five-zero-total shell. Three-total summary, calendar removal from that screen, and financial entry UI remain rounds 2-3. Record actual code/native results and partial WS acceptance in the test matrix; backend correctness alone is not complete product acceptance.


## New round 2 implementation record - 2 December 2026

- Started clean at `0178ea4` after the user pushed round 1. Staging, commits, and pushes remain user-owned.
- Replaced the month/five-total shell with the live Income/Expenses/Balance worksheet, income list and add/edit/delete forms, explicit THB, optional Unicode notes, and empty states. Existing expense records supply read-only main-category totals; expense entry and detailed groups remain round 3.
- Added an immutable WorksheetSnapshot, read through WorksheetService in one UnitOfWork transaction. Drift invalidations subscribe before snapshot loading; category/income/expense lists and computed totals therefore come from one committed database state. Loading and initialization/read errors have distinct UI states and manual retry without inventing zero balances.
- Income forms validate required names, exact non-negative amounts including explicit zero, and aggregate overflow. Failed writes retain input and previously saved totals; stale identities show a useful message without recreating a deleted record. Pending save/delete prevents duplicate actions and back navigation. Individual deletion and unsaved edits require confirmation.
- Retired remaining clock/date/month/calendar-label production code with its obsolete tests. No date identity or clock dependency remains in the worksheet. Preserved the frozen compatibility artifacts, dependencies, SDK pin, CI, PRD, and working agreement.
- Added a reproducing WS-RG16 regression: a previous success SnackBar obscured the next form's Save action at large text and left edited notes unsaved. Opening a form now removes pending/current messages. The regression asserts the edited notes are actually persisted, in addition to checking layout.
- Bootstrap accepts an optional database injection for isolated tests; normal startup still uses the production provider. Every test uses its own in-memory or temporary store and never touches production financial files.
- Same-round tests cover atomic provider refresh/rollback, error/retry, full income CRUD/notes, zero/exact satang, validation/overflow, failed writes and stale records, pending duplicate guards, immediate dirty navigation, narrow/2.5x layouts, English on Thai locale, exact negative THB balance, and unchanged stored counts/totals after advancing the UI clock 400 days. Native income integration includes SQLite close/reopen with all stored fields compared; that is not process-restart acceptance.
- Verification results and remaining acceptance boundaries are recorded in the [round 2 test evidence](TEST_MATRIX.md#new-round-2-evidence---2-december-2026). Round 3 begins only after user-owned commit/push and the next instruction. Suggested commit: `feat: add worksheet summary and income entry`.


## New round 3 implementation record - 2 December 2026

- Started from clean `72e09f5` after the user committed round 2 and requested the next round. Staging, commits, and pushes remain user-owned.
- Added expense add/edit forms for Regular/Installment, required name/amount/main category, optional child/notes, manually entered months, and a checked remaining-amount preview. Explicit zero is valid. Changing to Regular clears count state; returning to Installment requires a fresh count.
- The main screen now has Add expense and expandable main/subcategory groups. Direct items appear once under the root; child items appear once under their child. Headline/main/child totals use the existing immutable transactional snapshot. Completed remains visible with zero contribution and can reactivate without changing ID. Source amounts and notes remain visible even for Completed items.
- Added commit-time category validation inside the shared UnitOfWork and typed main/child failures, in addition to existing raw SQLite relationship constraints. The reusable picker renders those failures beside the correct field. A changed root clears incompatible children; stale cached roots/children cannot commit.
- Reused guarded navigation, confirmations, pending/failure handling, and post-commit messages for expense saves/deletes. A category-management link inside the expense form preserves the draft, supports a fresh installation with no categories, and removes returning SnackBars before they can cover Save. All expense fields stay mounted in a scrollable short form, including on narrow/large-text screens, so off-screen required fields still validate.
- WS-RG17 reproduced missing inline stale-category errors before the fix: Form.validate ran before the rebuilt picker received the commit failure. Explicit FormField forceErrorText now updates the correct error immediately. Extended WS-RG16 with a reproduced Category saved message obscuring the returning expense form; both regressions assert data/error behavior after actual interactions.
- Added same-round pure validation and real-SQLite application tests, 20 expense widget flows, and a native complete fixture covering income/expense/category interactions, 6→5→0→3 installments, type changes, direct grouping, deletion confirmation, Completed category protection, rename preservation, zero/satang, and complete database-row equality after reopen. Native checks use isolated directories, not production files.
- WS-RG18 reproduced long-name deletion dialog overflow at 320x640/2.5x. The shared income/expense confirmation now scrolls title/content while keeping actions usable; the regression scrolls the dialog, cancels without changing data, then confirms individual deletion.
- Kept schema version 1, generated/snapshot/legacy artifacts, dependencies, SDK pin, CI, PRD, and AGENTS unchanged. The existing monetary/storage/domain tests remain in the full suite; coverage thresholds and exclusions are unchanged.
- Quality/native evidence and remaining round 4 boundaries are recorded in the [round 3 test evidence](TEST_MATRIX.md#new-round-3-evidence---2-december-2026). Suggested commit: `feat: add regular and installment expenses`. Stop after this round for the user to stage/commit/push and request round 4.

- Round 3 final verification completed 3 December 2026: 137 tests; handwritten lib 1125/1127 (99.82%), domain/application 220/220 (100%); final iOS Simulator and Android Emulator build/integration suites passed 5 flows each. Physical Android and controlled OS process-restart/upgrade/date acceptance remain round 4.
