# Single-Sheet Monthly Calculator PRD

Status: Product decisions confirmed; new round 0 documents the scope, implementation follows in rounds 1-4.

Date: 2 December 2026

Project: `monthly_payment` (Monthly Payment)

Platforms: Flutter for Android and iOS. Physical Android acceptance and iOS build/core-flow verification are required before claiming both platforms are ready.

This PRD supersedes the [calendar-based monthly planner](archive/monthly-planner/README.md). Requirements use the `WS-` prefix to distinguish the worksheet from the archived planner. Historical test passes do not establish acceptance of this scope.

## Purpose

Provide one persistent worksheet for calculating a typical month's income, expenses, and remaining balance. Users change the same worksheet whenever their numbers change. It is independent of the calendar: opening it on another day, month, or year leaves all saved values unchanged.

The interface is English, currency is Thai baht (THB), and all core use is offline with on-device storage. User-entered Unicode names and notes, including Thai and emoji, remain unchanged. There are no accounts or sign-in.

## Confirmed product decisions

1. One editable worksheet, with no calendar period, month/year selector, separate monthly history, or automatic rollover/reset.
2. Exactly three headline totals: **Income**, **Expenses**, and **Balance**.
3. Multiple named income items, added together automatically.
4. Each expense has one amount and a type: **Regular** or **Installment**. There is no separate estimate/actual amount.
5. Expenses require a main category; a matching subcategory is optional. Categories have at most two levels, and each may contain multiple expense items.
6. Category totals are computed from items. Users do not edit category-header amounts.
7. Installments store an amount per month and a manually edited count of months remaining. The app never decreases the count automatically.
8. Show the remaining installment amount beside each installment, for example `THB 2,000.00 × 6 months = THB 12,000.00`.
9. At zero months remaining, retain the installment with **Completed** text and exclude its monthly amount from Expenses and category totals. Increasing the count above zero reactivates its contribution.
10. Use one main screen. Add/edit through short forms; committed changes immediately update totals.
11. There is no clear-all or reset-all action in this MVP. Users edit or delete individual items.
12. Carry existing main/subcategories into the new worksheet. Start its income/expense lists empty and preserve all old monthly-planner data without automatically combining it into the worksheet.

## Features

| ID | Feature | Required behavior |
| --- | --- | --- |
| WS-FR01 | Persistent worksheet and summary | One calendar-independent worksheet; Income, Expenses, Balance; no automatic reset. |
| WS-FR02 | Income items | Create, read, edit, and delete multiple named amounts; compute total income. |
| WS-FR03 | Expense items | Create, read, edit, and delete Regular/Installment items with one amount and category selection. |
| WS-FR04 | Two-level grouping | Main categories, optional subcategories, computed totals, and safe category management. |
| WS-FR05 | Manual installments | Months remaining, informational remaining amount, Completed at zero, and manual reactivation. |
| WS-FR06 | Exact money and validation | Integer-satang arithmetic, explicit zero, valid amounts/counts/relationships, and overflow protection. |
| WS-FR07 | Local persistence and legacy handoff | Offline durable writes, imported categories, empty new financial lists, preserved legacy data, safe retries/upgrades. |
| WS-FR08 | Usability and platform acceptance | English/THB, accessible forms and statuses, failure/empty/pending states, and Android/iOS verification. |

## Data entered by users

### Income

Each item has a stable ID, required name, required amount, and optional notes. Income has no category, month, date, recurring flag, or received/paid status. Salary and extra income are ordinary items and remain until explicitly edited or deleted.

### Expenses

Each item has a stable ID, required name, required amount, required type, required main category, optional matching subcategory, and optional notes. Amount means its contribution to one month's expenses when eligible.

- **Regular:** contributes its amount. It has no months-remaining value.
- **Installment:** also requires a non-negative integer count of months remaining. Its amount means the monthly installment, not the whole remaining commitment.

