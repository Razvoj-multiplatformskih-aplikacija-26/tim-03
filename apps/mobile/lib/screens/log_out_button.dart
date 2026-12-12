import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:use_cases/use_cases.dart';

/// Signs out: SessionBloc deletes the token on the server and on the device, and the router goes to /login,
/// which then says „Odjavili ste se.“ It asks first without the server, because signing in again needs the server,
/// and while cancellations wait in the queue, because they are sent only after the same owner signs in again.
class LogOutButton extends StatelessWidget {
  const LogOutButton({super.key});

  Future<void> _logOut(BuildContext context) async {
    final session = context.read<SessionBloc>();
    final state = context.read<MyOrdersBloc>().state;
    final offline = _offline(state);
    final unsent = switch (state) {
      MyOrdersLoaded(:final pending) => pending.length,
      MyOrdersFailure() || MyOrdersSignedOut() || MyOrdersLoading() => 0,
    };
    if (offline || unsent > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(offline ? 'Odjaviti se bez veze sa serverom?' : 'Odjaviti se?'),
          content: Text(
            [
              if (unsent > 0)
                'Neposlata otkazivanja: $unsent. Ostaju na telefonu i šalju se kada se ponovo prijavite. '
                    'Ne šalju se u ime drugog vlasnika.',
              if (offline) 'Ponovna prijava traži vezu sa serverom.',
            ].join('\n\n'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ostani prijavljen')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Odjavi se')),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    session.add(const SessionLogOutRequested());
  }

  /// The last refresh could not reach the server.
  static bool _offline(MyOrdersState state) => switch (state) {
    MyOrdersLoaded(refreshFailure: RepositoryException(failure: RepositoryFailure.unreachable)) ||
    MyOrdersFailure(cause: RepositoryException(failure: RepositoryFailure.unreachable)) => true,
    MyOrdersLoaded() || MyOrdersFailure() || MyOrdersSignedOut() || MyOrdersLoading() => false,
  };

  @override
  Widget build(BuildContext context) =>
      IconButton(tooltip: 'Odjavi se', icon: const Icon(Icons.logout), onPressed: () => _logOut(context));
}
