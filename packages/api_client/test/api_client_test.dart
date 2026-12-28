import 'dart:async';
import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:use_cases/use_cases.dart';

const owner = User(id: UserId('u-owner'), name: 'Ana', role: Role.owner);

final pending = ServiceOrder(
  id: const OrderId('o-1'),
  ownerId: owner.id,
  petId: const PetId('p-rex'),
  service: ServiceType.grooming,
  period: ServicePeriod.existing(start: DateTime.utc(2026, 12, 28, 9), end: DateTime.utc(2026, 12, 28, 11)),
  createdAt: DateTime.utc(2026, 12, 20, 8),
);
final cancelled = pending.copyWith(
  status: Cancelled(reason: 'Promena plana.', cancelledBy: owner.id, at: DateTime.utc(2026, 12, 21, 10)),
);
final rejected = pending.copyWith(
  status: Rejected(reason: 'Nema mesta.', rejectedBy: const UserId('u-manager'), at: DateTime.utc(2026, 12, 21, 9)),
);

/// The same settings on the VM and in the browser: the token travels in a header, not in a cookie.
ApiClient apiOver(
  MockClientHandler server, {
  TokenStore? tokens,
  bool keepsSessionInCookie = false,
  Duration timeout = const Duration(seconds: 10),
}) => ApiClient(
  baseUri: Uri.parse('http://localhost:8080'),
  tokens: tokens,
  httpClient: MockClient(server),
  keepsSessionInCookie: keepsSessionInCookie,
  timeout: timeout,
);

http.Response json(Object? body, {int status = 200, Map<String, String> headers = const {}}) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8', ...headers});

http.Response problem(int status, String code) => json(
  ProblemDto(status: status, code: code, title: code).toJson(),
  status: status,
);

Matcher failsWith(RepositoryFailure failure) =>
    throwsA(isA<RepositoryException>().having((e) => e.failure, 'failure', failure));

Future<Result<ServiceOrder>> sendCancellation(MockClientHandler server) =>
    HttpOrderRepository(apiOver(server)).send(cancelled.id, cancelled.status, idempotencyKey: 'key-1');

