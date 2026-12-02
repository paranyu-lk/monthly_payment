# Worksheet Feature and Acceptance Test Matrix

Date: 2 December 2026

Requirements: [PRD](PRD.md). Delivery ownership: [implementation plan](IMPLEMENTATION_PLAN.md). Historical evidence: [monthly-planner archive](archive/monthly-planner/README.md).

## Status and evidence rules

New rounds 1-2 add worksheet models/calculations, transactional repositories, an isolated store, category handoff, category UI, a live three-total/date-independent screen, and income CRUD. Expense forms and detailed expense groups remain round 3. Entries below distinguish current evidence from complete product acceptance. The archived 162-test results describe checkpoint `9039096`, not a worksheet run.

- **planned:** no complete current-scope test/evidence yet.
- **partial:** some assertions implemented and verified; identify missing behavior/levels explicitly.
- **passed:** complete required assertions and actual evidence exist. A name, percentage, planned path, old pass, or document check is insufficient.
- **failed:** an executed check fails; retain the failure and follow-up result.
- **blocked:** a required check cannot run; record command/date/reason and leave it unverified.

Levels: **U** pure unit/domain; **R** real SQLite repositories/storage; **P** application/providers; **W** widget; **I** native integration; **D** physical device/build acceptance. Lower-level evidence does not replace required platform/UI evidence.

Use stable `WS-ACxx` and `WS-RGxx` identifiers in new test descriptions. The test-owner names below are planned areas, not links to nonexistent test files. Replace them with real paths/test names/evidence as each feature ships. Historic IDs remain in the archive; do not recycle their status.

## Feature coverage

| Feature | Required behavior | Acceptance | Owner rounds | Required levels | Status |
| --- | --- | --- | --- | --- | --- |
| WS-FR01 | One persistent date-independent worksheet; three totals | WS-AC01, WS-AC08, WS-AC13, WS-AC18, WS-AC19 | 1, 2, 3 -> 4 | U/R/P/W/I/D | partial |
| WS-FR02 | Multiple income item CRUD and automatic totals | WS-AC02, WS-AC14, WS-AC15, WS-AC17, WS-AC18, WS-AC20 | 1, 2 -> 4 | U/R/P/W/I | partial |
| WS-FR03 | Regular/Installment expense CRUD and type transitions | WS-AC03, WS-AC04, WS-AC11, WS-AC12, WS-AC15-18, WS-AC20 | 1, 3 -> 4 | U/R/P/W/I | partial |
| WS-FR04 | Two-level categories, guarded CRUD, exact-once grouping | WS-AC08-10, WS-AC12, WS-AC17, WS-AC21 | 1, 2, 3 -> 4 | U/R/P/W/I | partial |
| WS-FR05 | Manual remaining months, outstanding amount, Completed/reactivation | WS-AC04-07, WS-AC11, WS-AC16, WS-AC19 | 1, 3 -> 4 | U/R/P/W/I | partial |
| WS-FR06 | Exact satang, zero/range/field/relationship validation | WS-AC13-17, WS-AC20 | 1, 2, 3 -> 4 | U/R/P/W/I | partial |
| WS-FR07 | Offline durable data and non-destructive category handoff | WS-AC18-22, WS-AC24 | 1, 2, 3 -> 4 | R/P/W/I/D | partial |
| WS-FR08 | English/THB, usable forms/states, accessibility, platform readiness | WS-AC01, WS-AC20, WS-AC23, WS-AC24 | 2, 3 -> 4 | W/I/D | partial |

## Acceptance ownership

Read the complete assertion in the PRD; these summaries do not reduce it. New financial paths belong to the planned worksheet/income/expense areas, with core Money/category/handoff tests as appropriate.

