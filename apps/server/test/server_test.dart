@Tags(['db'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:http/http.dart' as http;
import 'package:postgres/postgres.dart';
import 'package:relic/relic.dart' show IOAdapter, RelicServer;
import 'package:server/server.dart';
import 'package:test/test.dart';
import 'package:use_cases/use_cases.dart';

// Runs against the database from Docker Compose, in a separate database sapa_test: `docker compose up -d db`,
// then `dart test` in apps/server.

late Pool<void> database;
late RelicServer server;
late Uri base;
late String ownerToken;
late String managerToken;
late OpeningHours openingHours;

/// Every order a test makes is on its own day, a month ahead, where no seeded order and no other test reaches.
var _nextDay = 30;

Future<void> migrateWithDbmate(Uri databaseUrl) async {
  final insideCompose = databaseUrl.replace(host: 'db', port: 5432, path: '/sapa_test');
  final result = await Process.run('docker', [
    'compose',
    'run',
    '--rm',
    '-e',
    'DATABASE_URL=$insideCompose',
    'migrate',
  ], workingDirectory: '../..');
  if (result.exitCode != 0) throw StateError('dbmate failed: ${result.stderr}');
}

Map<String, Object?> _object(String body) => jsonDecode(body) as Map<String, Object?>;

Future<String> logIn(String login, String password) async {
  final answer = await http.post(
    base.replace(path: ApiPaths.sessions),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode(LoginDto(username: login, password: password).toJson()),
  );
  return SessionDto.fromJson(_object(answer.body)).token!;
}

Map<String, String> as(String token, {String? key}) => {
  'Content-Type': 'application/json',
  'Authorization': 'Bearer $token',
  ApiHeaders.idempotencyKey: ?key,
};

Future<DateTime> _freeStart() async {
  while (true) {
    final day = centerDay(DateTime.now().add(Duration(days: _nextDay++)));
    final starts = openingHours.startsOn(day, length: ServiceType.grooming.visitLength!, step: ServicePeriod.step);
    if (starts.isNotEmpty) return starts.first;
  }
}

/// A pending grooming for Reks, the dog of vlasnik1.
Future<String> pendingOrder() async {
  final answer = await http.post(
    base.replace(path: ApiPaths.orders),
    headers: as(ownerToken),
    body: jsonEncode(
      NewOrderDto(petId: 'p-reks', service: ServiceTypeValues.grooming, start: await _freeStart()).toJson(),
    ),
  );
  expect(answer.statusCode, 201, reason: answer.body);
  return OrderDto.fromJson(_object(answer.body)).id;
}

Future<http.Response> cancel(String id, {String token = '', String reason = 'Putujem.', String? key}) => http.post(
  base.replace(path: ApiPaths.cancellation(id)),
  headers: as(token.isEmpty ? ownerToken : token, key: key),
  body: jsonEncode(ReasonDto(reason: reason).toJson()),
);

Future<http.Response> confirm(String id, {String? key}) => http.post(
  base.replace(path: ApiPaths.confirmation(id)),
  headers: as(managerToken, key: key),
);

Future<http.Response> reject(String id) => http.post(
  base.replace(path: ApiPaths.rejection(id)),
  headers: as(managerToken),
  body: jsonEncode(const ReasonDto(reason: 'Termin je popunjen.').toJson()),
);

OrderStatusDto statusOf(http.Response response) => OrderDto.fromJson(_object(response.body)).status;

String codeOf(http.Response response) => _object(response.body)['code']! as String;

Future<String> storedStatus(String id) async {
  final rows = await database.execute(
    Sql.named('SELECT status FROM orders WHERE id = @id::uuid'),
    parameters: {'id': id},
  );
  return rows.single.single! as String;
}

Future<int> storedKeys(String key) async {
  final rows = await database.execute(
    Sql.named('SELECT count(*) FROM idempotency_keys WHERE key = @key'),
    parameters: {'key': key},
  );
  return rows.single.single! as int;
}

void main() {
  setUpAll(() async {
    initializeDomainTimeZones();
    final config = ServerConfig.fromEnvironment(serverEnvironment());
    final admin = Pool<void>.withUrl(config.databaseUrl);
    await admin.execute('DROP DATABASE IF EXISTS sapa_test WITH (FORCE)');
    await admin.execute('CREATE DATABASE sapa_test');
    await admin.close();
    database = Pool<void>.withUrl(Uri.parse(config.databaseUrl).replace(path: '/sapa_test').toString());
    await migrateWithDbmate(Uri.parse(config.databaseUrl));
    await seedDemoData(database, now: DateTime.now(), demoPassword: config.demoPassword);
    const clock = SystemClock();
    final handlers = CenterHandlers(
      center: PostgresCenter(CenterStore(database), clock: clock),
      clock: clock,
    );
    final sessions = SessionHandlers(
      accounts: AccountStore(database),
      secret: config.jwtSecret,
      ttl: const Duration(hours: 1),
    );
    server = RelicServer(() => IOAdapter.bind(InternetAddress.loopbackIPv4, port: 0));
    await server.mountAndStart(
      buildHandler(
        handlers,
        sessions,
        idempotency: IdempotencyKeys(database, clock: clock),
        corsOrigins: const [],
      ),
    );
    base = Uri.parse('http://localhost:${server.port}');
    ownerToken = await logIn('vlasnik1', config.demoPassword!);
    managerToken = await logIn('menadzer1', config.demoPassword!);
    final hours = await http.get(base.replace(path: ApiPaths.openingHours));
    openingHours = OpeningHoursDto.fromJson(_object(hours.body)).toDomain();
  });

  tearDownAll(() async {
    await server.close();
    await database.close();
  });

  group('Idempotency-Key', () {
    test('a change sent again with the same key gets the first answer and has no new effect', () async {
      final id = await pendingOrder();
      final first = await confirm(id, key: 'confirm-1');
      expect(first.statusCode, 200, reason: first.body);
      expect((await cancel(id)).statusCode, 200);

      final again = await confirm(id, key: 'confirm-1');

      expect(again.statusCode, 200);
      expect(again.headers[ApiHeaders.idempotentReplayed.toLowerCase()], 'true');
      expect(again.body, first.body);
      expect(await storedStatus(id), 'cancelled');
      expect(await storedKeys('confirm-1'), 1);
    });

    test('the same key with another request is refused and changes nothing', () async {
      final first = await pendingOrder();
      final second = await pendingOrder();
      expect((await cancel(first, key: 'cancel-2')).statusCode, 200);

      final other = await cancel(second, key: 'cancel-2');

      expect(other.statusCode, 422);
      expect(codeOf(other), ErrorCodes.idempotencyKeyReused);
      expect(await storedStatus(second), 'pending');
    });
  });

  group('Conflict rule: the first change that still has an allowed transition holds', () {
    test('a cancellation after the manager rejected the order is refused with the state on the server', () async {
      final id = await pendingOrder();
      expect((await reject(id)).statusCode, 200);

      final late = await cancel(id, key: 'cancel-3');

      expect(late.statusCode, 409);
      expect(codeOf(late), ErrorCodes.invalidTransition);
      expect(ProblemDto.fromJson(_object(late.body)).from?.kind, OrderStatusDto.rejected);
      expect(await storedStatus(id), 'rejected');
    });

    test('a cancellation after the staff confirmed the order holds as well', () async {
      final id = await pendingOrder();
      expect((await confirm(id)).statusCode, 200);

      final cancelled = await cancel(id, key: 'cancel-4');

      expect(cancelled.statusCode, 200);
      expect(statusOf(cancelled).kind, OrderStatusDto.cancelled);
    });

    test('two cancellations of one order are the same intent: both succeed with the first one', () async {
      final id = await pendingOrder();
      final owner = await cancel(id, reason: 'Putujem.', key: 'cancel-5');

      final manager = await cancel(id, token: managerToken, reason: 'Centar je zatvoren.', key: 'cancel-6');

      expect(owner.statusCode, 200);
      expect(manager.statusCode, 200);
      expect(statusOf(manager).reason, 'Putujem.');
      expect(statusOf(manager).by, 'u-jelena');
    });
  });
}
