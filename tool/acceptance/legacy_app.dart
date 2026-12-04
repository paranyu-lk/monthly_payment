import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../../test/support/legacy_fixture.dart';
import 'protocol.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'WS-AC21 frozen version-1 schema fixture before package upgrade',
    (tester) async {
      final files = await AcceptanceFiles.read();
      try {
        expect(files.phase, 'legacy');
        expect(await files.file('monthly_payment.sqlite').exists(), isFalse);
        await createLegacyFixture(files.directory);
        final before = await legacySnapshot(files.directory);
        final bytes = base64Encode(
          await files.file('monthly_payment.sqlite').readAsBytes(),
        );
        await files
            .file('legacy_expected.json')
            .writeAsString(
              jsonEncode({'rows': before, 'bytes': bytes}),
              flush: true,
            );
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: Text('Legacy fixture prepared')),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await files.report(
          'complete',
          details: {
            'legacyVersion': 1,
            'worksheetExists': await files
                .file('worksheet_calculator.sqlite')
                .exists(),
          },
        );
        await Completer<void>().future;
      } on Object catch (error, stack) {
        await files.report(
          'failed',
          details: {'error': '$error', 'stack': '$stack'},
        );
        rethrow;
      }
    },
  );
}
