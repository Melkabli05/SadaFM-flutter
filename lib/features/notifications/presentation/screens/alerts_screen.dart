import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/alerts_inbox.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});
  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  int filter = 0;
  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(alertsProvider);
    final visible = ref.watch(visibleAlertsProvider);
    final items =
        visible
            .where(
              (i) =>
                  filter == 0 ||
                  filter == 1 && unread.contains(i) ||
                  filter == 2 && i == 0 ||
                  filter == 3 && i == 1,
            )
            .toList()
          ..sort();
    final filters = {
      0: context.l.all,
      1: context.l.unread,
      2: context.l.rooms,
      3: context.l.social,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.alerts),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.l.moreActions,
            onSelected: (action) async {
              if (action == 'read') {
                ref.read(alertsProvider.notifier).readAll();
              } else if (await confirmAction(
                    context,
                    context.l.clearConfirm,
                    action: context.l.remove,
                    isDestructive: true,
                  ) &&
                  context.mounted) {
                ref.read(visibleAlertsProvider.notifier).clear();
                ScaffoldMessenger.of(context).clearSnackBars();
              }
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                value: 'read',
                enabled: unread.isNotEmpty,
                child: Text(c.l.markRead),
              ),
              PopupMenuItem(
                value: 'clear',
                enabled: visible.isNotEmpty,
                child: Text(c.l.clearHistory),
              ),
            ],
          ),
        ],
      ),
      body: AlertsInbox(
        options: filters,
        value: filter,
        onChanged: (value) => setState(() => filter = value),
        children: [
          const DemoNote(),
          const SizedBox(height: Space.sm),
          if (items.isEmpty)
            EmptyContent(
              icon: Icons.notifications_none,
              text: filter == 1 ? context.l.noUnread : context.l.noAlerts,
              action: filter == 0
                  ? null
                  : TextButton(
                      onPressed: () => setState(() => filter = 0),
                      child: Text(context.l.all),
                    ),
            ),
          for (final i in items)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xs),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SadaRadii.large),
                ),
                tileColor: unread.contains(i)
                    ? context.colors.surfaceContainer
                    : context.colors.surfaceContainerLow,
                leading: SadaAccentIcon(
                  accent: i == 0 ? SadaAccent.ocean : SadaAccent.coral,
                  icon: i == 0 ? Icons.history : Icons.person_add_alt_outlined,
                ),
                title: Semantics(
                  label: unread.contains(i) ? context.l.unread : null,
                  child: Text(
                    'Jilali 2 ${i == 0 ? context.l.hostedRoom : context.l.followedYou}',
                    style: context.text.bodyMedium?.copyWith(
                      fontWeight: unread.contains(i)
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
                subtitle: i == 0
                    ? Text('Spanish practice · ${context.l.roomEnded}')
                    : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (unread.contains(i))
                      Icon(
                        Icons.circle,
                        size: 8,
                        color: context.colors.primary,
                      ),
                    PopupMenuButton<String>(
                      tooltip: context.l.moreActions,
                      onSelected: (action) {
                        if (action == 'read') {
                          unread.contains(i)
                              ? ref.read(alertsProvider.notifier).read(i)
                              : ref.read(alertsProvider.notifier).unread(i);
                        } else {
                          final wasUnread = unread.contains(i);
                          ref.read(visibleAlertsProvider.notifier).remove(i);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(context.l.removed),
                              action: SnackBarAction(
                                label: context.l.undo,
                                onPressed: () {
                                  if (mounted) {
                                    ref
                                        .read(visibleAlertsProvider.notifier)
                                        .restore(i, wasUnread);
                                  }
                                },
                              ),
                            ),
                          );
                        }
                      },
                      itemBuilder: (c) => [
                        PopupMenuItem(
                          value: 'read',
                          child: Text(
                            unread.contains(i)
                                ? c.l.markOneRead
                                : c.l.markUnread,
                          ),
                        ),
                        PopupMenuItem(value: 'remove', child: Text(c.l.remove)),
                      ],
                    ),
                  ],
                ),
                onTap: () => ref.read(alertsProvider.notifier).read(i),
              ),
            ),
        ],
      ),
    );
  }
}
