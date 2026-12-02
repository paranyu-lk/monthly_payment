> Historical monthly-planner scope, archived from checkpoint `9039096` on 2 December 2026. Superseded by the [single-sheet PRD](../../PRD.md). Test results below describe the old scope only.

# Monthly Payment Planner PRD

Status: Confirmed MVP scope, ready for implementation planning

Created: 1 December 2026

Updated: 2 December 2026 — English is the primary product language; currency remains THB

Project: `monthly_payment`

Platforms: Flutter for Android and iOS, with Android as the primary acceptance device

The app helps an individual plan how much money to prepare each month and how much planned income remains after all obligations. Users enter salary, recurring bills, estimated expenses, and installments, organize them into main categories and subcategories, and track paid and unpaid items.

The MVP uses an English interface and Thai baht (THB). It stores data on the device and works offline, without accounts, synchronization, notifications, or an app-managed backup system. User-entered names and notes support Unicode, including Thai. Changing the interface language must preserve existing data and financial behavior.

## Problem and goals

Monthly obligations include fixed amounts, bills whose actual amounts are not yet known, and installments with an end date. Manually combining them makes future obligations difficult to see, particularly when amounts change or installments finish.

The app must let users:

- View the current month and the next 12 months.
- See income, total obligations, paid, unpaid, and planned balance on one screen.
- Distinguish estimates from actual amounts to understand the certainty of a plan.
- View main-category totals and expand subcategories without entering totals twice.
- Edit recurring items for one month or from a selected month onward while preserving history.
- Continue after closing the app with saved data intact.

Planned balance uses only the income and obligations entered by the user. The app does not connect to bank balances or track every purchase.

## Users and main scenarios

The primary user is the app owner planning personal finances, mainly on Android, with mobile data entry and no sign-in.

| Scenario | Required outcome |
| --- | --- |
| Before a new month | See planned income, all obligations, and planned balance. |
| Electricity bill not yet issued | Use an estimate and display an estimate label. |
| Actual bill arrives | Change that month's amount while retaining other months' estimates. |
| Rent has been paid | Record the amount and payment date; paid increases and unpaid decreases. |
| Review total food costs | Combine general food and large meals under Food. |
| Paying installments | Show each scheduled month through the last installment, with no new obligations afterward. |
| A previous month's bill remains unpaid | Show it separately from the selected month's obligations and provide access to the original item. |

## MVP scope

All features below are required for first-release acceptance.

| ID | Feature | Scope |
| --- | --- | --- |
| FR01 | Monthly summary | Calendar month, income, total obligations, paid, unpaid, and planned balance. |
| FR02 | Income | Recurring salary, one-off extra income, and monthly amount overrides. |
| FR03 | Categories | Create and rename main categories and subcategories, limited to two levels. |
| FR04 | Obligations | Fixed amounts, variable amounts, installments, and one-off items. |
| FR05 | Estimates and actual amounts | Set estimates and confirm actual amounts for individual months, with separate labels. |
| FR06 | Payments | One full settlement per item; confirm actual amount and date, then edit or undo it. |
| FR07 | Recurring items | Monthly templates, edits for one month or from a selected month onward, and stopping. |
| FR08 | Forecast | Current month, next 12 months, and historical months with data. |
| FR09 | Due dates and overdue bills | Optional due dates, short-month handling, and bills overdue across months. |
| FR10 | Local data | Durable offline storage without an account. |

### Out of scope for the first release

- Recording every meal or purchase; food uses monthly totals.
- Partial payments, refunds, or interest and outstanding-principal calculations.
- Annual, weekly, or every-N-month automatic schedules.
- Due-date notifications or notification permission requests.
- Export, import, backup, or restore through the app.
- Accounts, multi-device synchronization, family sharing, or a backend.
- Bank connections, SMS reading, bill scanning, or automatic transaction retrieval.
- Multiple interface languages or multiple currencies. The MVP interface is English and its currency is THB.

Data belongs to the installation. Uninstalling, clearing app data, or changing devices can lose data because the MVP has no backup or transfer system.

## Income and obligation structure

### Income

Users set recurring salary and a start month. The amount continues in later months until changed or stopped. Users can override one month's amount, change it from a selected month onward, and add one-off extra income to a selected month.

