> Historical monthly-planner scope, archived from checkpoint `9039096` on 2 December 2026. Superseded by the [single-sheet PRD](../../PRD.md). Test results below describe the old scope only.

# Working agreement

## Sources of truth

- Product scope and acceptance criteria: [docs/PRD.md](PRD.md).
- Architecture, decisions, delivery rounds: [docs/IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).
- Feature/acceptance test ownership and evidence: [docs/TEST_MATRIX.md](TEST_MATRIX.md).
- Follow the MVP scope: English UI, THB, offline, on-device storage, Android and iOS. Do not add accounts, sync, notifications, exports, or a backend without a new user request.

## Delivery and Git ownership

- Implement one delivery round at a time. Include its implementation, tests, documentation updates, and verification in the same round.
- At the end of each round, report behavior changed, files changed, checks and their actual results, coverage when applicable, FR/AC progress, and the suggested commit message. Stop for the user to commit/push and request the next round.
- The user owns staging, commits, and pushes. Do not run `git add`, `git commit`, or `git push` unless the user explicitly changes this agreement.
- Before starting a round, inspect Git status and preserve existing user changes. Do not reset, discard, or overwrite unrelated work.
- Do not mark a round complete while a required check fails or lacks evidence. Describe environment/device checks that could not run as unverified.

## Tests are part of every feature

- Every feature or behavior change must include meaningful automated tests in the same delivery round. Do not defer them to the final acceptance round.
- Every bug fix must include a regression test that reproduces the original failure before the fix.
- Cover success, invalid input, important boundaries, and relevant failures. Coverage percentages do not replace checking business rules.
- Update the test matrix when adding or changing behavior. Keep stable FR/AC or regression scenario identifiers in test descriptions. Link actual tests and evidence when they exist; planned test paths are not evidence of a pass.
- Test monetary formulas, calendar rules, recurrence, history protection, cancellations, and summary invariants without the UI.
- Test constraints, persistence, transactions, and migrations against real SQLite. Mocking a repository does not prove database correctness.
- Test providers in fresh containers and isolate each test's database and fixtures. Inject a clock; avoid tests depending on today's date, wall-clock delays, order, network, or production data.
- Add widget tests for user interactions, validation, error/loading states, preserving entered values, confirmations, status text, and applicable accessibility behavior.
- Add integration tests for complete user flows. Final device acceptance supplements the tests already shipped with each feature.
- Documentation-only rounds require documentation checks; do not add placeholder application tests or claim product ACs pass from documentation checks.

## Quality gates

- Starting in round 1, require format checking, `flutter analyze`, and the complete unit/widget suite with coverage on every round that changes code. Run affected integration checks as well.
- Minimum line coverage: 95% across domain/application and core monetary/calendar rules; 85% across all handwritten production Dart code. Include files with no test coverage in the denominator. Exclude generated code only, not handwritten bootstrap, UI, or migrations.
- Test critical money, date, history, and rollback branches explicitly even when the percentage gates pass. Do not skip tests or weaken thresholds to finish a round.
- The verification command and CI must enforce the same gates. Add tests for the coverage checker itself, including missing source files and threshold boundaries.
- For every schema change, version the schema, keep snapshots, provide migrations from all supported previous versions, and test both schema correctness and preservation of existing financial data. Never silently recreate a populated database.
- Record Android physical-device results and iOS build/core-flow results before claiming support is fully verified on both platforms.

## Language and currency

- Use English for product UI, validation, confirmations, accessibility labels, and month names. Use Gregorian years and explicit THB amounts with two decimal places.
- Keep user-entered Unicode names and notes unchanged, including existing Thai data. UI language must not change money, calendar, or storage semantics.

## Business invariants

- Money uses integer satang; parsing input must not use floating-point money arithmetic. Zero is a valid confirmed amount and is distinct from missing input.
- Months and dates are calendar values that do not shift with timezone conversion. Determine overdue status using the device's local current date via the injected clock.
- Keep `total obligations = paid + unpaid`, count each expense once, and do not carry planned balances or overdue copies into another month's totals.
- Use at most one occurrence per template and month, across all template revisions. Retain monthly cancellation records so generation cannot restore cancelled occurrences.
- Template changes preserve earlier months, paid occurrences, and explicit monthly overrides, including confirmed actual amounts. Stopping/shortening also preserves overdue occurrences.
- A change effective from a selected month replaces later scheduled template revisions after the user reviews the impact. Show the actual selected month in confirmations.
- Payment creation, correction, cancellation, and related writes must be atomic. Do not display success until persistence completes; guard against duplicate submissions.
