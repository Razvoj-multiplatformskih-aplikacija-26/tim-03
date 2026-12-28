import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui/ui.dart';
import 'package:use_cases/use_cases.dart';

import '../data/fake_center.dart';
import '../dependencies.dart';
import 'account_screen.dart';
import 'connection_status.dart';
import 'log_out_button.dart';
import 'order_queue.dart';

typedef _Group = (String title, List<ServiceOrder> orders);

/// Pull to refresh: the indicator spins until MyOrdersBloc has shown the new data.
Future<void> refreshMyOrders(BuildContext context) {
  final refresh = MyOrdersRefreshed();
  context.read<MyOrdersBloc>().add(refresh);
  return refresh.handled;
}

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  void _showNotice(BuildContext context, MyOrdersLoaded state) {
    final message = switch (state.notice!) {
      // A cancellation is only stored when it waits in the queue: saying it is done would be untrue.
      OrderCancelled(:final order) when state.isWaiting(order) || _offline(state) =>
        'Otkazivanje čeka slanje na server. Biće poslato kada se veza vrati.',
      OrderCancelled() => 'Nalog je otkazan.',
      CancellationRejected(:final error) => error.message,
      CancellationFailed(:final cause) => failureMessage(cause),
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    context.read<MyOrdersBloc>().add(const MyOrdersNoticeAcknowledged());
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MyOrdersBloc>();
    return BlocConsumer<MyOrdersBloc, MyOrdersState>(
      // The notice stays in the state until acknowledged, while fresh data from the feed may arrive in between.
      listenWhen: (previous, current) =>
          current is MyOrdersLoaded &&
          current.notice != null &&
          (previous is! MyOrdersLoaded || previous.notice != current.notice),
      listener: (context, state) => _showNotice(context, state as MyOrdersLoaded),
      builder: (context, state) {
        final petFilter = switch (state) {
          MyOrdersLoaded(:final petFilter) => petFilter,
          MyOrdersSignedOut() || MyOrdersLoading() || MyOrdersFailure() => null,
        };
        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: AppBar(
              title: const TitleWithConnection('Moji nalozi'),
              actions: [
                IconButton(
                  tooltip: 'Osveži',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => bloc.add(const MyOrdersRequested()),
                ),
                const _FakeDataMenu(),
                const AccountButton(),
                const LogOutButton(),
              ],
              bottom: switch (state) {
                MyOrdersLoaded() => TabBar(
                  tabs: [
                    _TabLabel('Aktuelni', count: state.current.length),
                    _TabLabel('Prethodni', count: state.history.length),
                  ],
                ),
                MyOrdersSignedOut() || MyOrdersLoading() || MyOrdersFailure() => null,
              },
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => context.push(petFilter == null ? '/orders/new' : '/orders/new?pet=${petFilter.value}'),
              icon: const Icon(Icons.add),
              label: const Text('Zakaži uslugu'),
            ),
            body: withRejections(state, switch (state) {
              MyOrdersSignedOut() || MyOrdersLoading() => Center(
                child: Semantics(label: 'Učitavanje naloga', child: const CircularProgressIndicator()),
              ),
              MyOrdersFailure(:final cause) => Center(
                child: FailureView(
                  title: 'Nalozi nisu učitani.',
                  cause: cause,
                  onRetry: () => bloc.add(const MyOrdersRequested()),
                ),
              ),
              MyOrdersLoaded(orders: []) => RefreshIndicator(
                onRefresh: () => refreshMyOrders(context),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  children: const [
                    EmptyView(
                      title: 'Nemate naloga.',
                      message: 'Zakažite pansion, kupanje, pregled ili šetnju za svog ljubimca.',
                    ),
                  ],
                ),
              ),
              MyOrdersLoaded() => _LoadedBody(
                state: state,
                filter: state.pets.length < 2
                    ? null
                    : _PetFilter(
                        pets: state.pets,
                        selected: petFilter,
                        onSelected: (id) => bloc.add(MyOrdersPetFilterChanged(id)),
                      ),
              ),
            }),
          ),
        );
      },
    );
  }
}

class _LoadedBody extends StatelessWidget {
  const _LoadedBody({required this.state, required this.filter});

  final MyOrdersLoaded state;
  final Widget? filter;

  @override
  Widget build(BuildContext context) {
    final petFilter = state.petFilter;
    final forPet = petFilter == null ? '' : ' za ljubimca ${state.petById(petFilter)?.name}';
    return TabBarView(
      children: [
        _OrderList(
          key: const PageStorageKey('current'),
          filter: filter,
          groups: _currentGroups(state.current, now: state.now),
          petOf: state.petOf,
          isWaiting: state.isWaiting,
          emptyText: 'Nema aktuelnih naloga$forPet.',
        ),
        _OrderList(
          key: const PageStorageKey('history'),
          filter: filter,
          groups: _historyGroups(state.history),
          petOf: state.petOf,
          isWaiting: state.isWaiting,
          emptyText: 'Nema prethodnih naloga$forPet.',
        ),
      ],
    );
  }
}

List<_Group> _currentGroups(List<ServiceOrder> orders, {required DateTime now}) {
  final weekAhead = now.add(const Duration(days: 7));
  bool isHappening(ServiceOrder order) => order.status is InProgress || order.status is ReadyForPickup;
  final happening = orders.where(isHappening).toList();
  final upcoming = orders.where((order) => !isHappening(order));
  return [
    ('U toku', happening),
    ('Uskoro', upcoming.where((order) => order.period.start.isBefore(weekAhead)).toList()),
    ('Kasnije', upcoming.where((order) => !order.period.start.isBefore(weekAhead)).toList()),
  ];
}

