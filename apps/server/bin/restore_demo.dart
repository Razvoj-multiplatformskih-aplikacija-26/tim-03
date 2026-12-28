import 'dart:io';

import 'package:domain/domain.dart';
import 'package:postgres/postgres.dart';
import 'package:server/server.dart';

/// Makes the account for checking account deletion again, without touching the rest of the database:
/// `docker compose exec server /app/restore-demo`.
Future<void> main() async {
  initializeDomainTimeZones();
  final config = ServerConfig.fromEnvironment(serverEnvironment());
  final password = config.demoPassword;
  if (password == null || password.isEmpty) {
    throw StateError('DEMO_PASSWORD is not set. Run dart tool/create_env.dart in the repository root.');
  }
  final database = Pool<void>.withUrl(config.databaseUrl);
  try {
    final restored = await restoreCheckAccount(database, now: DateTime.now(), demoPassword: password);
    stdout.writeln(
      restored ? 'Nalog $checkAccountLogin je ponovo napravljen.' : 'Nalog $checkAccountLogin već postoji.',
    );
  } finally {
    await database.close();
  }
}
