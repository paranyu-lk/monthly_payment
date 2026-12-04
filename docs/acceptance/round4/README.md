# Round 4 mobile acceptance evidence

Collected locally on 4 December 2026 with Flutter 3.47.5 / Dart 3.13.4. See the [test matrix](../../TEST_MATRIX.md#new-round-4-evidence---4-december-2026) for final status, quality coverage, native-suite results, and regressions.

Each reviewed JSON report retains the actual phase/PID/clock/checkpoint/source-row results. Device serials and simulator UDIDs are replaced with descriptive labels; all financial records are synthetic fixtures. These are local results, not a claim that remote CI ran.

The six phases are `legacy`, `interrupt`, `prepare`, `verify`, `pending`, and `final`. The runner checks run/phase nonces and distinct live PIDs, terminates each process, and verifies the saved state in subsequent processes. Only two installations occur: the frozen legacy-schema producer and its in-place update to the worksheet probe. Worksheet launches do not reinstall, clear app data, or close SQLite before termination.

- `interrupt` pauses after one real uncommitted category insert with no initialization marker. `prepare` verifies rollback before retrying import and entering the full income/expense fixture through the UI.
- `verify` compares every saved field, exercises category create/rename/deletion cancellation/Completed-reference protection, and edits income and remaining months.
- `pending` pauses a real income-form save with Saving visible, no success, and six income rows visible inside the still-uncommitted transaction. `final` proves rollback to five committed income rows, eight expenses, Phone five months, retained Completed state, exact source-row equality, and correct totals at 2.5x text.
- Every completed worksheet phase checks unchanged legacy rows/schema/version and file bytes. Legacy financial rows remain outside worksheet totals and deletion guards.

Android uses a separate `com.example.monthly_payment.acceptance` debug package; the runner inspects each APK to require the expected package and absence of INTERNET permission before installation. The main app and its financial files are not used. The physical phone's clock and connectivity settings are unchanged.

Controlled 2027/2028/2029 native dates and timezone offsets are verified only on isolated emulator/simulator targets. Android emulator settings are restored afterward. iOS uses a wall-clock interposition library and TZ environment inside the test process, leaving the host clock and monotonic timers intact. Its worksheet HTTP-client guard is app-level evidence, not host-wide network disconnection.

This verifies the frozen supported version-1 schema handoff and debug native execution. It does not claim an independently released historical binary, a signed iOS device/release build, or physical-phone clock manipulation. The regular native suites separately cover the complete CRUD/type/count/validation/retry flows; narrow 320x640 and Thai-locale assertions also run in the widget suite.

Raw build logs, APKs/apps, per-phase reports, and command files remain in ignored `build/acceptance/`. Reviewed report links are recorded in the matrix.