Each income item has a name, amount, and income month. An optional received date must fall within that month. The MVP plans with entered income amounts and does not add a separate received-payment tracking status.

### Main categories and subcategories

Users create their own categories. Every obligation requires a main category; a subcategory is optional. Each subcategory belongs to exactly one main category, and a third level is not allowed.

| Main category | Subcategory | Monthly item amount |
| --- | --- | ---: |
| Food | General food | THB 4,000.00 |
| Food | Large meals | THB 2,000.00 |
| **Food total** | | **THB 6,000.00** |

A main-category total includes both items directly under it and items in its subcategories. Monthly calculations count each item once; they must not add a main-category total again on top of its subcategories.

Categories are grouping structures. Users enter money on obligation items, such as January general food for THB 4,000, rather than editing a category header total. Multiple items may belong to the same subcategory.

Renaming a category does not change money or payment status. A category with subcategories or financial references cannot be deleted until those references are resolved. Category deletion must never cascade into deleting financial records.

### Obligation types

| Type | Required information | Behavior |
| --- | --- | --- |
| Fixed | Name, amount, category, start month, and optional due day | Repeat the same amount each month until changed or stopped. |
| Variable | Name, estimate, category, start month, and optional due day | Use the estimate until an actual amount is entered for that month. |
| Installment | Name, amount per installment, remaining count, next installment month, category, and optional due day | Generate one item per month for the remaining count, then stop. |
| One-off | Name, amount or estimate, category, item month, and optional due date | Occur only in the selected month. |

One-off is a frequency option for fixed and variable obligations. Installments follow their monthly installment schedule.

All types allow an optional subcategory and notes. Due dates are optional, but an item month is always required for calculations.

### Estimates and actual amounts

A variable obligation requires a user-entered estimate before it can enter the plan. For example, electricity estimated at THB 1,500 can be confirmed as THB 1,720 for January only. February continues to use THB 1,500 unless the recurring template is explicitly changed.

Amount labels and payment status are independent. An actual amount can still be unpaid, and a paid item must always have an actual amount. Fixed amounts and installments use their configured amount without an estimate label.

### Installments

The remaining count includes the next installment's start month. The amount per installment already includes any interest or fees known to the user; the app does not calculate installments from an interest rate.

Example: THB 2,000 per month, six remaining installments, starting January 2027 produces January through June 2027, totaling THB 12,000, with no new item from July onward. Reopening a plan or restarting the app must not duplicate installments.

Missing a payment does not shift later installments or automatically extend the count. An overdue installment remains in its original month even after the schedule ends.

## Monthly calculation rules

### Summary amounts

Determine the amount used for each obligation in this order:

1. Paid items use the actual amount confirmed when paying.
2. Unpaid items with an actual amount use that actual amount.
3. Other unpaid items use the fixed amount, installment amount, or estimate for their type.

| Display label | Formula |
| --- | --- |
| Income | Salary plus extra income belonging to the selected month. |
| Total obligations | Sum of the amounts used for all obligations in the selected month. |
| Paid | Sum of confirmed actual amounts for paid items in the selected month. |
| Unpaid | Sum of the amounts used for unpaid items in the selected month. |
| Planned balance | Income − total obligations. |

Always preserve `total obligations = paid + unpaid`. Estimated items must have an estimate label, and the summary must indicate whether estimates remain.

When obligations exceed income, display the actual negative planned balance with an English message explaining that obligations exceed income. Never clamp it to zero. With no income entered, show zero income and a prompt to add income while still showing entered obligations.

### Acceptance calculation fixture

January 2027 has salary of THB 30,000 and extra income of THB 2,000. All amounts in the following table are THB.

| Item | Main category | Initial amount | Initial status |
| --- | --- | ---: | --- |
| Rent | Housing | 8,000.00 | Unpaid |
| Electricity | Housing | 1,500.00 | Estimated and unpaid |
| General food | Food | 4,000.00 | Estimated and unpaid |
| Large meals | Food | 2,000.00 | Estimated and unpaid |
| Product installment | Installments | 2,000.00 | Unpaid |
| **Total** | | **17,500.00** | |