void main() {
  group('answers and failures', () {
    test('the token goes with the request and the orders come back as domain objects', () async {
      final tokens = MemoryTokenStore();
      await tokens.write('token-of-ana');
      final api = apiOver((request) async {
        expect(request.url.path, ApiPaths.ordersOfOwner(owner.id.value));
        expect(request.headers['Authorization'], 'Bearer token-of-ana');
        return json([pending.toDto().toJson(), cancelled.toDto().toJson()]);
      }, tokens: tokens);

      expect(await HttpOrderRepository(api).ordersOf(owner.id), [pending, cancelled]);
    });

    test('a server that cannot be reached and one that does not answer are both unreachable', () {
      final refused = apiOver((request) async => throw http.ClientException('Connection refused', request.url));
      final silent = apiOver((request) => Completer<http.Response>().future, timeout: const Duration(milliseconds: 20));

      expect(HttpOrderRepository(refused).ordersOf(owner.id), failsWith(RepositoryFailure.unreachable));
      expect(HttpOrderRepository(silent).ordersOf(owner.id), failsWith(RepositoryFailure.unreachable));
    });

    test('a 5xx answer and an unreadable answer are server errors', () {
      final broken = apiOver((request) async => problem(500, ErrorCodes.serverError));
      final unreadable = apiOver((request) async => http.Response('<html>', 200));

      expect(HttpOrderRepository(broken).ordersOf(owner.id), failsWith(RepositoryFailure.serverError));
      expect(HttpOrderRepository(unreadable).ordersOf(owner.id), failsWith(RepositoryFailure.serverError));
    });

    test('an order that does not exist is null', () async {
      final api = apiOver((request) async => problem(404, ErrorCodes.notFound));

      expect(await HttpOrderRepository(api).find(pending.id), isNull);
    });
  });

  group('a queued change', () {
    test('carries its key and the reason to the cancellation path', () async {
      final result = await sendCancellation((request) async {
        expect((request.method, request.url.path), ('POST', ApiPaths.cancellation('o-1')));
        expect(request.headers[ApiHeaders.idempotencyKey], 'key-1');
        expect(jsonDecode(request.body), {'reason': 'Promena plana.'});
        return json(cancelled.toDto().toJson());
      });

      expect(result, Success(cancelled));
    });

    test('refused by the server comes back as the domain error with the state it met', () async {
      final refusal = InvalidTransition(from: rejected.status, to: cancelled.status);

      final result = await sendCancellation((request) async => json(refusal.toProblem().toJson(), status: 409));

      expect(result, Failure<ServiceOrder>(refusal));
    });

    test('is tried again while the same key is in use, but not once the key is refused', () {
      expect(
        sendCancellation((request) async => problem(409, ErrorCodes.idempotencyKeyInUse)),
        failsWith(RepositoryFailure.unavailable),
      );
      expect(
        sendCancellation((request) async => problem(422, ErrorCodes.idempotencyKeyReused)),
        failsWith(RepositoryFailure.refused),
      );
    });

    test('answered with the saved response is followed by a read of the order as it is now', () async {
      final requests = <String>[];
      final result = await sendCancellation((request) async {
        requests.add('${request.method} ${request.url.path}');
        return request.method == 'POST'
            ? json(cancelled.toDto().toJson(), headers: {'idempotent-replayed': 'true'})
            : json(rejected.toDto().toJson());
      });

      expect(requests, ['POST ${ApiPaths.cancellation('o-1')}', 'GET ${ApiPaths.order('o-1')}']);
      expect(result, Success(rejected));
    });

    test('answered with the saved response stays a success when the read after it fails', () async {
      final result = await sendCancellation(
        (request) async => request.method == 'POST'
            ? json(cancelled.toDto().toJson(), headers: {'idempotent-replayed': 'true'})
            : throw http.ClientException('Connection lost', request.url),
      );

      expect(result, Success(cancelled));
    });
  });

  group('the session', () {
    final session = SessionDto(user: owner.toDto(), expiresAt: DateTime.utc(2026, 12, 28), token: 'token-of-ana');

    test('signing in stores the token; a wrong password is no user and stores nothing', () async {
      final tokens = MemoryTokenStore();
      final wrong = apiOver((request) async => problem(401, ErrorCodes.invalidCredentials), tokens: tokens);
      expect(await HttpSessionRepository(wrong).logIn(username: 'ana', password: 'x'), isNull);
      expect(await tokens.read(), isNull);

      final right = apiOver((request) async => json(session.toJson()), tokens: tokens);
      expect(await HttpSessionRepository(right).logIn(username: 'ana', password: 'y'), owner);
      expect(await tokens.read(), 'token-of-ana');
    });

    test('an expired session is announced to the app', () async {
      final api = apiOver((request) async => problem(401, ErrorCodes.sessionExpired));
      final announced = expectLater(api.expirations, emits(SessionEnd.expired));

      await expectLater(HttpOrderRepository(api).ordersOf(owner.id), failsWith(RepositoryFailure.sessionExpired));
      await announced;
    });

    test('signing out without the server still forgets the token', () async {
      final tokens = MemoryTokenStore();
      await tokens.write('token-of-ana');
      final api = apiOver((request) async => throw http.ClientException('offline', request.url), tokens: tokens);

      await expectLater(HttpSessionRepository(api).logOut(), failsWith(RepositoryFailure.unreachable));
      expect(await tokens.read(), isNull);
    });

    test('kept in a cookie sends no token in a header', () async {
      final tokens = MemoryTokenStore();
      await tokens.write('token-of-ana');
      final api = apiOver(
        (request) async {
          expect(request.headers.containsKey('Authorization'), isFalse);
          return json(session.toJson());
        },
        tokens: tokens,
        keepsSessionInCookie: true,
      );

      expect(await HttpSessionRepository(api).current(), owner);
    });
  });
}