| Acceptance | Assertions to implement and verify | Planned owner / levels | Implement -> complete | Status |
| --- | --- | --- | --- | --- |
| WS-AC01 | Fresh empty worksheet, three zeros/add actions, no samples/calendar UI | [summary/bootstrap](../test/features/summary/presentation/monthly_summary_page_test.dart), [native first launch](../integration_test/first_launch_test.dart); W/I (expense add action remains round 3) | 2 -> 4 | partial |
| WS-AC02 | Salary 30,000 + Extra 2,000 = 32,000; edit/delete refresh Income/Balance without recurrence | [repositories](../test/core/data/repositories_test.dart), [income UI](../test/features/income/presentation/income_flow_test.dart), [native income](../integration_test/income_test.dart); R/P/W/I | 1, 2 -> 4 | passed |
| WS-AC03 | Regular amount counted once, no remaining count, CRUD updates totals | [domain](../test/features/worksheet/domain/worksheet_test.dart), [repositories](../test/core/data/repositories_test.dart); U/R (expense UI pending) | 1, 3 -> 4 | partial |
| WS-AC04 | Phone 2,000 x 6 shows 12,000 remaining and contributes only 2,000 | [domain](../test/features/worksheet/domain/worksheet_test.dart); U/R via fixture (installment UI pending) | 1, 3 -> 4 | partial |
| WS-AC05 | Zero months retains Completed row, remaining/contribution zero at every level | [domain](../test/features/worksheet/domain/worksheet_test.dart), [repositories](../test/core/data/repositories_test.dart); U/R (Completed expense UI pending) | 1, 3 -> 4 | partial |
| WS-AC06 | Zero to three reactivates same ID, contributes monthly amount, remaining 6,000 | [domain](../test/features/worksheet/domain/worksheet_test.dart), [repositories](../test/core/data/repositories_test.dart); U/R (reactivation UI pending) | 1, 3 -> 4 | partial |
| WS-AC07 | Six to five changes remaining 12,000 to 10,000, headline totals unchanged | [domain](../test/features/worksheet/domain/worksheet_test.dart); U (count edit UI pending) | 1, 3 -> 4 | partial |
| WS-AC08 | Independent full fixture: Income 32,000, Expenses/Balance 16,000, Food 6,000; Completed excluded, no double count | [domain](../test/features/worksheet/domain/worksheet_test.dart), [repositories](../test/core/data/repositories_test.dart), [summary](../test/features/summary/presentation/monthly_summary_page_test.dart); U/R/W (full expense interaction pending) | 1, 3 -> 4 | partial |
| WS-AC09 | Optional child and direct Food 500 -> Food 6,500, Expenses 16,500 | [domain](../test/features/worksheet/domain/worksheet_test.dart), [picker](../test/features/categories/presentation/category_picker_test.dart); U/R/W (expense form pending) | 1, 3 -> 4 | partial |
| WS-AC10 | Rename keeps values; delete cancel/unused succeed; children/expenses/Completed references block cascade | [category service](../test/features/categories/application/category_service_test.dart), [category UI](../test/features/categories/presentation/category_management_test.dart), [native categories](../integration_test/categories_test.dart); R/W/I | 1, 2, 3 -> 4 | passed |
| WS-AC11 | Regular -> Installment requires count; reverse clears metadata, including Completed -> active Regular | [domain](../test/features/worksheet/domain/worksheet_test.dart), [repositories](../test/core/data/repositories_test.dart); U/R (type-switch form pending) | 1, 3 -> 4 | partial |
| WS-AC12 | Expense amount/category edit and individual delete update old/new grouping and global totals atomically | [repositories](../test/core/data/repositories_test.dart); R (expense UI/global category UI pending) | 1, 3 -> 4 | partial |
| WS-AC13 | Income 10,000 minus Expenses 12,000 displays actual negative THB 2,000 | [domain](../test/features/worksheet/domain/worksheet_test.dart), [summary](../test/features/summary/presentation/monthly_summary_page_test.dart); U/R/W, exact THB −2,000.00 and live negative updates | 1, 2, 3 -> 4 | passed |
| WS-AC14 | 0.10 + 0.20 exact through parse/save/reopen/sum/display | [domain](../test/features/worksheet/domain/worksheet_test.dart), [persistence](../test/core/data/persistence_test.dart), [income UI](../test/features/income/presentation/income_flow_test.dart), [native income](../integration_test/income_test.dart); U/R/W/I, parse/save/reopen/sum/display exact satang | 1, 2, 3 -> 4 | passed |
| WS-AC15 | Reject blank/negative/malformed/overprecise amounts and sum/product overflow; retain input/data | [domain](../test/features/worksheet/domain/worksheet_test.dart), [repositories](../test/core/data/repositories_test.dart), [SQL constraints](../test/core/data/schema_constraints_test.dart), [income UI](../test/features/income/presentation/income_flow_test.dart); U/R/W (expense form errors pending) | 1, 2, 3 -> 4 | partial |
| WS-AC16 | Count required integer >=0 only on Installment; reject invalid/range input; accept zero | [domain](../test/features/worksheet/domain/worksheet_test.dart), [SQL constraints](../test/core/data/schema_constraints_test.dart); U/R (installment form pending) | 1, 3 -> 4 | partial |
| WS-AC17 | Required names/main category, matching optional child, stale selection checks, Unicode notes | [domain](../test/features/worksheet/domain/worksheet_test.dart), [category UI](../test/features/categories/presentation/category_management_test.dart), [income UI](../test/features/income/presentation/income_flow_test.dart), [native income](../integration_test/income_test.dart); U/R/W/I (expense category/name form pending) | 1, 2, 3 -> 4 | partial |
| WS-AC18 | Every saved field/relationship and rebuilt totals survive offline close/process relaunch | [persistence](../test/core/data/persistence_test.dart), [native storage](../integration_test/database_test.dart), [native income](../integration_test/income_test.dart); R/I (database close/reopen; complete process-restart UI pending) | 1, 2, 3 -> 4 | partial |
| WS-AC19 | Date/month/year changes do not change stored worksheet/counts/totals or introduce calendar UI | [persistence](../test/core/data/persistence_test.dart), [summary](../test/features/summary/presentation/monthly_summary_page_test.dart); R/W, unchanged source snapshot/counts/totals after 400-day UI-clock advance, no calendar UI (controlled native date/relaunch acceptance pending) | 1, 2, 3 -> 4 | partial |
| WS-AC20 | Pending/failure/duplicate submission, no false success, deletion cancel, unsaved back, atomic retry | [repositories](../test/core/data/repositories_test.dart), [category UI](../test/features/categories/presentation/category_management_test.dart), [income UI](../test/features/income/presentation/income_flow_test.dart), [summary retry](../test/features/summary/presentation/monthly_summary_page_test.dart), [native income](../integration_test/income_test.dart); R/P/W/I (expense form states pending) | 1, 2, 3 -> 4 | partial |
| WS-AC21 | Preserve legacy data, copy categories/relationships, new financial lists empty; legacy refs isolated | [handoff](../test/core/data/legacy_categories_test.dart), [native storage](../integration_test/database_test.dart); R/I (controlled process-upgrade acceptance pending) | 1 -> 4 | partial |
| WS-AC22 | Absent/empty/repeated/interrupted/unsupported/corrupt handoff, no duplicates or overwritten edits, safe failure/retry | [handoff](../test/core/data/legacy_categories_test.dart), [persistence](../test/core/data/persistence_test.dart), [summary retry](../test/features/summary/presentation/monthly_summary_page_test.dart); R/P/W/I (controlled upgrade/relaunch acceptance pending) | 1 -> 4 | partial |
| WS-AC23 | English on Thai device, THB decimals, long Unicode, narrow 320x640/2.5x text, Completed text | [category UI](../test/features/categories/presentation/category_management_test.dart), [summary](../test/features/summary/presentation/monthly_summary_page_test.dart), [income UI](../test/features/income/presentation/income_flow_test.dart), [native income](../integration_test/income_test.dart); W/I (expense/Completed layout pending) | 2, 3 -> 4 | partial |
| WS-AC24 | Complete native flows, offline process restart without reinstall/clearing proof data, Android physical + iOS build/core flows | mobile acceptance; I/D | feature rounds -> 4 | planned |