Initially: income THB 32,000, total obligations THB 17,500, paid THB 0, unpaid THB 17,500, and planned balance THB 14,500. Food totals THB 6,000.

After confirming electricity at THB 1,720, total obligations become THB 17,720 and planned balance becomes THB 14,280. Paying rent and electricity gives paid THB 9,720 and unpaid THB 8,000; total obligations remain THB 17,720.

The following month does not automatically inherit the extra THB 2,000 income or the THB 14,280 planned balance. Electricity still uses its THB 1,500 estimate unless the recurring template changes.

### Months and due dates

- Use calendar months, from the first to the last day, rather than salary cycles.
- An item belongs to its selected month. Any due date must fall within that month.
- For a recurring due day of 29, 30, or 31 that does not exist in a month, use that month's last day while retaining the original scheduled day. Day 31 becomes 28 February 2027 and returns to 31 March 2027.
- An entered next-installment due date supplies the schedule's start month and day. Without a due day, select the next installment's start month instead.
- Determine overdue status from the device's local calendar date. Store months and dates as calendar values that do not shift through timezone conversion.

### Overdue bills and payments across months

An unpaid item becomes overdue strictly after its due date. An item without a due date becomes overdue after its month ends. An item due today is not overdue.

An overdue item stays in its original month. Do not copy it into, or add it to, the next month's obligations. The summary must separately show prior-month overdue amounts and items, label them as outside the selected month's total, and allow navigation to the originals.

Paying a January bill in February records the actual February payment date but updates January's item, paid status, and totals. Reports group by obligation month rather than cash-out date. The same rule applies to advance payments.

Neither positive nor negative planned balances automatically carry into the next month's income or obligations.

## Recording and correcting payments

Marking an item paid opens a confirmation with its current amount, an editable actual amount, and a payment date defaulting to today. One save fully settles that item. The confirmed actual amount replaces its previous amount in that month's calculations.

Example: estimated food of THB 4,000 confirmed paid at THB 3,800 becomes an actual, paid THB 3,800 item with no THB 200 remainder. Users summarize monthly food spending themselves before confirming payment; the app does not accumulate partial payments during the month.

Users can correct the actual amount or payment date and see recalculated totals. Undoing payment makes the item unpaid, retains the latest actual amount, and clears the payment date. The actual amount remains editable. These actions do not change another month or the template.

Unpaid, paid, and overdue states require text labels as well as any colors. There is no partially-paid state in the MVP.

## Recurring changes and history

Salary and recurring-obligation edits require an explicit scope:

| Scope | Required effect |
| --- | --- |
| Selected month only | Change only the selected month's item, leaving the template and other months unchanged. |
| From selected month onward | Change the template from the selected month and apply it to future items without protected monthly exceptions. |
| Stop from selected month | Stop generation from the selected month without deleting paid history or overdue bills. |

Confirmations must show the actual selected month, such as "March 2027 only", rather than an ambiguous "this month" that could mean the current calendar month.

Template edits must not overwrite earlier months, paid items, or explicit monthly overrides, including confirmed actual amounts. Paid items may be changed only through direct editing of that month's item. Before stopping removes unpaid current or future items, show the affected items and require confirmation. Preserve overdue items.

A change from a selected month replaces later scheduled template revisions after an impact preview. For example, changing the amount to THB 8,500 from April replaces an already scheduled June revision of THB 9,000; earlier months, paid items, and monthly overrides remain protected.

Stopping or shortening an installment schedule must retain paid and overdue installments. A new remaining count starts at the effective month and includes it as the first installment. Cancelling one monthly occurrence must persist a cancellation record so restarting cannot regenerate it.

Users may delete an incorrectly entered one-off item after confirmation. Deleting a paid one-off item must warn that its month's summary will change. Related data changes must commit atomically.

## Screens and user flows

### Monthly summary

Open at the current month with a month selector and a return-to-current-month action. Show Income, Total obligations, Paid, Unpaid, and Planned balance, with an indicator when estimates remain.

Below the totals, group obligations by main category and allow expansion into subcategories and items. Each item shows its name, amount, estimate or actual status, payment status, and optional due date. Installments show their ordinal within the configured schedule.

