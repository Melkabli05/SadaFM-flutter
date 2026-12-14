import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/live_alert_row.dart';

class LiveAlertsView extends StatelessWidget {
  const LiveAlertsView({
    required this.items,
    required this.imageOrigin,
    required this.filter,
    required this.unreadCount,
    required this.busy,
    required this.isLoading,
    required this.isLoadingMore,
    required this.error,
    required this.streamError,
    required this.moreError,
    required this.nextCursor,
    required this.onSetFilter,
    required this.onOpen,
    required this.onOpenProfile,
    required this.onMarkRead,
    required this.onMarkAllRead,
    required this.onRemove,
    required this.onClearHistory,
    required this.onOpenSettings,
    required this.onRetry,
    required this.onRetryStream,
    required this.onLoadMore,
    required this.onEmptyAction,
    super.key,
  });

  final List<InboxItem> items;
  final Uri imageOrigin;
  final NotificationFilter filter;
  final int? unreadCount;
  final bool busy;
  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;
  final Object? streamError;
  final Object? moreError;
  final InboxCursor? nextCursor;
  final ValueChanged<NotificationFilter> onSetFilter;
  final ValueChanged<InboxItem> onOpen;
  final ValueChanged<InboxItem> onOpenProfile;
  final ValueChanged<InboxItem> onMarkRead;
  final VoidCallback onMarkAllRead;
  final ValueChanged<InboxItem> onRemove;
  final VoidCallback onClearHistory;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetry;
  final VoidCallback onRetryStream;
  final VoidCallback onLoadMore;
  final VoidCallback onEmptyAction;

  List<InboxItem> get _filteredItems =>
      items.where((item) => _matchesFilter(item, filter)).toList();

  @override
  Widget build(BuildContext context) {
    final visibleItems = _filteredItems;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.alerts),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.l.moreActions,
            enabled: !busy,
            onSelected: (action) {
              if (action == 'read') onMarkAllRead();
              if (action == 'settings') onOpenSettings();
              if (action == 'clear') onClearHistory();
            },
            itemBuilder: (context) => [
              if ((unreadCount ?? 0) > 0)
                PopupMenuItem(value: 'read', child: Text(context.l.markRead)),
              PopupMenuItem(
                value: 'settings',
                child: Text(context.l.notificationSettings),
              ),
              if (items.isNotEmpty || (unreadCount ?? 0) > 0)
                PopupMenuItem(
                  value: 'clear',
                  child: Text(context.l.clearHistory),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            if (streamError != null)
              RequestFeedback(streamError!, onRetryStream),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<NotificationFilter>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: NotificationFilter.all,
                    label: Text(context.l.all),
                  ),
                  ButtonSegment(
                    value: NotificationFilter.unread,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.l.unread),
                        if ((unreadCount ?? 0) > 0) ...[
                          const SizedBox(width: Space.xs),
                          Badge(label: Text('$unreadCount')),
                        ],
                      ],
                    ),
                  ),
                  ButtonSegment(
                    value: NotificationFilter.live,
                    label: Text(context.l.rooms),
                  ),
                  ButtonSegment(
                    value: NotificationFilter.social,
                    label: Text(context.l.social),
                  ),
                ],
                selected: {filter},
                onSelectionChanged: busy
                    ? null
                    : (values) => onSetFilter(values.first),
              ),
            ),
            const SizedBox(height: Space.md),
            if (error != null && items.isEmpty)
              RequestFeedback(error!, onRetry)
            else if (isLoading && items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.xxl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (visibleItems.isEmpty)
              _buildEmptyState(context)
            else ...[
              for (final item in visibleItems)
                LiveAlertRow(
                  key: ValueKey(item.id),
                  item: item,
                  title: _title(context, item),
                  imageOrigin: imageOrigin,
                  busy: busy,
                  onOpen: () => onOpen(item),
                  onOpenProfile: () => onOpenProfile(item),
                  onMarkRead: () => onMarkRead(item),
                  onRemove: () => onRemove(item),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: Space.md),
                  child: RequestFeedback(error!, onRetry),
                ),
            ],
            if (isLoading && items.isNotEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.sm),
                child: LinearProgressIndicator(),
              ),
            if (moreError != null)
              Padding(
                padding: const EdgeInsets.only(top: Space.md),
                child: RequestFeedback(moreError!, onRetry),
              ),
            if (nextCursor != null)
              Padding(
                padding: const EdgeInsets.only(top: Space.md),
                child: Center(
                  child: OutlinedButton.icon(
                    onPressed: isLoadingMore || busy ? null : onLoadMore,
                    icon: isLoadingMore
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.expand_more),
                    label: Text(context.l.showMore),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final (icon, title, message, action) = switch (filter) {
      NotificationFilter.unread => (
        Icons.done_all,
        context.l.caughtUp,
        '',
        context.l.all,
      ),
      NotificationFilter.live => (
        Icons.headphones,
        context.l.noRoomAlerts,
        context.l.roomAlertsEmpty,
        context.l.browseRooms,
      ),
      NotificationFilter.social => (
        Icons.people_outline,
        context.l.noSocialAlerts,
        context.l.socialAlertsEmpty,
        context.l.findPeople,
      ),
      NotificationFilter.all => (
        Icons.notifications_none,
        context.l.noAlertsYet,
        context.l.activityAlertsEmpty,
        context.l.findPeople,
      ),
    };
    return EmptyContent(
      icon: icon,
      text: title,
      action: Column(
        children: [
          if (message.isNotEmpty) ...[
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: Space.sm),
          ],
          FilledButton.tonal(onPressed: onEmptyAction, child: Text(action)),
        ],
      ),
    );
  }

  String _title(BuildContext context, InboxItem item) {
    final supplied = item.title?.trim();
    if (supplied != null &&
        supplied.isNotEmpty &&
        supplied.toLowerCase() != 'notification') {
      return supplied;
    }
    final actor = item.actor?.trim();
    final name = actor == null || actor.isEmpty ? context.l.someone : actor;
    return switch (item.type) {
      'NEW_FOLLOWER' => context.l.alertFollower(name),
      'HOST_WENT_LIVE' => context.l.alertWentLive(name),
      'ROOM_DIRECT_INVITE' => context.l.alertRoomInvite(name),
      'COMMENT_MENTION' => context.l.alertMention(name),
      'COMMENT_REPLY' => context.l.alertReply(name),
      _ => context.l.alerts,
    };
  }
}

bool _matchesFilter(InboxItem item, NotificationFilter filter) =>
    switch (filter) {
      NotificationFilter.all => true,
      NotificationFilter.unread => !item.read,
      NotificationFilter.live =>
        item.type == 'HOST_WENT_LIVE' || item.type == 'ROOM_DIRECT_INVITE',
      NotificationFilter.social =>
        item.type == 'NEW_FOLLOWER' ||
            item.type == 'COMMENT_MENTION' ||
            item.type == 'COMMENT_REPLY',
    };
