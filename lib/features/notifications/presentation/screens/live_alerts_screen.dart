import 'dart:async';

import 'package:go_router/go_router.dart';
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
  Future<void> change(
    Future<void> Function(NotificationsApi) operation, {
    bool cleared = false,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await operation(NotificationsApi(ref.read(userClientProvider)));
      if (cleared && mounted) {
        setState(() => cursors.removeRange(1, cursors.length));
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
        setState(() => busy = false);
      }
    }
  }

  Future<void> remove([InboxItem? item]) async {
    if (busy) return;
    final approved = await confirmAction(
      context,
      item == null ? context.l.clearConfirm : context.l.removeAlertConfirm,
      action: context.l.remove,
    );
    if (!approved || !mounted) return;
    await change(
      (api) => item == null
          ? api.clearNotifications(NotificationFilter.all)
          : api.removeNotification(item.id),
      cleared: item == null,
    );
  }

  String title(BuildContext c, InboxItem item) {
    final supplied = item.title?.trim();
    if (supplied != null &&
        supplied.isNotEmpty &&
        supplied.toLowerCase() != 'notification') {
      return supplied;
    }
    final actor = item.actor?.trim();
    final name = actor == null || actor.isEmpty ? c.l.someone : actor;
    return switch (item.type) {
      'NEW_FOLLOWER' => c.l.alertFollower(name),
      'HOST_WENT_LIVE' => c.l.alertWentLive(name),
      'ROOM_DIRECT_INVITE' => c.l.alertRoomInvite(name),
      'COMMENT_MENTION' => c.l.alertMention(name),
      'COMMENT_REPLY' => c.l.alertReply(name),
      _ => c.l.alerts,
    };
  }

  @override
  Widget build(BuildContext c) {
    final count = ref.watch(unreadCountProvider).asData?.value;
    final hasItems =
        ref.watch(inboxPageProvider(null)).asData?.value.isNotEmpty == true;
    final seen = <String>{};
    return Scaffold(
      appBar: AppBar(
        title: Text(c.l.alerts),
        actions: [
          if (hasItems || (count ?? 0) > 0)
            PopupMenuButton<String>(
              enabled: !busy,
              onSelected: (action) {
                if (action == 'read') {
                  unawaited(change((api) => api.readAll()));
                } else {
                  unawaited(remove());
                }
              },
              itemBuilder: (c) => [
                if ((count ?? 0) > 0)
                  PopupMenuItem(value: 'read', child: Text(c.l.markRead)),
                if (hasItems)
                  PopupMenuItem(value: 'clear', child: Text(c.l.clearHistory)),
              ],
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
                            title: Text(
                              title(c, item),
                              style: item.read ? null : c.text.titleMedium,
                            ),
                            onTap:
                                busy || (item.destination == null && item.read)
                                ? null
                                : () {
                                    if (!item.read) {
                                      unawaited(
                                        change((api) => api.read(item.id)),
                                      );
                                    }
                                    final location = item.destination;
                                    if (location != null) c.push(location);
                                  },
                            subtitle: item.body == null
                                ? null
                                : Text(item.body!),
                            trailing: PopupMenuButton<String>(
                              enabled: !busy,
                              onSelected: (action) {
                                if (action == 'read') {
                                  unawaited(change((api) => api.read(item.id)));
                                } else {
                                  unawaited(remove(item));
                                }
                              },
                              itemBuilder: (c) => [
                                if (!item.read)
                                  PopupMenuItem(
                                    value: 'read',
                                    child: Text(c.l.markOneRead),
                                  ),
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Text(c.l.remove),
                                ),
                              ],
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