Provide a clearly separate prior-month overdue section, an add-obligation action, and navigation to income, categories, and recurring items. Month selection covers the current month, the next 12 months, and historical months with data.

### Add and edit obligation

Select type and frequency; enter name, amount, main category, optional subcategory, start or item month, optional due date, and notes. Installments also require the remaining count and a preview of the final month before saving.

Recurring edits show the impact scope. Validate required fields and display errors beside the fields before saving.

### Income

Show the selected month's salary, extra income, and total. Users can add and edit income and see updated totals. Salary changes use the same selected-month-only or selected-month-onward rules as recurring obligations.

### Category management

Display a two-level structure with create and rename actions and guarded deletion of unused categories. Financial data must remain intact. Form subcategory choices must be restricted to the selected main category.

### Recurring items

Show salary templates, recurring bills, and installment schedules, with start month, optional end month, and stopped status. Show the effective month before confirming an edit or stop.

### Item details and payment confirmation

Show obligation month, details, amount, and status. From the original item, users can confirm actual amount and payment date, correct payment, or undo paid status.

### Empty and error states

- First launch shows zero totals and ways to begin adding income, categories, and obligations. Do not seed sample financial data.
- A month without obligations displays "No obligations this month." and an add action.
- Failed saves show an actionable reason, retain entered values, and never claim success.
- Leaving a modified, unsaved form must protect against accidental data loss.

## Data and technical requirements

The initial development baseline was a Flutter counter scaffold without bills, income, or persistence. Implementation replaces that demo and adds the MVP data layer. Architecture decisions and delivery progress are maintained in the [implementation plan](IMPLEMENTATION_PLAN.md); this PRD defines the complete target scope rather than claiming all features are already implemented.

### Required data model

| Data | Stored responsibilities and values |
| --- | --- |
| Categories | ID, name, and parent ID for subcategories. |
| Obligation templates and effective revisions | Type, amount or estimate, category, frequency, start month, scheduled day, end month or installment count, and effective month ranges. |
| Monthly obligations | Optional source-template ID, month, monthly detail and amount snapshot, actual amount, payment status and date, monthly overrides, and cancellations. |
| Income | Salary templates, effective month ranges, monthly overrides, and one-off extra income. |

Generation must be deterministic when a month is reopened: a template can produce at most one occurrence per month across all revisions. Overrides and history must prevent template edits from overwriting protected monthly data.

### Correctness, language, and persistence

- Store money as integer satang and avoid floating-point monetary arithmetic. Display explicit THB amounts with two decimal places, for example `THB 1,500.00`; English must not switch the currency to USD.
- Money input is required, non-negative, and limited to two decimal places. Explicit zero is a valid confirmed actual amount and differs from missing input.
- Installment count is a positive integer. Categories and parent-child relationships must be valid before saving.
- Use unambiguous calendar months, English month names, and Gregorian years. Storage must round-trip year and month exactly.
- All create, edit, stop, delete, and status changes survive closing and reopening the app.
- Payment and related writes either all succeed or all roll back. Guard duplicate taps from producing duplicate records.
- Database migrations preserve existing on-device data; changing UI language requires no financial-data conversion or reset.
- All features work without internet access and do not transmit financial data off-device for this scope.
- Use English for UI, validation, confirmations, status text, and accessibility labels, including on a device configured in Thai. Keep user-entered Unicode names and notes, including existing Thai content, unchanged.
- Support system text scaling, and supplement color-coded states with text.
- Verify core usage on a physical Android device and iOS builds and core flows before claiming both platforms are fully ready.

## Acceptance criteria

All monetary amounts below are THB. IDs remain stable across the English-language update.

