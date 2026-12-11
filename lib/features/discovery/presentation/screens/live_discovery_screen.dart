import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/data/discovery_api.dart';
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

class _DiscoveryState extends ConsumerState<LiveDiscoveryScreen> {
  String query = '';
  final Map<String, ListedRoom> _pageRooms = {};
  final Set<String> _closedRoomIds = {};
  String? _afterCreatedAt, _afterId;
  bool _hasNext = false, _loadingPage = false, _loadingMore = false;
  Object? _pageError;

  @override
  void initState() {
    super.initState();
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
      final response = await DiscoveryApi(ref.read(roomClientProvider)).rooms();
      final page = RoomDirectoryPage.fromJson(
        response.data as Map<String, dynamic>,
      );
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
      final response = await DiscoveryApi(ref.read(roomClientProvider))
          .rooms(afterCreatedAt: _afterCreatedAt, afterId: _afterId);
      final page = RoomDirectoryPage.fromJson(
        response.data as Map<String, dynamic>,
      );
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
          ].any((v) => v.toLowerCase().contains(query)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('SadaFM')),
      floatingActionButton: ListenableBuilder(
        listenable: ref.watch(liveVoiceProvider),
        builder: (c, _) {
          final voice = ref.read(liveVoiceProvider);
          if (voice.roomId != null || voice.busy) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(c.l.createRoom),
            onPressed: () async {
              final id = await showModalBottomSheet<String>(
                context: c,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => const OpenRoomSheet(),
              );
              if (id != null && c.mounted) {
                c.push('/room/${Uri.encodeComponent(id)}');
              }
            },
          );
        },
      ),
      body: SafeArea(
        top: false,
        child: PageBody(
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l.discover,
                style: context.text.headlineMedium,
              ),
            ),
            const SizedBox(height: 16),
            SearchBar(
              hintText: context.l.searchRooms,
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 16),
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
                text: query.isEmpty ? context.l.noOpenRooms : context.l.noRooms,
              )
            else if (visible.isEmpty && rooms.isNotEmpty)
              EmptyContent(icon: Icons.search_off, text: context.l.noRooms)
            else if (visible.isNotEmpty)
              Column(
                children: [
                  for (final room in visible)
                    ListTile(
                      key: ValueKey('live-discovery-room-${room.id}'),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 4,
                      ),
                      leading: PersonAvatar(
                        room.host ?? context.l.host,
                        radius: 24,
                        imageUrl: room.hostAvatarUrl,
                        imageOrigin: imageOrigin,
                      ),
                      title: Text(room.title, style: context.text.titleMedium),
                      subtitle: Text(
                        [
                          languageLabel(context, room.language),
                          if (room.host != null) room.host!,
                          context.l.roomAttendance(room.count),
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push('/room/${Uri.encodeComponent(room.id)}'),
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