Types classify items; they do not generate future occurrences or schedules. Changing Regular to Installment requires a valid count. Changing Installment to Regular removes installment-only state and counts the amount as Regular, including when it was previously Completed.

### Categories

Reuse the two-level category behavior: create/rename main categories and subcategories; a child belongs to one existing main category and cannot have children. An expense may belong directly to a main category. Changing the chosen main category clears an incompatible subcategory.

Duplicate names are permitted, and renaming preserves identity and financial values. Reparenting categories is outside this MVP. Block deleting a category referenced by worksheet children or expenses, including Completed installments. Do not cascade-delete financial records. Unused categories can be deleted after confirmation.

## Calculation rules

For each expense:

```text
contribution(Regular) = amount
contribution(Installment with monthsRemaining > 0) = amount
contribution(Installment with monthsRemaining = 0) = 0

Income = sum(income item amounts)
Expenses = sum(expense contributions)
Balance = Income - Expenses
Installment remaining amount = monthly amount * months remaining
```

The informational remaining amount is not added to Expenses. No fourth headline total is required. A negative Balance is valid and displayed as its actual negative value; never clamp it to zero.

Subcategory totals sum eligible items in that subcategory. Main-category totals sum direct items plus their subcategory items. The global Expenses total counts each expense once and agrees with the sum of main-category totals. Completed installments remain visible but contribute zero at every aggregation level.

### Acceptance fixture

All amounts are THB. This is a test fixture, never automatically seeded into a user's installation.

| Income item | Amount |
| --- | ---: |
| Salary | 30,000.00 |
| Extra income | 2,000.00 |
| **Income** | **32,000.00** |

| Expense | Type | Main category | Subcategory | Amount per month | Months left | Contribution |
| --- | --- | --- | --- | ---: | ---: | ---: |
| Rent | Regular | Housing | — | 8,000.00 | — | 8,000.00 |
| General food | Regular | Food | General | 4,000.00 | — | 4,000.00 |
| Large meals | Regular | Food | Large meals | 2,000.00 | — | 2,000.00 |
| Phone | Installment | Installments | — | 2,000.00 | 6 | 2,000.00 |
| Finished item | Installment | Installments | — | 1,000.00 | 0 | 0.00 |

Expected: Income **32,000.00**, Expenses **16,000.00**, Balance **16,000.00**, Food **6,000.00**. Phone remaining amount is **12,000.00**; Finished item is Completed with remaining amount zero.

- Change Phone from six months to five: remaining amount becomes **10,000.00**; all three headline totals stay unchanged.
- Change Phone to zero months: Expenses becomes **14,000.00**, Balance **18,000.00**, and Phone remains visible as Completed.
- Change Phone back to three months: Expenses returns to **16,000.00**, Balance **16,000.00**, and its remaining amount is **6,000.00**.
- Independently add a direct Food expense of **500.00** to the initial fixture: Food becomes **6,500.00**, Expenses **16,500.00**, Balance **15,500.00**.

## Validation and exactness

- Store amounts as signed 64-bit integer satang and perform no floating-point money arithmetic. Entered income/expense amounts are non-negative; derived Balance may be negative.
- Required money input accepts ungrouped decimal numbers with at most two decimal places. Trim surrounding whitespace; reject blank, negative, malformed, exponent, comma-grouped, and overprecise input. Explicit zero is valid and distinct from missing input.
- Installment counts are required non-negative integers; zero is valid. Reject blank, negative, fractional, malformed, and out-of-range counts. Regular items store no count.
- Check sum, subtraction, and multiplication ranges. Reject an operation that cannot be represented; do not wrap, truncate, partially save, or display a false result. In particular, a valid monthly amount times an excessive count can overflow the remaining amount.
- Names are required after trimming. Category IDs and parent-child relationships must still be valid when saving.
- Show English validation errors beside the relevant fields and retain entered values on failure.
- Display explicit `THB` amounts with two decimals, including negatives. The English locale must not change currency to USD or alter user-entered names.

## Screen and interaction contract