| ID | Condition and action | Required result |
| --- | --- | --- |
| AC01 | Launch a fresh installation. | Show the current month, five zero totals, no sample financial data, and ways to start adding data. |
| AC02 | Set salary to 30,000 and January extra income to 2,000. | January income is 32,000; the following month is 30,000 without other changes. |
| AC03 | Create Food with General food and Large meals, then enter 4,000 and 2,000. | Food totals 6,000 and the monthly total counts only 6,000 from these two items. |
| AC04 | Add an item directly under a main category without a subcategory. | Save successfully and include it in that main-category total. |
| AC05 | Enter the acceptance calculation fixture. | Total obligations are 17,500 and planned balance is 14,500. |
| AC06 | Confirm January electricity from estimated 1,500 to actual 1,720. | Obligations become 17,720, planned balance 14,280, and February remains estimated at 1,500. |
| AC07 | Pay rent of 8,000 and electricity of 1,720 in the fixture. | Paid is 9,720, unpaid is 8,000, and obligations remain 17,720. |
| AC08 | Confirm estimated food of 4,000 as paid at 3,800. | Fully settle at 3,800, leave no 200 remainder, and retain other months' estimates. |
| AC09 | Undo payment on an actual-amount item of 1,720. | Make it unpaid, retain actual 1,720, clear the payment date, and recalculate totals. |
| AC10 | Add six remaining installments of 2,000 starting January 2027. | Generate January–June totaling 12,000, none in July, and no duplicates on reopening. |
| AC11 | Add a one-off item in March. | Do not generate a new April obligation from it. |
| AC12 | Edit a recurring amount for March only. | Change March only; other months remain unchanged. |
| AC13 | Change an amount from April onward. | Preserve months before April, paid items, and monthly overrides. |
| AC14 | Stop an item from the selected month and restart the app. | Do not generate stopped items; retain paid history and overdue bills. |
| AC15 | Set due day 31 and view January–March 2027. | Due dates are 31 January, 28 February, and 31 March. |
| AC16 | Set due day 29 and view February 2028. | Use 29 February in the leap year. |
| AC17 | Add an item without a due date. | Include it in its selected month and mark it overdue after month-end if unpaid. |
| AC18 | Leave a January bill unpaid and open February. | Show it in a separate overdue section without adding it to February obligations. |
| AC19 | Pay a January bill in February. | Store the February payment date, update January paid status and totals, and remove it from overdue items. |
| AC20 | The previous month has a positive or negative planned balance. | Do not automatically create carried-forward income or obligations. |
| AC21 | Income is 10,000 and obligations are 12,000. | Show planned balance −2,000 and an English message that obligations exceed income. |
| AC22 | Select future plans. | Support the next 12 months from the current month and correctly end installment schedules. |
| AC23 | Save amounts with satang, such as 0.10 and 0.20. | Sum and display THB 0.30 without floating-point errors. |
| AC24 | Disable internet, add and edit data, then close and reopen the app. | Retain correct data and totals; core use works without sign-in. |
| AC25 | Enter a blank or negative amount, a non-integer installment count, or a subcategory under the wrong parent. | Block saving and show errors beside the relevant fields. |
| AC26 | Rename a category or attempt to delete one with references. | Renaming leaves financial data unchanged; deletion does not lose financial records. |
| AC27 | Correct a payment or encounter a failed save. | Preserve summary invariants and atomic data; never report success before persistence. |
| AC28 | Use Android and iOS. | Adding income, adding obligations, viewing summaries, and recording payments work, with physical Android verification. |

## Development sequence and release readiness

| Stage | Main work | Passing condition |
| --- | --- | --- |
| Data and formulas | Integer-satang money, calendar months, categories, income, obligations, and local storage. | Calculation fixtures are correct and saved data survives restart. |
| Monthly usage | Summary, forms, categories, income, estimates, actual amounts, and payments. | Complete entry and tracking for the current month. |
| Plans and history | Recurring templates, effective revisions, overrides, installments, and forecasts. | Correct 12-month plans and edits that preserve history. |
| Device acceptance | Short months, overdue bills, invalid data, restart, and offline use. | Relevant Android acceptance criteria and iOS core flows pass. |

The MVP is ready when FR01–FR10 meet their acceptance criteria, summaries always agree with their items, and saved data survives closing the app. Every feature must ship with comprehensive tests in the same delivery round, covering success, invalid input, boundaries, and relevant failures. Emphasize monetary formulas, duplicate-free generation, history-preserving edits, and atomic payment storage. Apply the repository's coverage and verification gates.

Screen design and technical implementation must follow this scope without adding excluded MVP features. The user owns staging, commits, and pushes between delivery rounds.
