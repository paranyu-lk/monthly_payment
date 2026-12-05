# UI-1 visual review

Reviewed on 4 December 2026. See the [UI-1 test matrix](../../TEST_MATRIX.md#ui-1-evidence---4-december-2026) for the exact quality/native results and their boundaries.

These images render the actual worksheet and expense-form widgets with the production Soft focus theme and an isolated synthetic English fixture. The headless capture loads cached Roboto and Material Icons, explicitly selects Roboto for otherwise unnamed button fonts, and hides the debug banner. The logical viewport is 390x844, exported at 2x. These are widget renders, not screenshots of a production financial account or native OS chrome.

- [Worksheet overview](summary.png): teal Balance hero, responsive income/expense summaries, income rows, orange add action, and expandable expense categories.
- [Expanded expenses](expenses.png): Regular/Installment source rows, retained amounts, manual months and remaining-product information, and Completed text.
- [Expense form with shared theme](expense-form.png): inherited surfaces, fields, readable primary action and existing category controls. The bespoke form layout remains UI-2.

Visual review checked palette roles, text/icon loading, readable labels, wrapping amounts, list hierarchy, menu access, and consistent form surfaces. Automated widget tests separately cover the 320x640/2.5x, long Unicode/maximum-money, empty/error/pending, confirmation and retry cases; these three images do not replace that behavioral evidence.
