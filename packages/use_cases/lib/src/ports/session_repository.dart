import 'package:domain/domain.dart';

/// Why the server ended a session on its own.
enum SessionEnd { expired, accountDeleted }

abstract interface class SessionRepository {
  Future<User?> logIn({required String username, required String password});

  Future<User?> current();

  Future<void> logOut();

  Stream<SessionEnd> get expirations;
}