List<_Group> _historyGroups(List<ServiceOrder> orders) => [
  ('Završeni', orders.where((order) => order.status is Completed).toList()),
  ('Otkazani i odbijeni', orders.where((order) => order.status is Rejected || order.status is Cancelled).toList()),
];

class _TabLabel extends StatelessWidget {
  const _TabLabel(this.text, {required this.count});

  final String text;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(999)),
            child: Text('$count', style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSecondaryContainer)),
          ),
        ],
      ),
    );
  }
}

class _PetFilter extends StatelessWidget {
  const _PetFilter({required this.pets, required this.selected, required this.onSelected});

  final List<Pet> pets;
  final PetId? selected;
  final ValueChanged<PetId?> onSelected;

  @override
  Widget build(BuildContext context) {
    final petIcon = Icon(Icons.pets, size: 18, color: Theme.of(context).colorScheme.tertiary);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(label: const Text('Svi'), selected: selected == null, onSelected: (_) => onSelected(null)),
        for (final pet in pets)
          ChoiceChip(
            avatar: petIcon,
            label: Text(pet.name),
            selected: selected == pet.id,
            onSelected: (_) => onSelected(selected == pet.id ? null : pet.id),
          ),
      ],
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({
    super.key,
    required this.filter,
    required this.groups,
    required this.petOf,
    required this.isWaiting,
    required this.emptyText,
  });

  final Widget? filter;
  final List<_Group> groups;
  final Pet? Function(ServiceOrder order) petOf;
  final bool Function(ServiceOrder order) isWaiting;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = this.filter;
    final filled = groups.where((group) => group.$2.isNotEmpty).toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: () => refreshMyOrders(context),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              ?filter,
              if (filled.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Text(
                    emptyText,
                    style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final (title, orders) in filled) ...[
                _SectionTitle(title, count: orders.length),
                for (final order in orders) _OrderTile(order: order, pet: petOf(order), waiting: isWaiting(order)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.pet, required this.waiting});

  final ServiceOrder order;
  final Pet? pet;
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _OrderCard(
        order: order,
        pet: pet,
        waiting: waiting,
        onOpen: () => context.push('/orders/${order.id.value}'),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.pet, required this.waiting, required this.onOpen});

  final ServiceOrder order;
  final Pet? pet;

  /// The order's cancellation is still in the queue on the phone.
  final bool waiting;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final pet = this.pet;
    final start = order.period.start;
    final reason = switch (order.status) {
      Rejected(:final reason) || Cancelled(:final reason) when reason.isNotEmpty => reason,
      _ => null,
    };
    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DateTile(instant: start, today: centerDay(start) == centerDay(now), muted: !order.isActive),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(serviceIcon(order.service), size: 18, color: scheme.primary),
                          const SizedBox(width: 6),
                          Expanded(child: Text(order.service.label, style: theme.textTheme.titleMedium)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 14,
                        runSpacing: 4,
                        children: [
                          if (pet != null) _Detail(icon: Icons.pets, iconColor: scheme.tertiary, text: pet.name),
                          _Detail(
                            icon: order.service.visitLength == null ? Icons.nights_stay_outlined : Icons.schedule,
                            text: timeLabel(order, now: now),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      StatusBadge(status: order.status, service: order.service),
                      if (waiting) ...[const SizedBox(height: 6), const WaitingNote()],
                      if (reason != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          reason,
                          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({required this.instant, this.today = false, this.muted = false});

  final DateTime instant;

  final bool today;

  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (background, foreground) = switch ((today, muted)) {
      (true, _) => (scheme.primary, scheme.onPrimary),
      (false, true) => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      (false, false) => (scheme.secondaryContainer, scheme.onSecondaryContainer),
    };
    final smallStyle = theme.textTheme.labelSmall?.copyWith(color: foreground, letterSpacing: 0.8);
    return Semantics(
      label: capitalize(formatDate(instant)),
      excludeSemantics: true,
      child: Container(
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(formatWeekdayShort(instant).toUpperCase(), style: smallStyle),
            Text(
              '${centerTime(instant).day}',
              style: theme.textTheme.headlineSmall?.copyWith(color: foreground, fontWeight: FontWeight.w700),
            ),
            Text(formatMonthShort(instant).toUpperCase(), style: smallStyle),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.text, this.iconColor});

  final IconData icon;
  final String text;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: iconColor ?? muted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {required this.count});

  final String text;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 0, 10),
      child: MergeSemantics(
        child: Semantics(
          header: true,
          child: Row(
            children: [
              Text(text, style: theme.textTheme.titleMedium),
              const SizedBox(width: 8),
              Text('$count', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FakeDataMenu extends StatelessWidget {
  const _FakeDataMenu();

  void _announce(BuildContext context, String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final orders = context.read<AppDependencies>().orders;
    if (orders is! FakeCenter) return const SizedBox.shrink();
    return PopupMenuButton<void>(
      tooltip: 'Lažni podaci',
      itemBuilder: (_) => [
        PopupMenuItem(
          onTap: () {
            orders.failingRequests = 1;
            _announce(context, 'Sledeći zahtev neće uspeti. Osvežite listu.');
          },
          child: const ListTile(leading: Icon(Icons.cloud_off_outlined), title: Text('Simuliraj grešku')),
        ),
        PopupMenuItem(
          onTap: () {
            orders.emptyResponses = 1;
            _announce(context, 'Sledeći odgovor biće prazan. Osvežite listu.');
          },
          child: const ListTile(leading: Icon(Icons.inbox_outlined), title: Text('Simuliraj prazan odgovor')),
        ),
      ],
    );
  }
}

/// The last refresh could not reach the server, so a change made now goes to the queue.
bool _offline(MyOrdersLoaded state) => switch (state.refreshFailure) {
  RepositoryException(failure: RepositoryFailure.unreachable) => true,
  _ => false,
};
