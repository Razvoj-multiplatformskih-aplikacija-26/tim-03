import 'dart:io';
import 'dart:math';

/// The key that was in .env.example until KT4. Whoever read the repository can sign tokens with it.
const _publishedSecret = 'sapa-dev-only-secret-change-me-0123456789';

/// Makes .env in the repository root: `dart tool/create_env.dart`. The settings come from .env.example, and the
/// secrets are random. Values already in .env stay, because the database keeps the password it was created with;
/// only the published token key is replaced.
void main() {
  final root = File.fromUri(Platform.script).parent.parent.path;
  final file = File('$root/.env');
  final current = _values(file.existsSync() ? file.readAsLinesSync() : const []);
  if (current['JWT_SECRET'] == _publishedSecret) current.remove('JWT_SECRET');

  final values = <String, String>{};
  final lines = <String>[];
  for (final line in File('$root/.env.example').readAsLinesSync()) {
    if (line.startsWith('#')) continue;
    final split = line.indexOf('=');
    if (split < 1) continue;
    final name = line.substring(0, split);
    final kept = current.remove(name) ?? '';
    values[name] = kept.isNotEmpty ? kept : _initial(name, line.substring(split + 1), values);
    lines.add('$name=${values[name]}');
  }
  for (final MapEntry(:key, :value) in current.entries) {
    lines.add('$key=$value');
  }
  file.writeAsStringSync('${lines.join('\n')}\n');
  stdout.writeln('Fajl .env je spreman. Ne dodajte ga u git.');
}

String _initial(String name, String example, Map<String, String> values) => switch (name) {
  'POSTGRES_PASSWORD' => _random(16),
  'JWT_SECRET' => _random(32),
  'DATABASE_URL' =>
    'postgres://${values['POSTGRES_USER']}:${values['POSTGRES_PASSWORD']}@localhost:${values['POSTGRES_PORT']}'
        '/${values['POSTGRES_DB']}?sslmode=disable',
  _ => example,
};

/// Hexadecimal, so the value needs no escaping in .env or in an address.
String _random(int bytes) {
  final random = Random.secure();
  return [for (var i = 0; i < bytes; i++) random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
}

Map<String, String> _values(List<String> lines) => {
  for (final line in lines)
    if (line.indexOf('=') case final split when split > 0 && !line.trimLeft().startsWith('#'))
      line.substring(0, split).trim(): line.substring(split + 1).trim(),
};
