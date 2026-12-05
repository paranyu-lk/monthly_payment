# Monthly Payment

A Flutter **single-sheet monthly calculator** for Android and iOS. The confirmed target uses English UI, THB, offline local storage, multiple income items, two-level expense categories, and manually maintained Regular/Installment expenses. It keeps one worksheet without calendar selection or automatic month changes.

The headline totals are **Income**, **Expenses**, and **Balance**. Active installments contribute their monthly amount and show amount x remaining months as information. Zero months means **Completed**: retain the item and exclude it from expense/category totals. Users edit remaining months manually.

## Active scope and current implementation

- [Single-sheet PRD](docs/PRD.md)
- [New implementation rounds 0-4](docs/IMPLEMENTATION_PLAN.md)
- [Worksheet acceptance and test matrix](docs/TEST_MATRIX.md)
- [Working agreement and quality gates](AGENTS.md)
- [Archived planner scope and evidence](docs/archive/monthly-planner/README.md)

**New rounds 1-4 are implemented and locally verified.** The main screen shows Income, Expenses, and Balance from saved source items. Add/edit/delete income and Regular/Installment expenses with optional notes, exact THB amounts (including zero), validation, confirmations, pending/failure handling, and retry. Expand main categories and subcategories to see their computed totals and items.

The calendar shell and remaining clock/calendar code have been retired with their obsolete tests. Installment counts are edited manually; each row shows amount × months remaining, with Completed at zero and reactivation above zero. Changing to Regular clears installment-only state. Category changes clear incompatible children and are revalidated in the save transaction. Round 4 completes controlled process-restart/upgrade/offline/date acceptance on simulator/emulator and physical Xiaomi 13T, with [reviewed reports](docs/acceptance/round4/README.md). The old planner rounds 6-11 are superseded; checkpoint `9039096` retains their history. See the matrix for actual acceptance evidence.

The calculator reuses Money, category interactions, Riverpod/Drift patterns, and test tooling. Its separate store imports existing categories once, starts income/expenses empty, and preserves legacy planner storage. See the [handoff plan](docs/IMPLEMENTATION_PLAN.md) and test matrix for actual verified behavior.

