import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ui/ui.dart';

import 'account_screen.dart';
import 'connection_status.dart';
import 'log_out_button.dart';
import 'my_orders_screen.dart' show refreshMyOrders;
import 'order_queue.dart';

class PetsScreen extends StatelessWidget {
  const PetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const TitleWithConnection('Moji ljubimci'),
        actions: const [AccountButton(), LogOutButton()],
      ),
      body: BlocBuilder<MyOrdersBloc, MyOrdersState>(
        builder: (context, state) => switch (state) {
          MyOrdersSignedOut() || MyOrdersLoading() => Center(
            child: Semantics(label: 'Učitavanje ljubimaca', child: const CircularProgressIndicator()),
          ),
          MyOrdersFailure(:final cause) => Center(
            child: FailureView(
              title: 'Ljubimci nisu učitani.',
              cause: cause,
              onRetry: () => context.read<MyOrdersBloc>().add(const MyOrdersRequested()),
            ),
          ),
          MyOrdersLoaded(:final pets) => withRejections(
            state,
            RefreshIndicator(
              onRefresh: () => refreshMyOrders(context),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (pets.isEmpty) const EmptyView(title: 'Nemate ljubimaca.'),
                      for (final pet in pets)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _PetCard(pet: pet, activeOrders: _activeOrders(state, pet)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        },
      ),
    );
  }
}

int _activeOrders(MyOrdersState state, Pet pet) => switch (state) {
  MyOrdersLoaded(:final orders) => orders.where((order) => order.petId == pet.id && order.isActive).length,
  MyOrdersSignedOut() || MyOrdersLoading() || MyOrdersFailure() => 0,
};

class _PetCard extends StatelessWidget {
  const _PetCard({required this.pet, required this.activeOrders});

  final Pet pet;
  final int activeOrders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mutedStyle = theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MergeSemantics(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: scheme.tertiaryContainer,
                    child: Icon(Icons.pets, color: scheme.onTertiaryContainer),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pet.name, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(pet.description, style: mutedStyle),
                        const SizedBox(height: 2),
                        Text(activeOrdersLabel(activeOrders), style: mutedStyle),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => context.push('/orders/new?pet=${pet.id.value}'),
                icon: const Icon(Icons.add),
                label: Text('Zakaži za ljubimca ${pet.name}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