## Cross-feature regressions

These are additional scenarios, not replacements for acceptance. Add more stable identifiers when defects are found; record reproducing failure before the fix and the final passing evidence.

| Regression | Scenario and required result | Levels | Owner rounds | Status |
| --- | --- | --- | --- | --- |
| WS-RG01 | Same worksheet survives local date/month/year/timezone changes; no count decrement/reset/generation | U/R/W/I | 1-4 | partial |
| WS-RG02 | Completed excluded from direct/subcategory/main/global totals while still visible and persistent | U/R/P/W/I | 1, 3, 4 | partial |
| WS-RG03 | Reactivation and type switches clear incompatible state and retain identity without duplicate items | U/R/W/I | 1, 3, 4 | partial |
| WS-RG04 | Sum of main-category contributions equals Expenses; mixed direct/child items counted once | U/R/P/W/I | 1, 3, 4 | partial |
| WS-RG05 | Explicit zero differs from blank; negative Balance allowed; entered amounts stay non-negative | U/R/W/I | 1-4 | partial |
| WS-RG06 | Boundary satang/count input, sum/subtraction/product overflow never wraps/truncates/partially saves | U/R/P/W/I | 1-4 | partial |
| WS-RG07 | Main-category change clears incompatible child; stale IDs/wrong parent rejected at commit | U/R/P/W/I | 1, 3, 4 | partial |
| WS-RG08 | Pending duplicate submit, failed save/delete, retry and committed summary refresh preserve consistency | R/P/W/I | 1-4 | partial |
| WS-RG09 | Clean/immediately dirty back navigation, keep editing/discard, delete cancellation preserve intended data | W/I | 2-4 | partial |
| WS-RG10 | Handoff repeated/interrupted after partial category work is atomic/idempotent and never overwrites existing edits | R/P/I | 1, 4 | partial |
| WS-RG11 | Legacy financial rows/schema remain intact and never enter worksheet totals or its category deletion guards | R/I | 1, 3, 4 | partial |
| WS-RG12 | Referenced/completed categories reject deletion; unused delete and rename retain all financial values/IDs | R/P/W/I | 1-4 | partial |
| WS-RG13 | English UI, THB code/decimals, Unicode names and Completed text remain usable at large text | W/I/D | 2-4 | partial |
| WS-RG14 | Fresh containers/databases/fixtures isolated; coverage includes missing/untested handwritten files and preserves thresholds | U/R/P/W | every code round | partial |
| WS-RG15 | Unsupported/corrupt legacy/destination storage fails safely without resetting data; retry gives truthful state | R/P/W/I | 1, 2, 4 | partial |
| WS-RG16 | A recent success message cannot obscure Save in the next income form at 2.5x; edited notes are persisted | [income UI](../test/features/income/presentation/income_flow_test.dart); W | 2 | passed |

