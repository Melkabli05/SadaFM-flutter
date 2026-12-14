import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/notifications/data/notifications_api.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';
import 'package:sadafm_mobile/features/notifications/presentation/widgets/live_alerts_view.dart';

class LiveAlertsScreen extends ConsumerStatefulWidget {
  const LiveAlertsScreen({super.key});

  @override
  ConsumerState<LiveAlertsScreen> createState() => _AlertsState();
}

class _AlertsState extends ConsumerState<LiveAlertsScreen>
    with RestorationMixin {
  final List<InboxCursor?> _cursors = [null];
  final RestorableString _filter = RestorableString('all');
  bool _busy = false;

  @override
  String? get restorationId => 'live_alerts';

  NotificationFilter get _selectedFilter => switch (_filter.value) {
    'unread' => NotificationFilter.unread,
    'live' => NotificationFilter.live,
    'social' => NotificationFilter.social,
    _ => NotificationFilter.all,
  };

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_filter, 'filter');
    if (!NotificationFilter.values.any(
      (filter) => filter.name == _filter.value,
    )) {
      _filter.value = NotificationFilter.all.name;
    }
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  Future<void> _change(
    Future<void> Function(LiveInboxActions) operation, {
    bool cleared = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await operation(ref.read(liveInboxActionsProvider));
      if (cleared && mounted) {
        setState(() => _cursors.removeRange(1, _cursors.length));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(inboxPageProvider);
        ref.invalidate(unreadCountProvider);
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _remove(InboxItem item) async {
    if (_busy) return;
    final approved = await confirmAction(
      context,
      context.l.removeAlertConfirm,
      action: context.l.remove,
      isDestructive: true,
    );
    if (!approved || !mounted) return;
    await _change((actions) => actions.remove(item.id));
  }

  Future<void> _clearHistory() async {
    if (_busy) return;
    final filter = _selectedFilter;
    final approved = await confirmAction(
      context,
      filter == NotificationFilter.all
          ? context.l.clearConfirm
          : context.l.clearFilteredAlertsConfirm,
      action: context.l.remove,
      isDestructive: true,
    );
    if (!approved || !mounted) return;
    await _change((actions) => actions.clearAll(filter), cleared: true);
  }

  void _retry() {
    for (final cursor in _cursors) {
      ref.invalidate(inboxPageProvider(cursor));
    }
    ref.invalidate(unreadCountProvider);
  }

  void _loadMore(InboxCursor cursor) {
    if (_cursors.contains(cursor)) return;
    setState(() => _cursors.add(cursor));
  }

  void _openItem(InboxItem item) {
    if (!item.read) unawaited(_change((actions) => actions.read(item.id)));
    final destination = item.destination;
    if (destination != null) context.push(destination);
  }

  void _openEmptyAction() {
    switch (_selectedFilter) {
      case NotificationFilter.unread:
        _setFilter(NotificationFilter.all);
      case NotificationFilter.live:
        context.go('/rooms');
      case NotificationFilter.all || NotificationFilter.social:
        context.go('/people');
    }
  }

  void _setFilter(NotificationFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() => _filter.value = filter.name);
  }

  @override
  Widget build(BuildContext context) {
    final pageStates = [
      for (final cursor in _cursors) ref.watch(inboxPageProvider(cursor)),
    ];
    final items = <InboxItem>[];
    final seen = <String>{};
    for (final state in pageStates) {
      for (final item in state.asData?.value.items ?? const <InboxItem>[]) {
        if (seen.add(item.id)) items.add(item);
      }
    }

    Object? moreError;
    var isLoadingMore = false;
    InboxCursor? nextCursor;
    for (final state in pageStates.skip(1)) {
      if (state.hasError) moreError = state.error;
      isLoadingMore = isLoadingMore || state.isLoading;
    }
    for (final state in pageStates) {
      nextCursor = state.asData?.value.next ?? nextCursor;
    }
    final loadMoreCursor = nextCursor;

    final stream = ref.watch(inboxEventsProvider);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    return LiveAlertsView(
      items: items,
      imageOrigin: imageOrigin,
      filter: _selectedFilter,
      unreadCount: ref.watch(unreadCountProvider).asData?.value,
      busy: _busy,
      isLoading: pageStates.any((state) => state.isLoading),
      isLoadingMore: isLoadingMore,
      error: pageStates.first.hasError ? pageStates.first.error : null,
      streamError: stream.hasError ? stream.error : null,
      moreError: moreError,
      nextCursor: nextCursor,
      onSetFilter: _setFilter,
      onOpen: _openItem,
      onOpenProfile: (item) {
        final actorId = item.actorId;
        if (actorId != null) {
          context.push('/people/${Uri.encodeComponent(actorId)}');
        }
      },
      onMarkRead: (item) =>
          unawaited(_change((actions) => actions.read(item.id))),
      onMarkAllRead: () => unawaited(_change((actions) => actions.readAll())),
      onRemove: (item) => unawaited(_remove(item)),
      onClearHistory: () => unawaited(_clearHistory()),
      onOpenSettings: () => context.push('/settings'),
      onRetry: _retry,
      onRetryStream: () => ref.invalidate(inboxEventsProvider),
      onLoadMore: () {
        if (loadMoreCursor != null) _loadMore(loadMoreCursor);
      },
      onEmptyAction: _openEmptyAction,
    );
  }
}
