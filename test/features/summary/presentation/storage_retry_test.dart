import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../support/storage_retry_assertions.dart';

void main() {
  testWidgets(
    'WS-AC22 / WS-RG20 real unsupported worksheet startup can retry after recovery without losing data',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync('worksheet_retry_');
      addTearDown(() => directory.deleteSync(recursive: true));
      await expectStorageRetry(tester, directory);
    },
  );
  testWidgets(
    'WS-AC22 / WS-RG20 category retry also reopens a recovered failed connection',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'worksheet_category_retry_',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      await expectStorageRetry(tester, directory, viaCategories: true);
    },
  );
}
