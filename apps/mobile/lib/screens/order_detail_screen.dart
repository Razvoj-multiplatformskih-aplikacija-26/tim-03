import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui/ui.dart';
import 'package:use_cases/use_cases.dart';

import 'connection_status.dart';
import 'order_queue.dart';

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.id});

  final OrderId id;

  // An opened calendar is the answer itself, so only the cases where nothing opened get a message.
  void _showCalendarNotice(BuildContext context, OrderCalendarState state) {
    final message = switch (state) {
      OrderCalendarFinished(outcome: CalendarOutcome.notSupported || CalendarOutcome.unknown) =>
        'Kalendar nije dostupan na ovom uređaju.',
      OrderCalendarFailed() => 'Termin nije dodat. Pokušajte ponovo.',
      _ => null,
    };
    if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionBloc>().state;
    return BlocListener<OrderCalendarBloc, OrderCalendarState>(
      listener: _showCalendarNotice,
      child: BlocBuilder<MyOrdersBloc, MyOrdersState>(
        builder: (context, state) => switch (state) {
          MyOrdersSignedOut() || MyOrdersLoading() => const _Loading(),
          MyOrdersFailure() => const _NotFound(),
          MyOrdersLoaded() => switch (state.byId(id)) {
            final order? when session is SignedIn && AccessPolicy.canView(session.user, order) => _DetailBody(
              order: order,
              state: state,
            ),
            _ => const _NotFound(),
          },
        },
      ),
    );
  }
}

