import 'package:drift/drift.dart';

QueryExecutor openConnection() {
  throw UnsupportedError(
    'Cannot open database on web. Drift web support requires a different setup.',
  );
}