## Confirmed-decision trace

Q1-Q15 refer to the scope interview in this chat, including the user's revised answer to Q6. All are confirmed product decisions, not documentation test passes for the app.

| Interview | Confirmed decision | Requirements / acceptance |
| --- | --- | --- |
| Q1 | Persistent sheet independent of calendar | WS-FR01; WS-AC01, WS-AC18, WS-AC19 |
| Q2 | Three totals; remove paid/unpaid/payment/due/overdue tracking | WS-FR01, WS-FR08; WS-AC01, WS-AC08 |
| Q3 | Keep two-level categories | WS-FR04; WS-AC09, WS-AC10, WS-AC17 |
| Q4 | One editable amount per item; no estimate/actual | WS-FR02, WS-FR03; WS-AC02, WS-AC03, WS-AC12 |
| Q5 | Multiple income items, auto sum | WS-FR02; WS-AC02 |
| Q6, revised | Distinguish expense types and retain remaining-month count for installments | WS-FR03, WS-FR05; WS-AC04, WS-AC16 |
| Q7 | Multiple items per category; header total derived | WS-FR04; WS-AC08, WS-AC09, WS-AC12 |
| Q8 | Regular/Installment independent of main/subcategory | WS-FR03, WS-FR04; WS-AC03, WS-AC04, WS-AC11 |
| Q9 | Remaining months edited manually | WS-FR05; WS-AC07, WS-AC19 |
| Q10 | Expenses uses monthly installment, not all remaining payments | WS-FR05; WS-AC04, WS-AC08 |
| Q11 | Zero means retained Completed, excluded from totals, reactivatable | WS-FR05; WS-AC05, WS-AC06 |
| Q12 | Show amount x remaining months beside installment | WS-FR05; WS-AC04, WS-AC07 |
| Q13 | One main screen and short forms; update after successful save | WS-FR08; WS-AC01, WS-AC02, WS-AC12, WS-AC20 |
| Q14 | No clear-all/reset-all; individual edits/deletes | WS-FR01, WS-FR08; PRD out-of-scope and interaction contract |
| Q15 | Keep categories, empty new financial lists, preserve legacy data | WS-FR07; WS-AC21, WS-AC22 |

