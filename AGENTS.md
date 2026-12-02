# Working agreement

## Active sources of truth

- Product scope and acceptance criteria: [docs/PRD.md](docs/PRD.md).
- Architecture, decisions, and new delivery rounds 0-4: [docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md).
- Worksheet test ownership and actual evidence: [docs/TEST_MATRIX.md](docs/TEST_MATRIX.md).
- Previous planner requirements/results: [historical archive](docs/archive/monthly-planner/README.md), checkpoint `9039096`. Archived instructions and old round/FR/AC/RG identifiers are historical, not additional active requirements.
- Follow the confirmed MVP: one persistent calendar-independent worksheet, English UI, THB, offline local storage, Android and iOS. Do not reintroduce calendar periods/history, forecasts, recurrence, payment tracking, due/overdue logic, automatic installment progression, reset-all, accounts, sync, notifications, exports, or a backend without a new user request.

## Delivery and Git ownership

- Implement one new delivery round at a time, including its implementation, tests, documentation, and verification. Distinguish these worksheet rounds 0-4 from historical planner rounds.
- At each round's end report behavior/files changed, actual checks/results, coverage when applicable, WS-FR/WS-AC progress, limitations, and a suggested commit message. Stop for the user to commit/push and request the next round.
- The user owns staging, commits, and pushes. Do not run `git add`, `git commit`, or `git push` unless explicitly authorized to change this agreement.
- Inspect Git status first; preserve unrelated work. The user saved the planner code in checkpoint `9039096` before this scope change. Do not reset, discard, or overwrite user changes.
- Do not mark a round complete while a required check fails or lacks evidence. Device/build checks that could not run are unverified, never passed.
- New round 0 changes documentation only. Do not change application code, tests, schema, generated code, snapshots, dependencies, or CI in that round.

## Tests accompany every feature

- Ship meaningful automated tests with every feature/behavior change, and a reproducing regression test with every bug fix, in the same round.
- Cover success, invalid input, important boundaries, and relevant failures. Use stable `WS-ACxx`/`WS-RGxx` identifiers for worksheet tests. Retain archived identifiers as history rather than reusing their passes for new acceptance.
- Update the matrix with actual test paths and assertions once implemented. Planned paths and historical component passes are not current product acceptance evidence.
- Test money, integer count rules, Completed/reactivation, multiplication, aggregation, and summary invariants without the UI.
- Test persistence, constraints, transactions, upgrades, category handoff, rollback, and retry against real SQLite. Repository mocks alone do not establish database correctness.
- Isolate every container, database, fixture, and temporary directory. No production user data, network, today's date, clock-dependent resets, wall-clock delays, or test-order dependencies.
- Add widget tests for forms, field errors, type changes, category selection, pending/failure states, preserved input, duplicate submit protection, deletion/unsaved confirmations, English/THB, Unicode, and large text where applicable.
- Add integration tests for complete delivered flows in the same feature round. Final acceptance supplements those tests; do not defer feature tests until the last round.
- Documentation-only rounds require documentation checks, not placeholder application tests. Do not claim WS-FR/WS-AC passes from document checks.

## Quality gates

- Every code round runs formatting checks, `flutter analyze`, complete unit/widget/repository tests with coverage, and affected native integration checks through the shared local/CI verification entry points.
- Keep at least 95% line coverage for domain/application and core monetary rules and 85% across all handwritten production Dart in `lib/`. Include untested files in the denominator; exclude only genuinely generated code under the existing gate policy.
- While legacy production files remain in `lib/`, they still count and require tests. Retire unused calendar/planner code and its obsolete tests together in the planned code round; do not hide files or weaken thresholds to make the new scope pass.
- Explicitly test critical arithmetic, category counting, Completed/type changes, range/overflow, handoff/retry, and rollback branches even when coverage passes.
- Preserve the shared verifier and CI gates. A storage redesign requires versioned snapshots, real data-preservation/transition tests, and migrations for supported upgrades; never silently recreate or wipe a populated database.
- Record physical Android results and iOS build/core-flow results before claiming both platforms are fully verified. Emulator/simulator evidence does not replace the physical-device requirement.

## Language and currency

- Use English for UI, field errors, confirmations, accessibility labels, and statuses. The worksheet has no calendar month/year label or selector; `months remaining` is a user-entered count.
- Show explicit THB with two decimal places, independently of device locale. Preserve Unicode names/notes, including Thai, exactly as saved.

## Worksheet invariants

- Store monetary values as signed 64-bit integer satang. Parse required non-negative input with at most two decimal places without floating-point arithmetic. Explicit zero is valid and differs from missing input.
- Regular contributes its amount. Installment contributes its monthly amount only when months remaining is greater than zero. At zero, retain the item with Completed text and contribution zero everywhere.
- Installment months remaining is a required non-negative integer edited manually. Regular has no remaining count; switching types removes incompatible state. Increasing zero to a positive count reactivates the contribution.
- `Income = sum(income amounts)`, `Expenses = sum(eligible expense amounts)`, `Balance = Income - Expenses`. Balance may be negative. Remaining installment amount is amount times remaining months and is informational, never another expense contribution.
- Check arithmetic ranges before committing a change, including aggregate sums and installment multiplication. Reject overflow without wrapping, truncation, or partial writes.
- Require a valid main category; optional child must belong to it. Count direct/main/subcategory items once; global Expenses equals summed main-category contributions. Completed contributes zero at each level.
- Renaming categories preserves identity and amounts. Block deleting categories referenced by worksheet children/expenses, including Completed items. Never cascade-delete financial data; confirm individual deletion.
- Saved worksheet data never changes because of date/month/year changes. No auto reset, carry-forward, recurrence generation, or decrementing remaining months.
- Preserve legacy planner storage; copy categories safely, start new financial lists empty, and never merge old monthly financial rows automatically. Handoff is atomic/idempotent and must not overwrite an existing worksheet. Legacy-only references must not block deletion of otherwise-unused worksheet categories.
- Commit mutations atomically, guard duplicate submits, retain input on failure, and report success only after persistence. Recompute totals from saved source items rather than independently mutable summary fields.
