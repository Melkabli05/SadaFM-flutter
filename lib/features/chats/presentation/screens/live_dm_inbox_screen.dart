import 'dart:async';

import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_inbox_row.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/people/data/people_api.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';

class LiveDmInboxScreen extends ConsumerStatefulWidget {
  const LiveDmInboxScreen({super.key});
  @override
  ConsumerState<LiveDmInboxScreen> createState() => _InboxState();
}

class _InboxState extends ConsumerState<LiveDmInboxScreen> {
  DmInboxTab _tab = DmInboxTab.primary;
  final _cursors = <String?>[null];
  String _query = '';
  bool _opening = false;

  void _select(DmInboxTab tab) => setState(() {
    _tab = tab;
    _cursors
      ..clear()
      ..add(null);
    _query = '';
  });

  Future<void> _newChat() async {
    if (_opening) return;
    final member = await showModalBottomSheet<DmPeer>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _RecipientSheet(),
    );
    if (!mounted || member == null) return;
    setState(() => _opening = true);
    try {
      final chat = await ref.read(dmApiProvider).open(member.id);
      if (!mounted) return;
      ref.invalidate(dmInboxProvider);
      context.push('/chat/${Uri.encodeComponent(chat.id)}');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final queries = [
      for (final cursor in _cursors) (tab: _tab, cursor: cursor),
    ];
    final pages = queries
        .map((query) => ref.watch(dmInboxProvider(query)))
        .toList();
    final seen = <String>{};
    final rows = [
      for (final page in pages)
        if (page.asData?.value case final value?)
          for (final item in value.page.items)
            if (seen.add(item.id)) (chat: item, peer: value.peers[item.peerId]),
    ];
    final query = _query.trim().toLowerCase();
    final filtered = rows.where(
      (row) =>
          query.isEmpty ||
          (row.peer?.name.toLowerCase().contains(query) ?? false) ||
          (row.peer?.username?.toLowerCase().contains(query) ?? false) ||
          (row.chat.preview?.toLowerCase().contains(query) ?? false),
    );
    final imageOrigin = Uri.tryParse(
      ref.watch(configurationProvider).userOrigin,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.chats),
        actions: [
          IconButton(
            tooltip: context.l.newChat,
            onPressed: _opening ? null : _newChat,
            icon: const Icon(Icons.edit_square),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _cursors
                ..clear()
                ..add(null);
            });
            final provider = dmInboxProvider((tab: _tab, cursor: null));
            ref.invalidate(provider);
            try {
              await ref.read(provider.future);
            } catch (_) {
              // The page already renders the error and retry action.
            }
          },
          child: PageBody(
            topPadding: Space.sm,
            children: [
              SadaFilterRow(
                children: [
                  for (final (tab, label) in [
                    (DmInboxTab.primary, context.l.all),
                    (DmInboxTab.requests, context.l.requests),
                    (DmInboxTab.archived, context.l.dmArchived),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _tab == tab,
                      onSelected: (_) => _select(tab),
                    ),
                ],
              ),
              if (rows.isNotEmpty) const SizedBox(height: Space.sm),
              if (rows.isNotEmpty)
                TextField(
                  key: ValueKey(_tab),
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: context.l.dmSearchLoaded,
                    isDense: true,
                  ),
                ),
              const SizedBox(height: Space.md),
              for (final row in filtered)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: ChatInboxRow(
                    key: ValueKey('dm-inbox-${row.chat.id}'),
                    name: row.peer?.name ?? context.l.dmUnknownPeer,
                    avatarUrl: row.peer?.avatar,
                    imageOrigin: imageOrigin,
                    preview:
                        row.chat.preview ??
                        (row.chat.incomingRequest
                            ? context.l.messageRequests
                            : context.l.startChat),
                    unread: row.chat.unreadCount > 0,
                    unreadCount: row.chat.unreadCount,
                    muted: row.chat.muted,
                    time: row.chat.lastMessageAt,
                    onTap: () => context.push(
                      '/chat/${Uri.encodeComponent(row.chat.id)}',
                    ),
                  ),
                ),
              if (rows.isEmpty && pages.every((page) => page.hasValue))
                EmptyContent(
                  icon: Icons.chat_bubble_outline,
                  text: _tab == DmInboxTab.requests
                      ? context.l.noRequests
                      : context.l.noChats,
                ),
              if (rows.isNotEmpty && filtered.isEmpty)
                EmptyContent(icon: Icons.search_off, text: context.l.noChats),
              for (final (index, page) in pages.indexed)
                if (page.hasError)
                  RequestFeedback(
                    page.error!,
                    () => ref.invalidate(dmInboxProvider(queries[index])),
                  )
                else if (page.isLoading)
                  const Center(child: CircularProgressIndicator()),
              if (pages.last.asData?.value.page.nextCursor case final cursor?)
                if (!_cursors.contains(cursor))
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _cursors.add(cursor)),
                      child: Text(context.l.showMore),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

final _recipientSearch = FutureProvider.autoDispose
    .family<List<DmPeer>, String>((ref, query) async {
      final people = PeopleApi(ref.watch(userClientProvider));
      // Resolve the account first so its initial loading-to-ready transition
      // cannot repeat the search or temporarily include the current user.
      final ownId = (await ref.watch(memberProfileProvider.future))?.id;
      final response = await people.search(query);
      return (response.data as List)
          .cast<Map<String, dynamic>>()
          .map(DmPeer.fromJson)
          .where((peer) => peer.id != ownId)
          .toList();
    }, retry: (_, _) => null);

class _RecipientSheet extends ConsumerStatefulWidget {
  const _RecipientSheet();
  @override
  ConsumerState<_RecipientSheet> createState() => _RecipientState();
}

class _RecipientState extends ConsumerState<_RecipientSheet> {
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _query.runes.length >= 2
        ? ref.watch(_recipientSearch(_query))
        : null;
    final imageOrigin = Uri.tryParse(
      ref.watch(configurationProvider).userOrigin,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, bounds) => SizedBox(
            height: (MediaQuery.sizeOf(context).height * .70)
                .clamp(0, bounds.maxHeight)
                .toDouble(),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        context.l.newConversation,
                        style: context.text.titleLarge,
                      ),
                      const SizedBox(height: Space.sm),
                      TextField(
                        key: const ValueKey('dm-recipient-search'),
                        autofocus: true,
                        maxLength: 50,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: context.l.search,
                          counterText: '',
                          isDense: true,
                        ),
                        onChanged: (value) {
                          _debounce?.cancel();
                          _debounce = Timer(
                            const Duration(milliseconds: 250),
                            () {
                              if (mounted) {
                                setState(() => _query = value.trim());
                              }
                            },
                          );
                        },
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                  ),
                ),
                if (result == null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(Space.lg),
                      child: Text(context.l.dmSearchPeopleHint),
                    ),
                  )
                else
                  result.when(
                    loading: () => const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.lg),
                        child: RequestFeedback(
                          error,
                          () => ref.invalidate(_recipientSearch(_query)),
                        ),
                      ),
                    ),
                    data: (peers) => peers.isEmpty
                        ? SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(Space.lg),
                              child: Text(context.l.empty),
                            ),
                          )
                        : SliverList.builder(
                            itemCount: peers.length,
                            itemBuilder: (context, index) {
                              final peer = peers[index];
                              return ListTile(
                                leading: PersonAvatar(
                                  peer.name,
                                  imageUrl: peer.avatar,
                                  imageOrigin: imageOrigin,
                                ),
                                title: Text(peer.name),
                                subtitle: peer.username == null
                                    ? null
                                    : Text(peer.username!),
                                onTap: () => Navigator.pop(context, peer),
                              );
                            },
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