English/THB, offline local persistence, Android/iOS, user-owned Git actions, and comprehensive same-round tests remain established requirements from the earlier agreement.

## Quality gates and round 0 evidence

Code rounds use the existing shared verifier and native entry points. Require at least 95% domain/application/core monetary line coverage and 85% across all handwritten `lib/`. Do not skip failures, exclude legacy handwritten files still in production, or replace scenario assertions with percentages. New source paths with no coverage fail the existing gate. Store compatibility/schemas/fixtures are tested against real SQLite.

No Flutter test/analyzer/build/native command is required for documentation-only round 0. The following evidence records document checks only. Product acceptance and actual implementation test links must be added in later rounds.

| Document check | Required assertions | Status / evidence |
| --- | --- | --- |
| WS-DOC01 | Q1-Q15 decisions and retained agreements appear in the PRD/plan; fixture totals and completed/reactivation formulas agree | passed - 2 Dec 2026: traced Q1-Q15 and retained agreements; independently checked integer-satang fixture, manual-count, Completed/reactivation, direct-category, negative-balance and 0.10+0.20 examples. |
| WS-DOC02 | Exactly 8 WS-FR, 24 WS-AC, 15 WS-RG, five rounds 0-4; every AC mapped, unique IDs, no legacy pass reused | passed - 2 Dec 2026: verified 8 WS-FR, 24 WS-AC, 15 WS-RG, all AC mapped to a feature/owner, unique IDs, five rounds 0-4, and every product status still planned. |
| WS-DOC03 | All local documentation links resolve; archived source references point to checkpoint history rather than future-deleted code | passed - 2 Dec 2026: 46 local links resolve across active/archive documents; historical source references use checkpoint paths instead of links to retiring files. |
| WS-DOC04 | Archive matches the five original checkpoint documents apart from explicit banners/link adaptation and trailing-whitespace normalization; provenance hashes retained | passed - 2 Dec 2026: verified SHA-256 against git show 9039096 for all five originals, and reconstructed each archive with only its banner, link adaptation and trailing-whitespace normalization. |
| WS-DOC05 | Documentation-only diff; no code/tests/schema/generated/snapshots/dependencies/CI or staged changes; whitespace check passes | passed - 2 Dec 2026: Git diff/added-file allowlist confirms documentation only; no code/tests/schema/generated/snapshots/dependencies/CI changes or staging; whitespace check passed. |

Round 0 verification used local Python checks for document IDs, interview/feature/AC mapping, independent integer arithmetic, local-link and table structure, checkpoint SHA-256/archive reconstruction, and the Git scope/staging allowlist, plus `git diff --check`. No application tests, analyzer, builds, device checks, or remote CI results were run or claimed in this documentation-only round. The archived planner's recorded results remain historical.