The main screen shows the three totals, an income section, and expenses grouped under expandable main/subcategories. Items show their name and amount; expenses show type. Installments also show months remaining, their remaining amount, and Completed text when applicable. No month/year label, date picker, history navigation, payment button, due/overdue marker, or automatic-progress action is needed.

Short add/edit forms collect the fields appropriate to the item type. Changing type reveals or removes the installment count requirement. A successful save refreshes summaries and affected category totals immediately. Calculations do not require a separate Calculate button.

Use confirmed individual deletion, cancellation that leaves data untouched, and an unsaved-change guard. Keep a clean form easy to leave. While saving, prevent duplicate submissions and show pending state. Show success only after durable persistence; on failure keep the form and explain how to retry. Initial and empty states show zero totals and clear add actions without sample financial data.

Support a narrow mobile viewport and system text scaling, including 2.5x text. Status must be understandable in text and not depend on color alone. English controls must remain usable with long Unicode names.

## Storage, handoff, and existing data

Use one logical worksheet with identity independent of time. Preserve saved names, notes, amounts, type, months remaining, and category relationships across app/process restarts and offline operation. Store source items rather than independently editable summary totals.

The existing calendar-based database is legacy data. On moving to the calculator:

1. Preserve that data and its relationships; never silently reset, recreate, or delete the legacy database.
2. Bring its main categories and subcategories into the worksheet intact, retaining their relationships and names.
3. Start worksheet income and expenses empty. Do not select a legacy month or merge rows from multiple months automatically.
4. Make handoff atomic and retry-safe. Reopening must neither duplicate categories nor overwrite an existing worksheet or user edits.
5. Handle absent/empty legacy storage as a normal fresh installation. On unsupported/corrupt storage or a failed handoff, give a recoverable failure and preserve both old and newly saved data.

This preserves legacy data on the device; it does not add an in-app backup, restore, archive browser, or export feature. The technical plan defines the data-preserving storage transition and its tests before implementation. No user's production financial data may be used as a test fixture.

## Out of scope

- Calendar month/year selection or labels, monthly history, forecasts, and rollover/reset on date changes.
- Recurring generation, effective template revisions, scoped edits, stop/shorten schedules, and automatic installment progression.
- Estimate versus actual amounts, paid/unpaid tracking, payment dates, due dates, overdue bills, and payment ledgers.
- Automatic carry-forward, multiple worksheets, scenario copies, aggregate outstanding-debt headline totals, or a separate manual-progress action.
- Clear-all/reset-all, accounts, cloud sync, notifications, backend services, bank integrations, and app-managed import/export/backup/restore.
- Interest/principal calculations, partial payments, refunds, multiple interface languages, and multiple currencies.

The legacy category handoff described above is a one-time upgrade compatibility requirement, not a general-purpose import feature.

## Acceptance criteria

All monetary examples are THB. New IDs must remain distinct from archived planner criteria.

