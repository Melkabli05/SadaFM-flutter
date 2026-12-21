import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_recipient_row.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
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
  ({int filter, String search, bool archived})? _inboxBeforePicker;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _setPickerOpen(bool open) {
    if (open) {
      _inboxBeforePicker = (
        filter: filter,
        search: search,
        archived: showArchived,
      );
    }
    final restore = open ? null : _inboxBeforePicker;
    searchController.text = restore?.search ?? '';
    setState(() {
      filter = open ? 3 : restore?.filter ?? 0;
      search = restore?.search ?? '';
      showArchived = restore?.archived ?? false;
      openSwipeId = null;
      openSwipeSide = null;
    });
    if (!open) _inboxBeforePicker = null;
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
    final hasArchived = s.archived.any(
      (id) => !blocked.contains(id) && !s.declined.contains(id),
    );
    final pickingRecipient = filter == 3;
    final q = search.trim().toLowerCase();
    final nameQuery = pickingRecipient && q.startsWith('@')
        ? q.substring(1)
        : q;
    final matches = demoPeople.where((p) {
      if (blocked.contains(p.id) || s.declined.contains(p.id)) return false;
      final preview = (s.messages[p.id]?.lastOrNull?.text ?? '').toLowerCase();
      if (q.isNotEmpty &&
          !p.name.toLowerCase().contains(nameQuery) &&
          !(pickingRecipient
              ? p.id.contains(nameQuery)
              : preview.contains(q))) {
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

    bool hasRecentChat(String id) =>
        s.messages[id]?.isNotEmpty == true &&
        !s.requests.contains(id) &&
        !s.archived.contains(id);

    void openChat(String id) {
      setState(() {
        openSwipeId = null;
        openSwipeSide = null;
      });
      if (pickingRecipient) _setPickerOpen(false);
      ref.read(chatProvider.notifier).open(id);
      context.push('/chat/$id');
    }

    final recipients = pickingRecipient
        ? [
            if (q.isEmpty)
              (
                context.l.dmRecentChats,
                true,
                matches.where((p) => hasRecentChat(p.id)).toList(),
              ),
            (
              context.l.people,
              false,
              matches
                  .where((p) => q.isNotEmpty || !hasRecentChat(p.id))
                  .toList(),
            ),
          ]
        : null;

    return PopScope(
      canPop: !pickingRecipient,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && pickingRecipient) _setPickerOpen(false);
      },
      child: ChatInboxScaffold(
        pickerAppBar: pickingRecipient
            ? AppBar(
                title: Text(context.l.newChat),
                leading: BackButton(onPressed: () => _setPickerOpen(false)),
              )
            : null,
        onCompose: () => _setPickerOpen(true),
        body: PageBody(
          key: PageStorageKey(
            pickingRecipient ? 'preview-chat-recipients' : 'preview-chat-inbox',
          ),
          topPadding: Space.sm,
          bottomPadding:
              Space.xl +
              (pickingRecipient ? 0 : ChatComposeFab.scrollClearance(context)),
          children: [
            const DemoNote(),
            if (pickingRecipient)
              ChatRecipientSearch(
                fieldKey: const ValueKey('chat-inbox-search'),
                controller: searchController,
                onChanged: (value) => setState(() => search = value),
              )
            else
              ChatInboxControls(
                controller: searchController,
                onSearch: (value) => setState(() => search = value),
                hint: context.l.searchChats,
                filters: [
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
                icon: pickingRecipient
                    ? Icons.search_off
                    : Icons.chat_bubble_outline,
                text: pickingRecipient
                    ? context.l.noPeopleFoundTryShorter
                    : filter == 2
                    ? context.l.noRequests
                    : filter == 1
                    ? context.l.noUnreadChats
                    : context.l.noChats,
              ),
            if (recipients != null) ...[
              for (final (heading, recent, people) in recipients)
                if (people.isNotEmpty) ...[
                  ChatRecipientHeading(heading, recent: recent),
                  for (final (index, person) in people.indexed) ...[
                    if (index > 0) const SizedBox(height: Space.xxs),
                    ChatRecipientRow(
                      name: person.name,
                      username: person.id,
                      recent: recent,
                      avatarUrl: demoAvatarFor(person.name),
                      first: index == 0,
                      last: index == people.length - 1,
                      onTap: () => openChat(person.id),
                    ),
                  ],
                ],
            ] else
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
                      avatarUrl: demoAvatarFor(p.name),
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
                      onTap: () => openChat(p.id),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
