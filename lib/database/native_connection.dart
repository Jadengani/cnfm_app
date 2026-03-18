import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path_package;
import 'dart:io';

QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final folder = await getApplicationDocumentsDirectory();
    final file = File(path_package.join(folder.path, 'cfnm_database.db'));
    return NativeDatabase.createInBackground(file);
  });
}