Future<void> confirmAndCancel(BuildContext context, ServiceOrder order, {required Pet? pet}) async {
  final bloc = context.read<MyOrdersBloc>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Otkazati nalog?'),
      content: Text(
        '${order.service.label}${pet == null ? '' : ' za ljubimca ${pet.name}'}, ${periodLabel(order)}. '
        'Otkazivanje ne može da se poništi.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Odustani')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Da, otkaži')),
      ],
    ),
  );
  if (confirmed != true) return;
  bloc.add(OrderCancellationRequested(order.id, reason: 'Otkazano u aplikaciji.'));
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.order, required this.state});

  final ServiceOrder order;
  final MyOrdersLoaded state;

  Widget? _cancelBar(BuildContext context) {
    if (state.isCancelling(order)) return const _CancelBar(onCancel: null, busy: true);
    if (state.canCancel(order)) {
      return _CancelBar(
        onCancel: state.isBusy ? null : () => confirmAndCancel(context, order, pet: state.petOf(order)),
      );
    }
    if (state.isTooLateToCancel(order)) {
      return _CancelBar(onCancel: null, hint: const CancellationTooLate(notice: cancellationNotice).message);
    }
    return null;
  }

  List<_DetailRow> _periodRows() {
    final period = order.period;
    return switch (order.service.visitLength) {
      null => [
        _DetailRow(icon: Icons.login, label: 'Predaja', value: capitalize(formatDateAndTime(period.start))),
        _DetailRow(icon: Icons.logout, label: 'Preuzimanje', value: capitalize(formatDateAndTime(period.end))),
        _DetailRow(icon: Icons.nights_stay_outlined, label: 'Boravak', value: nightsLabel(nightsOf(period))),
      ],
      final length => [
        _DetailRow(
          icon: Icons.event_outlined,
          label: 'Termin',
          value: '${capitalize(formatDate(period.start))}, ${formatTime(period.start)}–${formatTime(period.end)}',
        ),
        _DetailRow(icon: Icons.schedule_outlined, label: 'Trajanje', value: durationLabel(length)),
      ],
    };
  }

  // The owner does not see who on the staff is assigned, only that someone is.
  List<_DetailRow> _assignmentRows() => [
    if (order.assigneeId != null)
      _DetailRow(icon: Icons.badge_outlined, label: order.service.performer?.label ?? 'Izvršilac', value: 'Dodeljen'),
  ];

  List<_DetailRow> _statusRows() {
    final isWalk = order.service == ServiceType.walk;
    return switch (order.status) {
      Pending() => const [],
      Confirmed(:final at) => [
        _DetailRow(icon: Icons.check_circle_outline, label: 'Potvrđen', value: capitalize(formatDateAndTime(at))),
      ],
      InProgress(:final at) => [
        _DetailRow(
          icon: Icons.pets,
          label: isWalk ? 'Šetač preuzeo ljubimca' : 'Ljubimac primljen',
          value: capitalize(formatDateAndTime(at)),
        ),
      ],
      ReadyForPickup(:final at) => [
        _DetailRow(
          icon: Icons.home_outlined,
          label: isWalk ? 'Vraćen vlasniku' : 'Spreman za preuzimanje',
          value: capitalize(formatDateAndTime(at)),
        ),
      ],
      Completed(:final at) => [
        _DetailRow(icon: Icons.task_alt, label: 'Završen', value: capitalize(formatDateAndTime(at))),
      ],
      Rejected(:final reason, :final at) => [
        _DetailRow(
          icon: Icons.block,
          label: 'Odbijen',
          value: reason.isEmpty ? capitalize(formatDateAndTime(at)) : reason,
        ),
      ],
      Cancelled(:final reason, :final at) => [
        _DetailRow(
          icon: Icons.cancel_outlined,
          label: 'Otkazan',
          value: reason.isEmpty ? capitalize(formatDateAndTime(at)) : reason,
        ),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pet = state.petOf(order);
    final calendar = context.watch<OrderCalendarBloc>();
    final note = order.note;
    final rows = [
      if (pet != null)
        _DetailRow(icon: Icons.pets_outlined, label: 'Ljubimac', value: '${pet.name} · ${pet.description}'),
      ..._periodRows(),
      ..._assignmentRows(),
      if (note != null) _DetailRow(icon: Icons.notes_outlined, label: 'Napomena', value: note.text),
      ..._statusRows(),
      _DetailRow(
        icon: Icons.edit_calendar_outlined,
        label: 'Poslat',
        value: capitalize(formatDateAndTime(order.createdAt)),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const TitleWithConnection('Nalog')),
      body: withRejections(
        state,
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ServiceAvatar(service: order.service, size: 56),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(order.service.label, style: theme.textTheme.headlineMedium),
                          ),
                          if (pet != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              pet.name,
                              style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                          const SizedBox(height: 10),
                          StatusBadge(status: order.status, service: order.service),
                          if (state.isWaiting(order)) ...[const SizedBox(height: 8), const WaitingNote()],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Card(
                  child: Column(
                    children: [
                      for (final (index, row) in rows.indexed) ...[
                        if (index > 0) const Divider(indent: 16, endIndent: 16),
                        row,
                      ],
                    ],
                  ),
                ),
                if (calendar.offersFor(order)) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: calendar.state is OrderCalendarAdding
                          ? null
                          : () => calendar.add(OrderCalendarRequested(order, pet: pet)),
                      icon: const Icon(Icons.event_available_outlined),
                      label: const Text('Dodaj u kalendar'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _cancelBar(context),
    );
  }
}

class _CancelBar extends StatelessWidget {
  const _CancelBar({required this.onCancel, this.hint, this.busy = false});

  final VoidCallback? onCancel;
  final String? hint;

  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hint = this.hint;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hint != null) ...[
                Text(
                  hint,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                onPressed: onCancel,
                icon: busy
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Icon(Icons.close),
                label: Text(busy ? 'Otkazivanje…' : 'Otkaži nalog'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      subtitle: Text(value, style: theme.textTheme.titleMedium),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TitleWithConnection('Nalog')),
      body: Center(child: Text(const NotFound().message, style: Theme.of(context).textTheme.titleLarge)),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TitleWithConnection('Nalog')),
      body: Center(
        child: Semantics(label: 'Učitavanje naloga', child: const CircularProgressIndicator()),
      ),
    );
  }
}
