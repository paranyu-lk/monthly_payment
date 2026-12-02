# Monthly Payment

A Flutter **single-sheet monthly calculator** for Android and iOS. The confirmed target uses English UI, THB, offline local storage, multiple income items, two-level expense categories, and manually maintained Regular/Installment expenses. It keeps one worksheet without calendar selection or automatic month changes.

The headline totals are **Income**, **Expenses**, and **Balance**. Active installments contribute their monthly amount and show amount x remaining months as information. Zero months means **Completed**: retain the item and exclude it from expense/category totals. Users edit remaining months manually.

## Active scope and current implementation

- [Single-sheet PRD](docs/PRD.md)
- [New implementation rounds 0-4](docs/IMPLEMENTATION_PLAN.md)
- [Worksheet acceptance and test matrix](docs/TEST_MATRIX.md)
- [Working agreement and quality gates](AGENTS.md)
- [Archived planner scope and evidence](docs/archive/monthly-planner/README.md)

**New round 0 is documentation-only.** The calculator is not implemented yet. Code at checkpoint `9039096` still contains the old month/five-zero-total shell, category UI, and calendar/recurrence/scoped-change services. The old planner rounds 6-11 are superseded; do not continue them. Historical test passes do not prove the new worksheet acceptance criteria.

New implementation rounds will reuse Money, useful category interactions, Riverpod/Drift patterns, and test tooling. The new calculator will import existing categories, start income/expenses empty, and preserve legacy planner storage. The [handoff plan](docs/IMPLEMENTATION_PLAN.md) specifies an isolated calculator store and atomic/idempotent import; no schema or data is changed in round 0.

Every feature/bug fix ships with meaningful tests in its own round. The user owns staging, commits, and pushes; each round stops for their next instruction.

## Development

Use Flutter **3.47.5 / Dart 3.13.4**, pinned in `.fvmrc`. Use FVM or put that SDK on PATH, then run from the project root:

```sh
flutter pub get --enforce-lockfile
flutter run
```

`flutter run` currently opens the checkpoint implementation, not the future worksheet. See the matrix for implemented behavior and actual evidence as new rounds are delivered.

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

GitHub Actions uses the same verifier, pinned SDK, and lockfile on push/PR, followed by native emulator/simulator checks. Do not claim a remote run from local results. Documentation-only rounds record document checks without inventing product test passes.

## Storage and generated artifacts

The current legacy file is `monthly_payment.sqlite` in application support storage. New round 1 will add the worksheet storage/handoff contract and update schema verification/snapshots accordingly. Until then, the [legacy development guide](docs/archive/monthly-planner/PROJECT_README.md) describes checkpoint code, and the active plan governs new implementation.

Do not hand-edit generated code, overwrite delivered snapshots, silently recreate a populated database, or use production financial data in tests. Real SQLite fixtures and temporary directories must stay isolated from both legacy and new user stores.
