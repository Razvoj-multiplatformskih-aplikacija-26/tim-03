import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui/ui.dart';

/// Opens [AccountScreen] from the app bars of the two main screens.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Korisnički nalog',
    icon: const Icon(Icons.account_circle_outlined),
    onPressed: () => context.push('/account'),
  );
}

/// Who is signed in, and deleting that account. After the deletion the session ends, so the router goes to /login.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  // Read once: the router opens this screen only while the session is SignedIn, and the deletion ends that state.
  late final User _owner;
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    _owner = (context.read<SessionBloc>().state as SignedIn).user;
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bloc = context.read<AccountDeletionBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Obrisati korisnički nalog?'),
        content: const Text('Brisanje je trajno. Nalog i podaci ne mogu da se vrate.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Odustani')),
          FilledButton(
            style: _destructive(Theme.of(context).colorScheme),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Obriši zauvek'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) bloc.add(AccountDeletionSubmitted(password: _password.text));
  }

  static ButtonStyle _destructive(ColorScheme scheme) =>
      FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<AccountDeletionBloc, AccountDeletionState>(
      listener: (context, state) {
        if (state is AccountDeletionSucceeded) context.read<SessionBloc>().add(const SessionAccountDeleted());
      },
      builder: (context, state) {
        final busy = state is AccountDeletionSubmitting || state is AccountDeletionSucceeded;
        final message = switch (state) {
          AccountDeletionPasswordWrong() => 'Pogrešna lozinka.',
          AccountDeletionRejected(:final error) => error.message,
          AccountDeletionFailed(:final cause) => failureMessage(cause),
          AccountDeletionIdle() || AccountDeletionSubmitting() || AccountDeletionSucceeded() => null,
        };
        return Scaffold(
          appBar: AppBar(title: const Text('Korisnički nalog')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.account_circle_outlined, size: 40),
                    title: Text(_owner.name, style: theme.textTheme.titleLarge),
                    subtitle: Text(_owner.role.label),
                  ),
                  const SizedBox(height: 24),
                  Semantics(header: true, child: Text('Brisanje naloga', style: theme.textTheme.titleLarge)),
                  const SizedBox(height: 12),
                  const _Consequence(
                    icon: Icons.delete_outline,
                    text:
                        'Brišu se Vaše ime, korisničko ime i lozinka, imena ljubimaca, napomene uz naloge za usluge '
                        'i svi Vaši podaci na ovom uređaju.',
                  ),
                  const _Consequence(
                    icon: Icons.event_busy_outlined,
                    text: 'Zakazane usluge koje nisu počele se otkazuju.',
                  ),
                  const _Consequence(
                    icon: Icons.inventory_2_outlined,
                    text: 'Centar čuva usluge i termine bez Vašeg imena, sa vrstom i veličinom ljubimca.',
                  ),
                  const _Consequence(
                    icon: Icons.calendar_month_outlined,
                    text: 'Termini koje ste dodali u kalendar ostaju u njemu dok ih sami ne obrišete.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    enabled: !busy,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (password) => password.isEmpty ? null : _submit(),
                    decoration: const InputDecoration(
                      labelText: 'Lozinka',
                      helperText: 'Unesite je da potvrdite da ste to Vi.',
                    ),
                  ),
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(message, style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    ),
                  const SizedBox(height: 24),
                  ListenableBuilder(
                    listenable: _password,
                    builder: (context, _) => FilledButton(
                      style: _destructive(theme.colorScheme),
                      onPressed: busy || _password.text.isEmpty ? null : _submit,
                      child: busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, semanticsLabel: 'Brisanje u toku'),
                            )
                          : const Text('Obriši nalog'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Consequence extends StatelessWidget {
  const _Consequence({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
