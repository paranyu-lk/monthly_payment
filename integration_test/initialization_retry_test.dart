import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/storage_retry_assertions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'WS-AC22 / WS-RG20 native unsupported startup preserves saved data and retries after recovery',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'worksheet_retry_',
      );
      addTearDown(() => directory.delete(recursive: true));
      await expectStorageRetry(tester, directory, viaCategories: true);
    },
  );
  testWidgets(
    'WS-AC21 / WS-AC22 native unsupported legacy file remains untouched and recovers via retry',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'worksheet_legacy_retry_',
      );
      addTearDown(() => directory.delete(recursive: true));
      await expectLegacyStorageRetry(tester, directory);
    },
  );
}
