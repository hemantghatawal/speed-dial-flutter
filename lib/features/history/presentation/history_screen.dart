import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:intl/intl.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';
import 'package:speed_dial/core/widgets/empty_state.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/calling/presentation/call_helpers.dart';
import 'package:speed_dial/features/history/application/history_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_actions_sheet.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('History'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.history), text: 'Recent'),
              Tab(icon: Icon(Icons.leaderboard_outlined), text: 'Most called'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _HistoryList(
              provider: recentlyCalledProvider,
              emptyMessage: 'Calls you make from Speed Dial will show up here.',
              subtitleBuilder: (c) => c.lastCalledAt == null
                  ? ''
                  : DateFormat.yMMMd().add_jm().format(c.lastCalledAt!),
            ),
            _HistoryList(
              provider: mostCalledProvider,
              emptyMessage: 'Your most called contacts will rank here.',
              subtitleBuilder: (c) =>
                  '${c.callCount} call${c.callCount == 1 ? '' : 's'}',
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryList extends ConsumerWidget {
  const _HistoryList({
    required this.provider,
    required this.emptyMessage,
    required this.subtitleBuilder,
  });

  final ProviderListenable<AsyncValue<List<SpeedDialContact>>> provider;
  final String emptyMessage;
  final String Function(SpeedDialContact) subtitleBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contacts = ref.watch(provider);
    return contacts.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(error: e),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.call_outlined,
            title: 'No calls yet',
            message: emptyMessage,
          );
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, index) {
            final contact = list[index];
            return ListTile(
              leading:
                  ContactAvatar(displayName: contact.shownName, radius: 22),
              title: Text(contact.shownName),
              subtitle: Text(subtitleBuilder(contact)),
              trailing: IconButton(
                icon: Icon(Icons.call,
                    color: Theme.of(context).colorScheme.primary),
                onPressed: () => performCall(context, ref, contact),
              ),
              onTap: () => performCall(context, ref, contact),
              onLongPress: () => showContactActionsSheet(context, ref, contact),
            );
          },
        );
      },
    );
  }
}
