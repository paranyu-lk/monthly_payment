import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/data/app_database.dart';
import 'core/data/database_providers.dart';

void main({AppDatabase? database}) {
  runApp(
    ProviderScope(
      overrides: [
        if (database != null) databaseProvider.overrideWithValue(database),
      ],
      child: const MonthlyPaymentApp(),
    ),
  );
}
