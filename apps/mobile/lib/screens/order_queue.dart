import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui/ui.dart';
import 'package:use_cases/use_cases.dart';

/// Under an order whose cancellation is still in the queue on the phone.
class WaitingNote extends StatelessWidget {
  const WaitingNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.statusColors.pending.foreground;
    return Row(
      children: [
        Icon(Icons.schedule_send_outlined, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text('Otkazivanje čeka slanje na server.', style: theme.textTheme.bodySmall?.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// One bar for every cancellation the server refused, oldest first. It stays, even after the app is closed, until
/// the owner presses „U redu“.
class RejectedChanges extends StatelessWidget {
  const RejectedChanges({super.key, required this.state});

  final MyOrdersLoaded state;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final rejection in state.rejections)
        _RejectionBar(rejection: rejection, order: state.byId(rejection.orderId)),
    ],
  );
}

class _RejectionBar extends StatelessWidget {
  const _RejectionBar({required this.rejection, required this.order});

  final RejectedChange rejection;
  final ServiceOrder? order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = theme.statusColors.rejected;
    final order = this.order;
    final which = order == null ? '' : ' (${order.service.label}, ${formatShortDate(order.period.start)})';
    final message =
        'Server nije prihvatio ${_changeName(rejection.intended)}$which. ${_reason(rejection.reason)} '
        'Prikazano je stanje sa servera.';
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        color: tone.background,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline, color: tone.foreground),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: tone.foreground)),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(foregroundColor: tone.foreground),
                  onPressed: () => context.read<MyOrdersBloc>().add(MyOrdersRejectionAcknowledged(rejection.key)),
                  child: const Text('U redu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _changeName(OrderStatus intended) => switch (intended) {
  Cancelled() => 'otkazivanje',
  Confirmed() => 'potvrdu',
  Rejected() => 'odbijanje',
  Pending() || InProgress() || ReadyForPickup() || Completed() => 'promenu',
};

/// What happened on the server, without saying who on the staff did it.
String _reason(DomainError? reason) => switch (reason) {
  null => 'Server nije prihvatio zahtev.',
  InvalidTransition(from: Rejected()) => 'Nalog je u međuvremenu odbijen.',
  InvalidTransition(from: Completed()) => 'Nalog je u međuvremenu završen.',
  InvalidTransition(from: InProgress() || ReadyForPickup()) => 'Usluga je u međuvremenu počela.',
  final reason => reason.message,
};

/// The bars for refused changes stay above whatever the screen shows, so the owner learns of a refusal on any
/// screen that reads the orders, not only on the list.
Widget withRejections(MyOrdersState state, Widget body) => switch (state) {
  MyOrdersLoaded(rejections: [_, ...]) => Column(
    children: [
      RejectedChanges(state: state),
      Expanded(child: body),
    ],
  ),
  _ => body,
};