At round 0 delivery, only documents had changed and new rounds 1-4 were planned. The implementation records below supersede that initial status; each round record describes its checks at delivery time. The user committed round 0 at `1e8327a`; its suggested commit was `docs: redefine single-sheet calculator scope`.

## New round 1 evidence - 2 December 2026

- [Worksheet domain](../test/features/worksheet/domain/worksheet_test.dart): 12 tests for the independent 32,000/16,000/16,000 fixture, grouping/direct items, six-to-five, Completed/reactivation, manual counts, exact satang, negatives, input/relationship/duplicate-ID validation, immutable totals, and sum/product boundaries. Existing [Money tests](../test/core/domain/money_test.dart) still cover parsing, signed range and checked addition/subtraction.
- [Repositories](../test/core/data/repositories_test.dart): real SQLite CRUD/identity/type transitions/optional-field clearing, exact fixture, aggregate overflow rollback, atomic multi-write rollback/retry, and streams exposing only committed batches. [Raw constraints](../test/core/data/schema_constraints_test.dart) cover bad counts/types/amounts, root/child ownership, non-cascading references, singleton marker and product overflow.
- [Handoff](../test/core/data/legacy_categories_test.dart): preserved legacy IDs/Unicode/relationships, empty new financial lists, legacy-only reference isolation, repeated/absent/empty import, injected mid-import failure/marker rollback/retry, populated destination protection, invalid trees, unsupported/corrupt inputs and two background connections.
- [Persistence](../test/core/data/persistence_test.dart): file reopen preserves all worksheet fields/counts/totals and exact 0.10 + 0.20 income/expense sums, version-1 snapshot matches runtime, unknown destination version is not reset, Completed max amount contributes zero, and destination integrity/FK regressions fail safely even with an existing marker. WS-RG15 had a reproducing red result before the readiness guard, followed by final green full-suite evidence.
- [Providers](../test/core/data/database_providers_test.dart): production-directory injection, shared repositories/UnitOfWork/service and isolated containers. Tests use temporary destinations and never read the user's production storage.
- [Category service](../test/features/categories/application/category_service_test.dart), [widget management](../test/features/categories/presentation/category_management_test.dart), [picker](../test/features/categories/presentation/category_picker_test.dart), and [domain rules](../test/features/categories/domain/category_rules_test.dart) were adapted to worksheet storage/Completed references. Existing pending/failure/retry/unsaved/confirmation/large-text assertions remain meaningful under that adapter.
- [Native data flow](../integration_test/database_test.dart) creates the old schema fixture, imports categories only, deletes a worksheet-unused category with old financial references, saves the independent worksheet fixture, verifies rollback/reopen, and compares all legacy rows, SQL schema and version before and after. [Native category UI](../integration_test/categories_test.dart) verifies new worksheet category mutations/Completed protection. [First launch](../integration_test/first_launch_test.dart) still verifies the transitional shell, not WS-AC01.
- WS-AC02-09 and WS-AC11-20 have domain/data or retained-interaction evidence but still lack financial forms/new summary as applicable. WS-AC21/22 have real/native compatibility tests; final startup/retry UX and controlled process-upgrade acceptance remain for later rounds. WS-AC23 has English/THB/category large-text evidence but not the new financial screen. WS-AC01 and WS-AC24 remain planned.
- Removed calendar recurrence/scoped tests with their retired production code rather than skipping them or excluding handwritten files. Retained shell clock/calendar code remains in the coverage denominator. The legacy snapshot/helpers were relocated without content changes, and their history remains at checkpoint 9039096.

