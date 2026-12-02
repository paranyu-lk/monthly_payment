# Worksheet Feature and Acceptance Test Matrix

Date: 2 December 2026

Requirements: [PRD](PRD.md). Delivery ownership: [implementation plan](IMPLEMENTATION_PLAN.md). Historical evidence: [monthly-planner archive](archive/monthly-planner/README.md).

## Status and evidence rules

New round 0 changes documentation only. Every worksheet product requirement/acceptance criterion below is **planned**: implementation and its tests are still pending. Existing Money/category/tool tests are useful foundations but have not established complete worksheet acceptance. The archived 162-test and native results describe checkpoint `9039096`, not a new worksheet run.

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
| WS-FR01 | One persistent date-independent worksheet; three totals | WS-AC01, WS-AC08, WS-AC13, WS-AC18, WS-AC19 | 1, 2, 3 -> 4 | U/R/P/W/I/D | planned |
| WS-FR02 | Multiple income item CRUD and automatic totals | WS-AC02, WS-AC14, WS-AC15, WS-AC17, WS-AC18, WS-AC20 | 1, 2 -> 4 | U/R/P/W/I | planned |
| WS-FR03 | Regular/Installment expense CRUD and type transitions | WS-AC03, WS-AC04, WS-AC11, WS-AC12, WS-AC15-18, WS-AC20 | 1, 3 -> 4 | U/R/P/W/I | planned |
| WS-FR04 | Two-level categories, guarded CRUD, exact-once grouping | WS-AC08-10, WS-AC12, WS-AC17, WS-AC21 | 1, 2, 3 -> 4 | U/R/P/W/I | planned |
| WS-FR05 | Manual remaining months, outstanding amount, Completed/reactivation | WS-AC04-07, WS-AC11, WS-AC16, WS-AC19 | 1, 3 -> 4 | U/R/P/W/I | planned |
| WS-FR06 | Exact satang, zero/range/field/relationship validation | WS-AC13-17, WS-AC20 | 1, 2, 3 -> 4 | U/R/P/W/I | planned |
| WS-FR07 | Offline durable data and non-destructive category handoff | WS-AC18-22, WS-AC24 | 1, 2, 3 -> 4 | R/P/W/I/D | planned |
| WS-FR08 | English/THB, usable forms/states, accessibility, platform readiness | WS-AC01, WS-AC20, WS-AC23, WS-AC24 | 2, 3 -> 4 | W/I/D | planned |

## Acceptance ownership

Read the complete assertion in the PRD; these summaries do not reduce it. New financial paths belong to the planned worksheet/income/expense areas, with core Money/category/handoff tests as appropriate.

| Acceptance | Assertions to implement and verify | Planned owner / levels | Implement -> complete | Status |
| --- | --- | --- | --- | --- |
| WS-AC01 | Fresh empty worksheet, three zeros/add actions, no samples/calendar UI | summary/bootstrap; W/I | 2 -> 4 | planned |
| WS-AC02 | Salary 30,000 + Extra 2,000 = 32,000; edit/delete refresh Income/Balance without recurrence | income + summary; U/R/P/W/I | 1, 2 -> 4 | planned |
| WS-AC03 | Regular amount counted once, no remaining count, CRUD updates totals | expenses/calculations; U/R/P/W/I | 1, 3 -> 4 | planned |
| WS-AC04 | Phone 2,000 x 6 shows 12,000 remaining and contributes only 2,000 | installment/calculations; U/R/W/I | 1, 3 -> 4 | planned |
| WS-AC05 | Zero months retains Completed row, remaining/contribution zero at every level | installment/group totals; U/R/P/W/I | 1, 3 -> 4 | planned |
| WS-AC06 | Zero to three reactivates same ID, contributes monthly amount, remaining 6,000 | installment edit/reopen; U/R/W/I | 1, 3 -> 4 | planned |
| WS-AC07 | Six to five changes remaining 12,000 to 10,000, headline totals unchanged | installment/calculations; U/R/W/I | 1, 3 -> 4 | planned |
| WS-AC08 | Independent full fixture: Income 32,000, Expenses/Balance 16,000, Food 6,000; Completed excluded, no double count | summary/grouping; U/R/P/W/I | 1, 3 -> 4 | planned |
| WS-AC09 | Optional child and direct Food 500 -> Food 6,500, Expenses 16,500 | category selection/grouping; U/R/W/I | 1, 3 -> 4 | planned |
| WS-AC10 | Rename keeps values; delete cancel/unused succeed; children/expenses/Completed references block cascade | categories/new repository + UI; R/P/W/I | 1, 2, 3 -> 4 | planned |
| WS-AC11 | Regular -> Installment requires count; reverse clears metadata, including Completed -> active Regular | expense type transitions; U/R/W/I | 1, 3 -> 4 | planned |
| WS-AC12 | Expense amount/category edit and individual delete update old/new grouping and global totals atomically | expenses + summary; U/R/P/W/I | 1, 3 -> 4 | planned |
| WS-AC13 | Income 10,000 minus Expenses 12,000 displays actual negative THB 2,000 | Money/summary; U/W/I | 1, 2, 3 -> 4 | planned |
| WS-AC14 | 0.10 + 0.20 exact through parse/save/reopen/sum/display | Money/storage/UI; U/R/W/I | 1, 2, 3 -> 4 | planned |
| WS-AC15 | Reject blank/negative/malformed/overprecise amounts and sum/product overflow; retain input/data | validation/services/forms; U/R/P/W/I | 1, 2, 3 -> 4 | planned |
| WS-AC16 | Count required integer >=0 only on Installment; reject invalid/range input; accept zero | installment validation/forms/constraints; U/R/W/I | 1, 3 -> 4 | planned |
| WS-AC17 | Required names/main category, matching optional child, stale selection checks, Unicode notes | categories/item validation/forms; U/R/P/W/I | 1, 2, 3 -> 4 | planned |
| WS-AC18 | Every saved field/relationship and rebuilt totals survive offline close/process relaunch | source persistence/full flows; R/P/W/I/D | 1, 2, 3 -> 4 | planned |
| WS-AC19 | Date/month/year changes do not change stored worksheet/counts/totals or introduce calendar UI | worksheet identity/bootstrap/reopen; U/R/W/I | 1, 2, 3 -> 4 | planned |
| WS-AC20 | Pending/failure/duplicate submission, no false success, deletion cancel, unsaved back, atomic retry | services/forms/transactions; R/P/W/I | 1, 2, 3 -> 4 | planned |
| WS-AC21 | Preserve legacy data, copy categories/relationships, new financial lists empty; legacy refs isolated | legacy handoff/category repositories; R/I | 1 -> 4 | planned |
| WS-AC22 | Absent/empty/repeated/interrupted/unsupported/corrupt handoff, no duplicates or overwritten edits, safe failure/retry | initialization/handoff/schema; R/P/I | 1 -> 4 | planned |
| WS-AC23 | English on Thai device, THB decimals, long Unicode, narrow 320x640/2.5x text, Completed text | summary/forms/categories/a11y; W/I/D | 2, 3 -> 4 | planned |
| WS-AC24 | Complete native flows, offline process restart without reinstall/clearing proof data, Android physical + iOS build/core flows | mobile acceptance; I/D | feature rounds -> 4 | planned |

