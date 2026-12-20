import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/swipe_action_reveal.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_inbox_row.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_inbox_controls.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';

class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});
  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  int filter = 0;
  String search = '';
  bool showArchived = false;
  final searchController = TextEditingController();
  String? openSwipeId;
  SwipeRevealSide? openSwipeSide;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _setMode(int mode) {
    searchController.clear();
    setState(() {
      filter = mode;
      search = '';
      showArchived = false;
      openSwipeId = null;
      openSwipeSide = null;
    });
  }

  String _previewFor(
    BuildContext context,
    String id,
    List<ChatMessage>? history,
    PreviewChatDraft? draft,
  ) {
    if (draft?.text.trim().isNotEmpty ?? false) {
      return '${context.l.draftSaved}: ${draft!.text.trim()}';
    }
    final last = history?.lastOrNull;
    if (last == null) return '';
    if (last.deleted) return context.l.dmDeleted;
    if (last.roomShare case final share?) {
      final prefix = last.mine ? '${context.l.you}: ' : '';
      return '$prefix🎙️ ${share.title}';
    }
    return last.mine ? '${context.l.you}: ${last.text}' : last.text;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(chatProvider);
    final blocked = ref.watch(blocksProvider);
    final drafts = ref.watch(chatDraftProvider);
    final requestCount = s.requests
        .where((id) => !blocked.contains(id) && !s.declined.contains(id))
        .length;
    final unreadTotal = s.unread
        .where(
          (id) =>
              !blocked.contains(id) &&
              !s.declined.contains(id) &&
              !s.requests.contains(id),
        )
        .fold<int>(0, (sum, id) => sum + s.unreadCountFor(id));
    final hasArchived = s.archived.any(
      (id) => !blocked.contains(id) && !s.declined.contains(id),
    );
    final q = search.trim().toLowerCase();
    final matches = demoPeople.where((p) {
      if (blocked.contains(p.id) || s.declined.contains(p.id)) return false;
      final preview = (s.messages[p.id]?.lastOrNull?.text ?? '').toLowerCase();
      if (q.isNotEmpty &&
          !p.name.toLowerCase().contains(q) &&
          !preview.contains(q)) {
        return false;
      }
      if (filter == 3) return true;
      if (showArchived) return s.archived.contains(p.id);
      if (s.archived.contains(p.id)) return false;
      if (filter == 2) return s.requests.contains(p.id);
      if (!s.messages.containsKey(p.id) || s.requests.contains(p.id)) {
        return false;
      }
      return filter == 0 || s.unread.contains(p.id);
    }).toList();

    // Sort: pinned first (in stable order), then by most recent message time.
    matches.sort((a, b) {
      final pinA = s.pinned.contains(a.id) ? 0 : 1;
      final pinB = s.pinned.contains(b.id) ? 0 : 1;
      if (pinA != pinB) return pinA.compareTo(pinB);
      final tA = s.messages[a.id]?.lastOrNull?.createdAt;
      final tB = s.messages[b.id]?.lastOrNull?.createdAt;
      if (tA == null && tB == null) return 0;
      if (tA == null) return 1;
      if (tB == null) return -1;
      return tB.compareTo(tA);
    });

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(filter == 3 ? context.l.newChat : context.l.chats),
            if (filter != 3 && unreadTotal > 0)
              Text(
                '$unreadTotal unread messages',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        leading: filter == 3 ? BackButton(onPressed: () => _setMode(0)) : null,
        actions: [
          if (filter != 3)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Space.md),
              child: IconButton.filledTonal(
                tooltip: context.l.newChat,
                style: IconButton.styleFrom(
                  shape: SadaShapes.medium,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () => _setMode(3),
                icon: const Icon(Icons.add),
              ),
            ),
        ],
      ),
      body: PageBody(
        topPadding: Space.sm,
        children: [
          const DemoNote(),
          ChatInboxControls(
            controller: searchController,
            onSearch: filter == 3
                ? (value) => setState(() => search = value)
                : null,
            hint: context.l.searchPeople,
            filters: filter == 3
                ? const []
                : [
                    context.l.all,
                    context.l.unread,
                    requestCount > 0
                        ? '${context.l.requests} $requestCount'
                        : context.l.requests,
                  ],
            selected: showArchived ? -1 : filter,
            onSelect: (index) => setState(() {
              showArchived = false;
              filter = index;
              openSwipeId = null;
              openSwipeSide = null;
            }),
          ),
          if (filter != 3 && (hasArchived || showArchived)) ...[
            const SizedBox(height: Space.xs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilterChip(
                avatar: Icon(
                  showArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  size: 18,
                ),
                label: Text(
                  showArchived
                      ? '${context.l.dmArchived} (${s.archived.length})'
                      : '${context.l.dmArchived} (${s.archived.length})',
                ),
                selected: showArchived,
                onSelected: (selected) => setState(() {
                  showArchived = selected;
                  openSwipeId = null;
                  openSwipeSide = null;
                }),
              ),
            ),
          ],
          const SizedBox(height: Space.xs),
          if (matches.isEmpty)
            EmptyContent(
              icon: showArchived
                  ? Icons.archive_outlined
                  : Icons.chat_bubble_outline,
              text: filter == 2
                  ? context.l.noRequests
                  : filter == 1
                  ? context.l.noUnreadChats
                  : context.l.noChats,
            ),
          for (final p in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xs),
              child: SwipeActionReveal(
                key: ValueKey('preview-chat-swipe-${p.id}'),
                enabled: filter != 3 && !s.requests.contains(p.id),
                side: openSwipeId == p.id ? openSwipeSide : null,
                onSideChanged: (side) => setState(() {
                  openSwipeId = side == null ? null : p.id;
                  openSwipeSide = side;
                }),
                leadingActions: [
                  if (!s.archived.contains(p.id))
                    (
                      label: s.pinned.contains(p.id)
                          ? context.l.dmUnpin
                          : context.l.dmPin,
                      icon: s.pinned.contains(p.id)
                          ? Icons.push_pin_outlined
                          : Icons.push_pin,
                      onPressed: () {
                        setState(() {
                          openSwipeId = null;
                          openSwipeSide = null;
                        });
                        ref.read(chatProvider.notifier).togglePin(p.id);
                      },
                    ),
                ],
                actions: [
                  (
                    label: s.muted.contains(p.id)
                        ? context.l.unmute
                        : context.l.mute,
                    icon: s.muted.contains(p.id)
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    onPressed: () {
                      setState(() {
                        openSwipeId = null;
                        openSwipeSide = null;
                      });
                      ref.read(chatProvider.notifier).toggleMute(p.id);
                    },
                  ),
                  (
                    label: s.archived.contains(p.id)
                        ? context.l.dmUnarchive
                        : context.l.dmArchive,
                    icon: s.archived.contains(p.id)
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                    onPressed: () {
                      setState(() {
                        openSwipeId = null;
                        openSwipeSide = null;
                      });
                      ref.read(chatProvider.notifier).toggleArchive(p.id);
                    },
                  ),
                ],
                child: ChatInboxRow(
                  name: p.name,
                  preview: _previewFor(
                    context,
                    p.id,
                    s.messages[p.id],
                    drafts[p.id],
                  ),
                  unread: s.unread.contains(p.id),
                  unreadCount: s.unreadCountFor(p.id),
                  pinned: s.pinned.contains(p.id),
                  request: filter == 2 && !showArchived,
                  muted: s.muted.contains(p.id),
                  time: s.messages[p.id]?.lastOrNull?.createdAt,
                  onTap: () {
                    setState(() {
                      openSwipeId = null;
                      openSwipeSide = null;
                    });
                    ref.read(chatProvider.notifier).open(p.id);
                    context.push('/chat/${p.id}');
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