| Check | Command/scope | Result | Evidence |
| --- | --- | --- | --- |
| Quality | `dart run tool/verify.dart` on Flutter 3.47.5 / Dart 3.13.4 | passed | Format 57 files unchanged; analyzer no issues; active worksheet and frozen legacy artifact checks passed; 109 tests passed with no skips. |
| Coverage | `tool/coverage_gate.dart` | passed | Handwritten lib 716/716 = 100.00%; domain/application 239/239 = 100.00%; thresholds and generated-only exclusion unchanged. |
| iOS | `dart run tool/verify.dart mobile ios 9DAB1A01-FFBC-4197-A202-79AB1540470A` | passed | Unsigned debug simulator build and all 3 integration tests passed on the existing iPhone 17 / iOS 27.0 Simulator: worksheet handoff/persistence, worksheet-backed category UI, and transitional first-launch shell. Database close/reopen, not process-restart acceptance. |
| Android | `dart run tool/verify.dart mobile android emulator-5554` | passed | Debug APK build and all 3 integration tests passed on the existing sdk_gphone16k_arm64 / Android 17 emulator; this is not physical-device acceptance. |
| Final storage assertion recheck (iOS) | `flutter test --no-pub integration_test/database_test.dart -d 9DAB1A01-FFBC-4197-A202-79AB1540470A` | passed | Repeated the affected native storage flow after adding explicit comparison of legacy SQL schema in addition to all financial rows/version. |
| Final storage assertion recheck (Android) | `flutter test --no-pub integration_test/database_test.dart -d emulator-5554` | passed | The affected storage flow passed again with explicit legacy SQL-schema/row/version preservation assertions after the final fixture update. |
| Documentation, artifacts and Git | IDs, links/tables, snapshot/helper provenance, dependency lock, diff/staging | passed | 8 WS-FR, 24 WS-AC, 15 WS-RG, 103 valid local links, 30 well-formed tables. Frozen legacy artifacts byte-identical to 1e8327a. All dependency versions/hashes unchanged; only sqlite3 runtime classification changed. No staging, PRD, AGENTS, CI, SDK-pin or archive edits. |

WS-AC10 is passed for the delivered worksheet-backed category CRUD/guard behavior: service and raw SQLite checks, widget confirmations/failure/pending states, Completed references, native UI, and persistence. All other worksheet AC remain planned/partial as shown; the new financial forms, three-total summary, full initialization/upgrade UX, and controlled process-restart/physical-device acceptance have not been claimed complete.

New round 1 implementation and required local checks are complete. The 109-test count reflects retirement of obsolete recurrence/scoped tests with their removed code and new worksheet/handoff coverage; no tests were skipped and coverage gates were not weakened. Native full-suite results include three tests per platform, with the final affected storage assertions rechecked separately. Physical Android, complete process-restart/upgrade UI acceptance, and GitHub-hosted CI for this round remain unverified. New round 2 replaces the transitional summary and adds income entry after the user commits/pushes and requests it. Suggested commit: `feat: establish worksheet data and calculations`.


## New round 2 evidence - 2 December 2026

- [Summary/bootstrap](../test/features/summary/presentation/monthly_summary_page_test.dart): empty English/THB worksheet under Thai locale, no calendar controls, independent 32,000/16,000/16,000 fixture and Food 6,000, live negative updates, exact 10,000 minus 12,000 display, 400-day UI-clock advance preserving every stored row/count/total, narrow 320x640 at 2.5x text, initialization failure/retry, and isolated production bootstrap.
- [Snapshot provider](../test/features/worksheet/application/worksheet_provider_test.dart): immutable list/summary snapshots; committed income/expense/category batch refreshes together; rolled-back writes never appear; explicit read-error retry succeeds without a write. Service snapshots read all source lists in one transaction.
- [Income validation](../test/features/income/domain/income_validation_test.dart) and [income flow](../test/features/income/presentation/income_flow_test.dart): full salary/extra add/edit/delete and totals, Unicode notes, zero and exact 0.10 + 0.20, required/malformed/overprecise/out-of-range input, aggregate overflow rollback and retry, failed save/delete retaining input/rows/totals without false success, stale edited/deleted IDs, loading/error retry, duplicate form/save/delete guards, pending-back protection, clean/immediately dirty back, keep/discard/delete-cancel intent, and large-text interaction.
- WS-RG16 was reproduced before the fix: the edited notes remained unchanged because the prior success SnackBar obscured Save on the next form. Removing queued/current messages before pushing the form makes the same test persist the changed notes at 2.5x. The test asserts saved data, not only absence of render errors.
- [Native income](../integration_test/income_test.dart): Salary 30,000 + Extra 2,000, edit to 31,000, cancel and confirm delete, explicit zero and exact satang, Unicode notes, rebuilt totals and byte-equivalent row snapshots after database close/reopen. [First launch](../integration_test/first_launch_test.dart) now checks the new empty worksheet. Existing native category and storage/handoff flows run in the same suite. All data uses isolated temporary directories.
- Removed unused clock/date/month/calendar-label production files with their obsolete tests. No schema, generated artifact, snapshot, dependency, SDK-pin, CI, PRD, AGENTS, archive, or staged changes in this round. Normal bootstrap still selects production storage; tests inject their isolated database.