## Cross-feature regressions

These are additional scenarios, not replacements for acceptance. Add more stable identifiers when defects are found; record reproducing failure before the fix and the final passing evidence.

| Regression | Scenario and required result | Levels | Owner rounds | Status |
| --- | --- | --- | --- | --- |
| WS-RG01 | Same worksheet survives local date/month/year/timezone changes; no count decrement/reset/generation | U/R/W/I | 1-4 | planned |
| WS-RG02 | Completed excluded from direct/subcategory/main/global totals while still visible and persistent | U/R/P/W/I | 1, 3, 4 | planned |
| WS-RG03 | Reactivation and type switches clear incompatible state and retain identity without duplicate items | U/R/W/I | 1, 3, 4 | planned |
| WS-RG04 | Sum of main-category contributions equals Expenses; mixed direct/child items counted once | U/R/P/W/I | 1, 3, 4 | planned |
| WS-RG05 | Explicit zero differs from blank; negative Balance allowed; entered amounts stay non-negative | U/R/W/I | 1-4 | planned |
| WS-RG06 | Boundary satang/count input, sum/subtraction/product overflow never wraps/truncates/partially saves | U/R/P/W/I | 1-4 | planned |
| WS-RG07 | Main-category change clears incompatible child; stale IDs/wrong parent rejected at commit | U/R/P/W/I | 1, 3, 4 | planned |
| WS-RG08 | Pending duplicate submit, failed save/delete, retry and committed summary refresh preserve consistency | R/P/W/I | 1-4 | planned |
| WS-RG09 | Clean/immediately dirty back navigation, keep editing/discard, delete cancellation preserve intended data | W/I | 2-4 | planned |
| WS-RG10 | Handoff repeated/interrupted after partial category work is atomic/idempotent and never overwrites existing edits | R/P/I | 1, 4 | planned |
| WS-RG11 | Legacy financial rows/schema remain intact and never enter worksheet totals or its category deletion guards | R/I | 1, 3, 4 | planned |
| WS-RG12 | Referenced/completed categories reject deletion; unused delete and rename retain all financial values/IDs | R/P/W/I | 1-4 | planned |
| WS-RG13 | English UI, THB code/decimals, Unicode names and Completed text remain usable at large text | W/I/D | 2-4 | planned |
| WS-RG14 | Fresh containers/databases/fixtures isolated; coverage includes missing/untested handwritten files and preserves thresholds | U/R/P/W | every code round | planned |
| WS-RG15 | Unsupported/corrupt legacy/destination storage fails safely without resetting data; retry gives truthful state | R/P/W/I | 1, 4 | planned |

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

## Quality and evidence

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

New round 0 is complete. New rounds 1-4 are still planned; the app, code and stored data remain at the checkpoint implementation. The user stages/commits/pushes this round and requests new round 1 when ready. Suggested commit: `docs: redefine single-sheet calculator scope`.
