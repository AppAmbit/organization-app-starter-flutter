import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';

/// Thrown when an AppAmbitDb write reports an error.
class DbWriteError implements Exception {
  final String message;
  const DbWriteError(this.message);
  @override
  String toString() => 'DbWriteError: $message';
}

/// AppAmbitDb write APIs don't throw on failure; they set [DbResult.error].
extension DbResultCheck on DbResult {
  DbResult orThrow() {
    if (hasError) throw DbWriteError(error!);
    return this;
  }
}

Future<DbResult> dbExecuteOrThrow(String sql, [List<Object?>? params]) async =>
    (await AppAmbitDb.execute(sql, params)).orThrow();