Round 2 verification results are recorded below. Expense entry/type/count/category interaction and Completed layouts remain round 3. Controlled OS process restart/upgrade/date-change acceptance, physical Android, and remote CI remain unverified; a database close/reopen or UI fake-clock advance does not claim those results.


| Check | Command/scope | Result | Evidence |
| --- | --- | --- | --- |
| Quality | `dart run tool/verify.dart` on Flutter 3.47.5 / Dart 3.13.4 | passed | Format 58 files unchanged; analyzer no issues; active worksheet and frozen legacy schema/helper checks consistent; all 114 tests passed, no skips. |
| Coverage | `tool/coverage_gate.dart` | passed | All handwritten lib 859/860 = 99.88%; domain/application 194/194 = 100.00%. Floors and generated-only exclusions unchanged. |
| iOS | `dart run tool/verify.dart mobile ios 9DAB1A01-FFBC-4197-A202-79AB1540470A` | passed | Unsigned debug simulator build and all 4 integration tests passed on the existing iPhone 17 / iOS 27.0 Simulator: categories, empty worksheet, storage/handoff, and income CRUD/reopen. |
| Android | `dart run tool/verify.dart mobile android emulator-5554` | passed after assertion synchronization | Initial run: build and 3 flows passed, but the income test read the previous total immediately after deletion. A bounded condition-based frame wait now observes the committed snapshot and a separate assertion confirms the deleted SQLite ID is absent. Final debug build and all 4 integration tests passed on sdk_gphone16k_arm64 / Android 17 emulator. No production change was needed for this test race. |
| Final affected iOS flow | `flutter test --no-pub integration_test/income_test.dart -d 9DAB1A01-FFBC-4197-A202-79AB1540470A` | passed | Native income passed again after adding the committed-snapshot wait and deleted-ID assertion. |
| Documentation/artifacts/Git | IDs, local links, tables, preserved artifacts, whitespace/staging | passed | 8 WS-FR, 24 WS-AC, 16 WS-RG; 126 local links and 31 tables checked. All schema/generated/legacy artifacts, dependencies, SDK pin, CI, PRD, AGENTS, archive, and tooling unchanged from 0178ea4. No staging; `git diff --check` clean. |

WS-AC02, WS-AC13, and WS-AC14 now pass with actual income/summary evidence; WS-AC10 remains passed. WS-AC01 is partial because the expense add action arrives with round 3. WS-FR01/02/06/08 have additional UI/native evidence; feature statuses remain partial where shared expense or process-relaunch acceptance is outstanding. These results do not claim physical Android, a signed iOS device build, controlled OS process restart/upgrade/date changes, or a remote CI run.


New round 2 implementation and required checks are complete. The final suite has 114 tests after retiring unused calendar tests together with their production files and adding income/snapshot/summary coverage; no tests were skipped or coverage rules weakened. Native full suites passed 4 flows per platform, with the final affected income assertions rechecked on iOS. The user owns staging/commit/push. Suggested commit: `feat: add worksheet summary and income entry`. New round 3 adds Regular/Installment expense UI after the user pushes and requests it.
