> Historical monthly-planner scope, archived from checkpoint `9039096` on 2 December 2026. Superseded by the [single-sheet PRD](../../PRD.md). Test results below describe the old scope only.

# Monthly Payment

A personal monthly payment planner built with Flutter for Android and iOS. The MVP uses **English UI and Thai baht (THB)**, stores data on the device, and works offline. User-entered Unicode names and notes, including Thai, are preserved.

## Product requirements

See the [Monthly Payment Planner PRD](PRD.md) for product scope and acceptance criteria.

## Implementation and testing

- [Implementation plan and delivery rounds](IMPLEMENTATION_PLAN.md)
- [Feature, acceptance, and regression test matrix](TEST_MATRIX.md)
- [Working agreement and quality gates](WORKING_AGREEMENT.md)

Every feature ships with comprehensive tests in the same delivery round. The user owns staging, commits, and pushes. Check the matrix for actual evidence and remaining work before starting the next round.

## Development

Use Flutter **3.47.5 / Dart 3.13.4**, pinned in `.fvmrc`. Use FVM or put that Flutter SDK on PATH, then run from the project root:

```sh
flutter pub get --enforce-lockfile
flutter run
```

Round 3 adds category management through the category icon on the summary screen. Add a main category, then use its menu to add subcategories, rename, or delete unused categories. Data is stored in real SQLite. The financial summary and income/obligation forms will be connected in their respective rounds; see the test matrix for current progress.

The interface, validation, confirmations, accessibility labels, and month names are English even on a Thai-configured device. Years are Gregorian. Currency stays THB, shown with two decimals (for example `THB 1,500.00`); changing the UI language does not convert existing money or saved text.

## Verification

The shared local/CI command checks the SDK version, formatting, analyzer, schema/snapshot consistency, complete unit/widget/repository tests, and coverage:

```sh
dart run tool/verify.dart
```

Format changes with `dart format lib test tool integration_test` first. If Flutter is not on PATH, the verifier finds it beside the running Dart SDK; `FLUTTER_BIN` can override the executable.

Coverage must be at least 95% for domain/application and 85% for all handwritten production Dart under `lib/`. Only `.g.dart` files with a real generator header are excluded. Missing coverage records or DA lines fail the gate; untested files are not removed from the denominator. Output is `coverage/lcov.info`, which is not committed.

For build and integration tests on an already running device, take its ID from `flutter devices`:

```sh
dart run tool/verify.dart mobile android DEVICE_ID
dart run tool/verify.dart mobile ios SIMULATOR_UDID
```

Mobile verification is an additional gate after the main command. It builds debug and runs every file in `integration_test/`. Android requires the Android SDK/JDK; iOS requires macOS/Xcode and an iOS simulator. The iOS command checks an unsigned simulator build, not a release or signed device build.

GitHub Actions runs the quality gate on every push/PR, followed by Android-emulator and iPhone-simulator builds/tests, using `.fvmrc` and the same lockfile. Emulator/simulator evidence does not replace the PRD's physical Android acceptance.

## Core data contracts

- `Money`: signed 64-bit integer satang. Input accepts non-negative numbers with up to two decimal places, without grouping commas or exponents. Surrounding whitespace is trimmed; explicit zero is valid. Differences may be negative, and arithmetic overflow is rejected.
- `YearMonth`: Gregorian year 1–9999, stored as `YYYY-MM`. Month arithmetic checks bounds; scheduled days 29–31 clamp to the destination month's final day.
- `LocalDate`: valid calendar date, stored as `YYYY-MM-DD` without timezone conversion. `SystemClock` reads the local date through a dependency that tests can override.

## Database development

Schema (`lib/core/data/schema.drift` at checkpoint `9039096`) version 1 stores categories, templates and effective revisions, monthly obligations, and income. Payment actual amounts and dates belong to the obligation row. Repository interfaces (`lib/core/domain/financial_records.dart` at checkpoint `9039096`) do not depend on Drift; providers (`lib/core/data/database_providers.dart` at checkpoint `9039096`) share a database and close its connection when their scope is disposed.

The production file is `monthly_payment.sqlite` in the device's application support directory, outside Git. Tests use isolated in-memory SQLite or temporary directories. Native integration uses a separate test directory, not production app data.

Regenerate code after schema edits:

```sh
dart run build_runner build
```

For an already delivered schema, increment `schemaVersion`, write a data-preserving migration, and create the new snapshot:

```sh
dart run drift_dev make-migrations
dart run drift_dev schema generate --data-classes --companions drift_schemas/app test/drift/generated
dart format lib test tool integration_test
dart run tool/verify.dart
```

Commit source schema, generated Dart, snapshots, and helpers together. Do not hand-edit generated files or overwrite delivered snapshots. `tool/check_schema.dart` exports schema/helpers into temporary files for comparison; schema tests also compare the generated runtime database to its snapshot.

Version 1 is the first schema. Verification covers fresh schema, opening the existing snapshot, and closing/reopening files; no cross-version migration exists yet. Unsupported schemas are rejected without recreating or clearing data.

Repository `save` inserts when no ID is supplied. A supplied ID must exist and replaces the whole snapshot, including clearing optional fields passed as null; it is not a partial patch. Monthly queries include cancellation rows so the engine can distinguish tombstones from obligations. Payment confirmation and summary filtering belong to later rounds. Round 5 adds history-preserving scoped-edit services. Missing monthly occurrences are materialized by the round 4 generation service.