| ID | Action/condition | Required result |
| --- | --- | --- |
| WS-AC01 | Fresh install, no legacy data | One empty worksheet, three zero totals, English add actions, no samples or calendar controls. |
| WS-AC02 | Add Salary 30,000 and Extra income 2,000, then edit/delete an income | Income initially 32,000; each committed edit/delete immediately recalculates Income and Balance without generating other items. |
| WS-AC03 | Add/edit/delete a Regular expense | Count its single amount once, require no remaining-months value, and refresh affected category/global totals after save. |
| WS-AC04 | Add Phone installment 2,000 with six months left | Expenses contribution is 2,000 and remaining amount is 12,000; Balance subtracts only the monthly contribution. |
| WS-AC05 | Set an installment to zero months | Retain the item as Completed, remaining amount zero, and contribution zero in both Expenses and category totals. |
| WS-AC06 | Change Completed from zero to three months | Reactivate the monthly contribution and show three times its amount as remaining; retain the item's identity. |
| WS-AC07 | Change Phone from six to five months | Remaining amount changes from 12,000 to 10,000 while Income, Expenses, and Balance stay unchanged. |
| WS-AC08 | Enter the acceptance fixture | Income 32,000, Expenses 16,000, Balance 16,000, Food 6,000; no header/subcategory double counting or Completed contribution. |
| WS-AC09 | Add an expense directly to a main category | Save without a child; a direct Food amount of 500 changes initial Food to 6,500 and Expenses to 16,500. |
| WS-AC10 | Rename categories, cancel deletion, delete unused, or delete referenced categories | Rename preserves financial values; cancellation preserves data; unused deletion succeeds; children/expense references, including Completed items, prevent deletion without cascading data loss. |
| WS-AC11 | Switch Regular/Installment, including Completed to Regular | Require a valid count for Installment; clear installment-only state for Regular and recompute its contribution correctly. |
| WS-AC12 | Edit expense amount/category or delete it | Update old/new category totals and global Expenses/Balance together; count each item once; confirmed deletion affects only that item. |
| WS-AC13 | Income 10,000, Expenses 12,000 | Display Balance as `THB −2,000.00` without clamping to zero. |
| WS-AC14 | Parse/save/reopen/sum/display 0.10 and 0.20 | Exact 0.30 with two decimals and explicit THB, without floating-point artifacts. |
| WS-AC15 | Enter blank/negative/overprecise/malformed money, or cause sum/product overflow | Block the invalid save, identify the field/reason, retain input, and leave persisted data unchanged. |
| WS-AC16 | Enter invalid installment counts or explicit zero | Reject missing, negative, fractional, malformed, or overflowing counts; accept zero as Completed; never store a count on Regular items. |
| WS-AC17 | Blank name, stale category, mismatched child, or changed main-category selection | Validate at save time, show field errors, and clear/reject incompatible child selection. Preserve valid Unicode names/notes. |
| WS-AC18 | Save all supported item kinds, close/relaunch while offline | Preserve every saved field and relationship; rebuild correct totals from stored items without sign-in. |
| WS-AC19 | Open the same worksheet on another day/month/year | Data, counts, Completed state, and totals remain unchanged; no date selection or automatic progress/reset occurs. |
| WS-AC20 | Save fails/pends, submit twice, cancel deletion, or leave an unsaved form | Atomic data, retained input, visible pending/errors, no duplicate records/false success, confirmation before losing edits or deleting items. |
| WS-AC21 | Upgrade an existing planner installation | Copy categories/relationships, start worksheet financial lists empty, preserve legacy financial data/schema, and exclude legacy references from worksheet-only deletion decisions. |
| WS-AC22 | Repeat/interrupt handoff, or encounter absent/unsupported/corrupt storage | No duplicate or partially imported categories, no overwrite of existing worksheet edits, safe retry, normal fresh start when absent, and recoverable failure without wiping data. |
| WS-AC23 | Thai device locale, long Unicode names, narrow screen and 2.5x text | English UI, explicit THB with two decimals, usable forms/summary, visible Completed text, and no overflow or loss of user text. |
| WS-AC24 | Complete income/expense/category/installment flows on Android/iOS | Native build/core flows pass, including offline controlled process restart without reinstall/clearing state; record physical Android evidence before declaring dual-platform readiness. |

## Delivery and quality

Follow the [implementation plan](IMPLEMENTATION_PLAN.md) and [test matrix](TEST_MATRIX.md). There are five new rounds, numbered 0-4, distinct from the archived planner rounds. Every feature and bug fix includes meaningful tests in its delivery round; final acceptance supplements those tests.

Keep the existing local/CI verification entry point and coverage floors: at least 95% for domain/application and monetary rules and 85% for all handwritten production Dart. Generated exclusions and missing-file enforcement remain strict. Test success, invalid inputs, boundaries, failures, persistence, and key calculation invariants explicitly; coverage alone does not establish correctness.

The user owns staging, commits, and pushes. Deliver one round at a time, report actual evidence and remaining acceptance work, then stop for the user's next instruction.
