import 'dart:io';

import 'package:domain/domain.dart';
import 'package:postgres/postgres.dart';
import 'package:server/server.dart';

/// Deletes the account of an owner who asked for it by e-mail, by the same rules as in the app, but without the
/// password. The first call only shows whose account it is, to compare with the request:
/// `docker compose exec server /app/delete-account <login>`, then the same with `--confirm`.
Future<void> main(List<String> arguments) async {
  final String login;
  final bool confirmed;
  switch (arguments) {
    case [final value] when !value.startsWith('-'):
      (login, confirmed) = (value, false);
    case [final value, '--confirm']:
      (login, confirmed) = (value, true);
    default:
      stderr.writeln('Upotreba: delete-account <korisničko ime> [--confirm]');
      exitCode = 64;
      return;
  }
  initializeDomainTimeZones();
  final config = ServerConfig.fromEnvironment(serverEnvironment());
  final database = Pool<void>.withUrl(config.databaseUrl);
  try {
    final accounts = AccountStore(database);
    final user = (await accounts.account(login))?.user;
    if (user == null) {
      stderr.writeln('Nalog $login ne postoji.');
      exitCode = 1;
      return;
    }
    if (!confirmed) {
      final pets = await CenterStore(database).petsOf(user.id);
      stdout
        ..writeln('Vlasnik naloga: ${user.name}')
        ..writeln('Ljubimci: ${pets.isEmpty ? 'nema' : pets.map((pet) => pet.name).join(', ')}')
        ..writeln('Ništa nije obrisano. Za trajno brisanje dodajte --confirm.');
      return;
    }
    switch (await accounts.delete(user, at: DateTime.now())) {
      case Success():
        stdout.writeln('Nalog $login je obrisan.');
      case Failure(:final error):
        stderr.writeln(switch (error) {
          PetInCenter() => 'Nalog $login nije obrisan: ljubimac je u centru. Pokušajte posle preuzimanja.',
          NotAllowed() => 'Nalog $login nije obrisan: ovako se brišu samo nalozi vlasnika.',
          _ => 'Nalog $login nije obrisan: $error',
        });
        exitCode = 1;
    }
  } finally {
    await database.close();
  }
}