The accepted **Soft focus** refresh uses cream, teal, charcoal and orange. UI-1 adds a Balance-first worksheet with responsive Income/Expenses summaries, quieter grouped rows, and a shared theme for the existing forms. The three-round [UI delivery plan](docs/IMPLEMENTATION_PLAN.md#accepted-ui-refresh-plan---4-december-2026) and [UI-1 evidence](docs/TEST_MATRIX.md#ui-1-evidence---4-december-2026) distinguish this work from the completed worksheet rounds. Bespoke financial and category form layouts follow in UI-2/UI-3.

Every feature/bug fix ships with meaningful tests in its own round. The user owns staging, commits, and pushes; each round stops for their next instruction.

## Development

Use Flutter **3.47.5 / Dart 3.13.4**, pinned in `.fvmrc`. Use FVM or put that SDK on PATH, then run from the project root:

```sh
flutter pub get --enforce-lockfile
flutter run
```

`flutter run` opens the three-total worksheet, income/expense CRUD, expandable category groups, and category management. See the matrix for implemented behavior and actual test/device evidence.

## Verification

The shared local/CI command verifies SDK version, formatting, analyzer, schema/snapshot consistency, complete unit/widget/repository tests, and coverage:

```sh
dart run tool/verify.dart
```

Format code with `dart format lib test tool integration_test`. The verifier can find Flutter beside its Dart SDK or use `FLUTTER_BIN`.

Coverage remains at least **95%** for domain/application/core monetary rules and **85%** for all handwritten production Dart under `lib/`. Only genuine generated files are excluded. Missing coverage records fail rather than removing untested files from the denominator. Existing planner files count until intentionally retired; thresholds must not be weakened for the scope change. `coverage/lcov.info` is not committed.

Additional native verification on an already running device uses IDs from `flutter devices`:

```sh
dart run tool/verify.dart mobile android DEVICE_ID
dart run tool/verify.dart mobile ios SIMULATOR_UDID
```

Mobile commands build debug and run the integration suite. Android requires its SDK/JDK; iOS requires macOS/Xcode and a simulator. The iOS check is an unsigned simulator build, not a signed release/device build. Record physical Android acceptance before claiming both platforms fully verified.

Controlled upgrade, offline process restart, interrupted transaction recovery, and source-row preservation use a separate acceptance command:

```sh
dart run tool/verify.dart acceptance android DEVICE_ID
dart run tool/verify.dart acceptance ios SIMULATOR_UDID
```

Use an isolated Android emulator or an authorized physical phone. Android installs **Worksheet Acceptance** under a separate `.acceptance` package without INTERNET permission; it leaves the main application and the phone's clock/network settings intact. Physical Xiaomi devices may require **Install via USB** and approval of the installation prompt. iOS requires a booted simulator named `Worksheet Acceptance...`, because this command installs its two fixture executables in that simulator. All financial data is synthetic and isolated in a unique app-private run directory.

The runner installs a frozen legacy-schema fixture and updates it to the worksheet probe, then verifies six distinct OS processes without reinstalling or clearing worksheet data between launches. It tests the supported disk-schema handoff, not an independently released historical binary. Controlled native dates/timezones run only on isolated emulator/simulator targets; Android emulator settings are restored, and iOS uses a process-local wall-clock shim. The iOS HTTP-client guard does not disconnect the host network. Raw reports/build logs are written to ignored `build/acceptance/`; reviewed, sanitized results belong in the test matrix.

GitHub Actions uses the same verifier, pinned SDK, and lockfile on push/PR, followed by native emulator/simulator checks. Do not claim a remote run from local results. Documentation-only rounds record document checks without inventing product test passes.

## Storage and generated artifacts

The legacy `monthly_payment.sqlite` file is preserved. The active worksheet is `worksheet_calculator.sqlite`, schema version 1, with `categories`, `income_items`, `expense_items`, and a singleton initialization marker. There is no calendar identity in the financial models/schema. The read-only legacy reader runs on a worker isolate and accepts the preserved planner schema version 1.

`AppDatabase.ready()` validates destination integrity and foreign keys, then imports categories and commits the marker atomically. Repositories and UnitOfWork await it. A completed marker or existing destination data prevents re-import/overwriting edits; failures roll back and can retry. Existing legacy financial references do not block unused worksheet-category deletion. Financial repository writes validate the full summary within the same transaction, so aggregate overflow also rolls back.

Regenerate active code/snapshot/helpers after intentional schema edits:

```sh
dart run build_runner build
dart run drift_dev make-migrations
dart run drift_dev schema generate --data-classes --companions drift_schemas/worksheet test/drift/generated
dart format lib test tool integration_test
dart run tool/verify.dart
```

Delivered active schema upgrades require a version bump and data-preserving migrations. Worksheet version 1 is a new store; the legacy-to-worksheet category handoff is tested separately from a cross-version worksheet migration. Unsupported worksheet or legacy versions fail without reset.

Frozen planner artifacts live under `drift_schemas/legacy` and `test/drift/legacy`; their contents are unchanged from the checkpoint. `tool/check_schema.dart` checks active source/snapshot/helpers and regenerates the legacy helpers for comparison. Do not hand-edit generated code, overwrite delivered snapshots, weaken the gate, or use production financial data in tests. Native checks use isolated test directories.

`sqlite3` moved from a development dependency to a runtime dependency in round 1 for the read-only compatibility reader; the locked version is unchanged. Rounds 2-4 change no dependencies or schema artifacts. Worksheet notifications trigger a single transactional snapshot of categories, income, expenses, and computed totals, so lists and totals share the same committed state. Initialization/read errors show a manual retry instead of false zero totals.
