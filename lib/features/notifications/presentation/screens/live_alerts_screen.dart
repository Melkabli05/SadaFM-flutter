import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';

class LiveAlertsScreen extends ConsumerStatefulWidget {
  const LiveAlertsScreen({super.key});
  @override
  ConsumerState<LiveAlertsScreen> createState() => _AlertsState();
}

class _AlertsState extends ConsumerState<LiveAlertsScreen> {
  final cursors = <InboxCursor?>[null];
  bool busy = false;
  Future<void> read([String? id]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final api = NotificationsApi(ref.read(userClientProvider));
      if (id == null) {
        await api.readAll();
      } else {
        await api.read(id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(requestMessage(context, e))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(inboxPageProvider);
        ref.invalidate(unreadCountProvider);
        setState(() {
          busy = false;
          cursors.removeWhere((c) => c != null);
        });
      }
    }
  }

  @override
  Widget build(BuildContext c) {
    final count = ref.watch(unreadCountProvider).asData?.value;
    final seen = <String>{};
    return Scaffold(
      appBar: AppBar(
        title: Text(c.l.alerts),
        actions: [
          if ((count ?? 0) > 0)
            TextButton(
              onPressed: busy ? null : () => read(),
              child: Text(c.l.markRead),
            ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            if (ref.watch(inboxEventsProvider).hasError)
              RequestFeedback(
                ref.watch(inboxEventsProvider).error!,
                () => ref.invalidate(inboxEventsProvider),
              ),
            for (final key in cursors)
              ref
                  .watch(inboxPageProvider(key))
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => RequestFeedback(
                      e,
                      () => ref.invalidate(inboxPageProvider(key)),
                    ),
                    data: (items) => Column(
                      children: [
                        if (key == null && items.isEmpty)
                          EmptyContent(
                            icon: Icons.notifications_none,
                            text: c.l.noAlerts,
                          ),
                        for (final item in items.where((n) => seen.add(n.id)))
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              item.read
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                              color: item.read ? null : c.colors.primary,
                            ),
                            title: Text(item.title ?? item.actor ?? c.l.alerts),
                            subtitle: item.body == null
                                ? null
                                : Text(item.body!),
                            trailing: item.read
                                ? null
                                : IconButton(
                                    tooltip: c.l.markOneRead,
                                    onPressed: busy
                                        ? null
                                        : () => read(item.id),
                                    icon: const Icon(Icons.done),
                                  ),
                          ),
                        if (key == cursors.last && items.length == 20)
                          TextButton(
                            onPressed: () => setState(
                              () => cursors.add((
                                time: items.last.createdAt,
                                id: items.last.id,
                              )),
                            ),
                            child: Text(c.l.showMore),
                          ),
                      ],
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
