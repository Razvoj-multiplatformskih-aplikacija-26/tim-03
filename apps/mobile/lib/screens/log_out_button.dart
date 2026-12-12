import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:use_cases/use_cases.dart';

/// Signs out: SessionBloc deletes the token on the server and on the device, and the router goes to /login,
/// which then says „Odjavili ste se.“ Without the server it asks first, because signing in again needs the server.
class LogOutButton extends StatelessWidget {
  const LogOutButton({super.key});

  Future<void> _logOut(BuildContext context) async {
    final session = context.read<SessionBloc>();
    if (_offline(context.read<MyOrdersBloc>().state)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Odjaviti se bez veze sa serverom?'),
          content: const Text('Ponovna prijava traži vezu sa serverom.'),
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
