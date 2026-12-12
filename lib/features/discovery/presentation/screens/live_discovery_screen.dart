import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/open_room_sheet.dart';

class LiveDiscoveryScreen extends ConsumerStatefulWidget {
  const LiveDiscoveryScreen({super.key});
  @override
  ConsumerState<LiveDiscoveryScreen> createState() => _DiscoveryState();
}

class _DiscoveryState extends ConsumerState<LiveDiscoveryScreen>
    with RestorationMixin {
  final RestorableTextEditingController _searchController =
      RestorableTextEditingController();
  final RestorableString _query = RestorableString('');
  final RestorableDouble _scrollOffset = RestorableDouble(0);
  final ScrollController _scrollController = ScrollController();
  final Map<String, ListedRoom> _pageRooms = {};
  final Set<String> _closedRoomIds = {};
  String? _afterCreatedAt, _afterId;
  bool _hasNext = false, _loadingPage = false, _loadingMore = false;
  bool _restoreScrollAfterLoad = false;
  Object? _pageError;

  @override
  String? get restorationId => 'live_discovery';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_searchController, 'search_controller');
    registerForRestoration(_query, 'search_query');
    registerForRestoration(_scrollOffset, 'scroll_offset');
    _query.value = _searchController.value.text.trim().toLowerCase();
    _restoreScrollAfterLoad = _scrollOffset.value > 0;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _query.dispose();
    _scrollOffset.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _captureScrollOffset() {
    if (_restoreScrollAfterLoad || !_scrollController.hasClients) return;
    _scrollOffset.value = _scrollController.position.pixels;
  }

  void _restoreScrollOffsetAfterLoad() {
    if (!_restoreScrollAfterLoad) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      final offset = _scrollOffset.value
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      _scrollController.jumpTo(offset);
      _restoreScrollAfterLoad = false;
    });
  }

  Future<void> _createRoom(BuildContext context) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const OpenRoomSheet(),
    );
    if (id != null && context.mounted) {
      context.push('/room/${Uri.encodeComponent(id)}');
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_captureScrollOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadFirstPage();
    });
  }

  Future<void> _loadFirstPage() async {
    if (_loadingPage) return;
    setState(() {
      _loadingPage = true;
      _pageError = null;
    });
    try {
      final page = await ref.read(roomDirectoryPageLoaderProvider).load();
      if (!mounted) return;
      setState(() {
        _pageRooms
          ..clear()
          ..addEntries(page.rooms.map((room) => MapEntry(room.id, room)));
        _afterCreatedAt = page.afterCreatedAt;
        _afterId = page.afterId;
        _hasNext = page.hasNext;
      });
    } catch (error) {
      if (mounted) setState(() => _pageError = error);
    } finally {
      if (mounted) setState(() => _loadingPage = false);
      _restoreScrollOffsetAfterLoad();
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore ||
        !_hasNext ||
        _afterCreatedAt == null ||
        _afterId == null) {
      return;
    }
    setState(() {
      _loadingMore = true;
      _pageError = null;
    });
    try {
      final page = await ref
          .read(roomDirectoryPageLoaderProvider)
          .load(afterCreatedAt: _afterCreatedAt, afterId: _afterId);
      if (!mounted) return;
      setState(() {
        for (final room in page.rooms) {
          if (!_closedRoomIds.contains(room.id)) _pageRooms[room.id] = room;
        }
        _afterCreatedAt = page.afterCreatedAt;
        _afterId = page.afterId;
        _hasNext = page.hasNext;
      });
    } catch (error) {
      if (mounted) setState(() => _pageError = error);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(liveDirectoryProvider, (previous, next) {
      final closed = next.asData?.value.closedRoomIds;
      if (closed == null || closed.every(_closedRoomIds.contains)) return;
      setState(() => _closedRoomIds.addAll(closed));
    });
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final liveDirectory = ref.watch(liveDirectoryProvider);
    final liveUpdate = liveDirectory.asData?.value;
    final closedRoomIds = {..._closedRoomIds, ...?liveUpdate?.closedRoomIds};
    final roomsById = <String, ListedRoom>{
      for (final entry in _pageRooms.entries)
        if (!closedRoomIds.contains(entry.key))
          entry.key: entry.value.withCount(
            liveUpdate?.participantCounts[entry.key] ?? entry.value.count,
          ),
    };
    for (final room in liveUpdate?.rooms ?? const <ListedRoom>[]) {
      roomsById[room.id] = room;
    }
    final rooms = roomsById.values.toList();
    final visible = rooms
        .where(
          (r) => [
            r.title,
            r.host ?? '',
            languageLabel(context, r.language),
          ].any((v) => v.toLowerCase().contains(_query.value)),
        )
        .toList();
    Widget roomTile(ListedRoom room) => ListTile(
      key: ValueKey('live-discovery-room-${room.id}'),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(4, 8, 8, 8),
      leading: PersonAvatar(
        room.host ?? context.l.host,
        radius: 27,
        imageUrl: room.hostAvatarUrl,
        imageOrigin: imageOrigin,
      ),
      title: Text(room.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          languageLabel(context, room.language),
          if (room.host != null) room.host!,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _RoomAttendance(count: room.count),
      onTap: () => context.push('/room/${Uri.encodeComponent(room.id)}'),
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.l.discover)),
      body: SafeArea(
        top: false,
        child: PageBody(
          scrollController: _scrollController,
          children: [
            SearchBar(
              controller: _searchController.value,
              hintText: context.l.searchRooms,
              leading: const Icon(Icons.search),
              trailing: [
                if (_searchController.value.text.isNotEmpty)
                  IconButton(
                    tooltip: context.l.clearSearch,
                    onPressed: () {
                      _searchController.value.clear();
                      setState(() => _query.value = '');
                    },
                    icon: const Icon(Icons.clear),
                  ),
              ],
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (v) =>
                  setState(() => _query.value = v.trim().toLowerCase()),
            ),
            ListenableBuilder(
              listenable: ref.watch(liveVoiceProvider),
              builder: (context, _) {
                final voice = ref.read(liveVoiceProvider);
                if (voice.roomId != null || voice.busy) {
                  return const SizedBox.shrink();
                }
                return Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _createRoom(context),
                    icon: const Icon(Icons.add),
                    label: Text(context.l.createRoom),
                  ),
                );
              },
            ),
            const SizedBox(height: Space.xl),
            if (_loadingPage || (liveDirectory.isLoading && _pageRooms.isEmpty))
              const LinearProgressIndicator(),
            if (liveDirectory.hasError)
              RequestFeedback(
                liveDirectory.error!,
                () => ref.invalidate(liveDirectoryProvider),
              ),
            if (rooms.isEmpty &&
                !_loadingPage &&
                !liveDirectory.isLoading &&
                _pageError == null)
              EmptyContent(
                icon: Icons.forum_outlined,
                text: _query.value.isEmpty
                    ? context.l.noOpenRooms
                    : context.l.noRooms,
              )
            else if (visible.isEmpty && rooms.isNotEmpty)
              EmptyContent(icon: Icons.search_off, text: context.l.noRooms)
            else if (visible.isNotEmpty)
              Column(
                children: [
                  SectionHeading(context.l.liveConversations),
                  const SizedBox(height: Space.md),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 600) {
                        final itemWidth = (constraints.maxWidth - Space.md) / 2;
                        return Wrap(
                          spacing: Space.md,
                          runSpacing: Space.md,
                          children: [
                            for (final room in visible)
                              SizedBox(
                                width: itemWidth,
                                child: Material(
                                  color: context.colors.surfaceContainerLow,
                                  shape: SadaShapes.large,
                                  clipBehavior: Clip.antiAlias,
                                  child: roomTile(room),
                                ),
                              ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          for (final room in visible)
                            Column(
                              children: [
                                roomTile(room),
                                Divider(
                                  indent: 68,
                                  color: context.colors.outlineVariant,
                                ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            if (_pageError != null)
              RequestFeedback(
                _pageError!,
                _hasNext ? _loadMore : _loadFirstPage,
              ),
            if (_hasNext && _pageError == null)
              Center(
                child: TextButton.icon(
                  onPressed: _loadingMore ? null : _loadMore,
                  icon: _loadingMore
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.expand_more),
                  label: Text(context.l.loadMoreRooms),
                ),
              ),
            if (_loadingMore) const LinearProgressIndicator(),
            const SizedBox(height: 96),
          ],
        ),
      ),
    );
  }
}

class _RoomAttendance extends StatelessWidget {
  const _RoomAttendance({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l.roomAttendance(count),
    child: ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: ShapeDecoration(
          color: context.colors.secondaryContainer,
          shape: SadaShapes.pill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.headphones,
              size: 16,
              color: context.colors.onSecondaryContainer,
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: context.text.labelLarge?.copyWith(
                color: context.colors.onSecondaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
