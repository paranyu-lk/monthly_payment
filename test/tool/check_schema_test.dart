import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_schema.dart';

void main() {
  test('RG16 schema gate rejects missing, extra and changed artifacts', () {
    expect(changedArtifacts({'v1': 'original'}, {'v1': 'original'}), isEmpty);
    expect(changedArtifacts({'v1': 'original'}, {}), ['v1']);
    expect(changedArtifacts({}, {'v1': 'new'}), ['v1']);
    expect(
      changedArtifacts({'v1': 'CHECK (a > 0)'}, {'v1': 'CHECK (a >= 0)'}),
      ['v1'],
    );
    expect(
      changedArtifacts(
        {'v1': 'same', 'v2': 'old'},
        {'v1': 'same', 'v2': 'new', 'v3': 'extra'},
      ),
      ['v2', 'v3'],
    );
  });

  test(
    'RG16 artifact discovery includes nested helpers without touching files',
    () {
      final root = Directory.systemTemp.createTempSync(
        'monthly_payment_schema_artifacts_',
      );
      addTearDown(() => root.deleteSync(recursive: true));
      File('${root.path}/sub/schema.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('generated');
      File('${root.path}/schema_v1.json').writeAsStringSync('{"version":1}');
      expect(readArtifacts(root), {
        'sub/schema.dart': 'generated',
        'schema_v1.json': '{"version":1}',
      });
    },
  );
}
