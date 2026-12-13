import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui/ui.dart';
import 'package:use_cases/use_cases.dart';

import '../dependencies.dart';

/// An app bar title with the [ConnectionStatus] line under it.
class TitleWithConnection extends StatelessWidget {
  const TitleWithConnection(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [Text(title), const ConnectionStatus()],
  );
}

/// A line under the screen's title: whether the orders shown come straight from the server or from the device, and
/// since when.
class ConnectionStatus extends StatelessWidget {
  const ConnectionStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final clock = context.read<AppDependencies>().clock;
    return BlocBuilder<MyOrdersBloc, MyOrdersState>(
      buildWhen: (previous, current) => _connection(previous) != _connection(current),
      builder: (context, state) => _ConnectionLine(state: state, now: clock.now()),
    );
  }
}

(DateTime?, Object?) _connection(MyOrdersState state) => switch (state) {
  MyOrdersLoaded(:final refreshedAt, :final refreshFailure) => (refreshedAt, refreshFailure),
  MyOrdersFailure(:final cause) => (null, cause),
  MyOrdersSignedOut() || MyOrdersLoading() => (null, null),
};

class _ConnectionLine extends StatelessWidget {
  const _ConnectionLine({required this.state, required this.now});

  final MyOrdersState state;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.statusColors;
    final (refreshedAt, failure) = _connection(state);
    final when = switch (refreshedAt) {
      null => null,
      final at when centerDay(at) == centerDay(now) => formatTime(at),
      final at => formatDateAndTime(at),
    };
    final lastContact = when == null ? null : 'poslednja veza $when';
    final (color, label) = switch (failure) {
      null when refreshedAt == null => (theme.colorScheme.onSurfaceVariant, 'Povezivanje…'),
      // The time of the last successful refresh shows also while online: the data is as old as that.
      null => (colors.confirmed.foreground, ['Na mreži', if (when != null) 'osveženo $when'].join(' · ')),
      RepositoryException(failure: RepositoryFailure.unreachable) => (
        colors.rejected.foreground,
        ['Van mreže', ?lastContact].join(' · '),
      ),
      RepositoryException(failure: RepositoryFailure.serverError) => (
        colors.pending.foreground,
        ['Greška na serveru', ?lastContact].join(' · '),
      ),
      _ => (colors.pending.foreground, ['Osvežavanje nije uspelo', ?lastContact].join(' · ')),
    };
    final details = [
      if (failure != null) failureMessage(failure) else '$label.',
      if (refreshedAt != null) 'Poslednje osveženje: ${formatDateAndTime(refreshedAt)}.',
    ].join(' ');
    return Semantics(
      container: true,
      liveRegion: true,
      label: details,
      child: ExcludeSemantics(
        child: Tooltip(
          message: details,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