## Categories

- The category service (`lib/features/categories/application/category_service.dart` at checkpoint `9039096`) validates names and parents and writes through a unit of work. Renaming retains IDs and parent ownership.
- Deletion checks children, template revisions, and expense snapshots transactionally and returns `CategoryInUse` for references. SQLite foreign keys also protect direct SQL deletion. Financial records are never deleted with a category.
- Forms retain input after a failed save, prevent duplicate submission while pending, and check the latest text before allowing an unsaved edit to be discarded.
- Save/delete progress is visible. The latest operation's result replaces queued messages so refusals are shown immediately.
- CategoryPicker (`lib/features/categories/presentation/category_picker.dart` at checkpoint `9039096`) is controlled through `CategorySelection` and `onChanged`. Main category is required, subcategory optional. Changing the main category clears the child, and stale or mismatched choices are rejected. It will connect to the obligation form in round 7.
- Category streams have loading/error/retry states and reflect saved names. No categories are seeded automatically. Duplicate names are allowed; moving a subcategory to another parent is outside the MVP.

## Recurring generation

Round 4 adds a pure recurrence engine (`lib/features/recurring/domain/recurrence_engine.dart` at checkpoint `9039096`) and a transactional generation service (`lib/features/recurring/application/plan_generation_service.dart` at checkpoint `9039096`), available through Riverpod (`lib/features/recurring/application/recurring_providers.dart` at checkpoint `9039096`). `ensureThrough(YearMonth)` fills missing occurrences from each active revision's start through the requested month, including skipped historical months. Calling it for the current month plus 12 materializes the 13-month forecast; the month selector's allowed range will be enforced in round 8.

Salary, fixed bills, variable estimates, and installments share effective-interval and stop rules. Installment counts include their first month, retain their original calendar schedule after missed payments, and end without extra rows. Due days clamp in short months without changing the configured day. One-off obligations and extra income remain source-less monthly rows and are never copied by generation.

Generation inserts missing snapshots only. Existing IDs, actual amounts, payments, explicit overrides, cancellations, and one-off records remain intact. Active revisions determine new snapshots; the round 5 scoped-edit reconciler updates or removes eligible materialized future snapshots after a reviewed preview. A projection is not a command to overwrite existing history.

A complete generation batch commits atomically. Native Drift transactions acquire the write lock before reading; connections use a 5-second SQLite busy timeout to allow a competing background writer to finish. Genuine storage errors still propagate and roll back the whole batch. The unique template/month constraints remain the final duplicate guard. The service's counts are returned only after commit.

`isOverdue(expense, today)` is a pure calendar rule: unpaid, non-cancelled items become overdue strictly after their due date, or after their month ends when no date is set. Paying today or reaching a due date today does not itself make an item overdue. The overdue UI and summary grouping arrive in round 8. This round adds no financial forms and does not run generation from the summary shell yet.

## Scoped recurring changes

Round 5 adds a pure change planner (`lib/features/recurring/domain/scoped_change.dart` at checkpoint `9039096`) and confirmation service (`lib/features/recurring/application/scoped_change_service.dart` at checkpoint `9039096`), exposed by `scopedChangeServiceProvider`. These are application APIs; income/expense forms and the recurring-management confirmation UI arrive in rounds 6, 7, and 10.

Request a monthly edit, a revision from the selected month, a stop, or a monthly cancellation. Call `preview(change, through: horizon)` to obtain an immutable impact and confirmation token; preview writes nothing. It includes the actual selected month, affected revisions, snapshots to save/remove, and retained records. The horizon expands to include today's month and all materialized future months. Removal previews include scheduled occurrences that have not yet been stored; those have a null ID and require no physical deletion. The revision or stop also applies beyond the displayed horizon through the template's effective rules.

`apply(preview)` rechecks template revisions, all source-linked snapshots, categories, and the injected local date inside the write transaction. Intervening edits, payments, generation, category changes, or midnight invalidate the preview and require review again. Duplicate or competing confirmations cannot silently overwrite a newer change. Failures roll back revisions, stop metadata, removals, and snapshot writes together; the same preview remains retryable after rollback if the underlying state is unchanged.

A monthly edit sets an explicit override and leaves templates and other months unchanged. Paid items can be corrected directly for that month with an actual amount while retaining payment date/status and installment ordinal. Cancelling a paid occurrence requires undoing payment first. Monthly cancellations retain tombstones, including for months that were never materialized, and cannot be edited back into active items by an ordinary edit.

A revision from April replaces scheduled revisions from April onward, including a previously scheduled June revision. Earlier effective intervals are closed at April and replaced revisions are retained as superseded history for old source references. Paid items, confirmed actual amounts (including zero), explicit overrides, cancellations, and overdue expenses retain their complete snapshots. Income with an explicit received date is also retained. An overdue item can still be corrected by an explicit monthly edit. Arrears from months never opened are projected from the old schedule and materialized before a template change could erase them.

Stopping or shortening removes only eligible future obligations after preview. A new installment count includes the selected month as installment one; retained paid/overdue snapshots keep their old ordinals. One-off records are never affected by template reconciliation. A stop cannot be moved later by repeating a stop request, and revising from an already stopped month does not implicitly resume the schedule. No database-format or dependency change is required.
