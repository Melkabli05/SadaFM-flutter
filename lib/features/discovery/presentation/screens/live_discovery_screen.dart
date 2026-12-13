import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/open_room_sheet.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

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
  final RestorableStringN _selectedLanguage = RestorableStringN(null);
  final RestorableBool _languageChosen = RestorableBool(false);
  final RestorableDouble _scrollOffset = RestorableDouble(0);
  final ScrollController _scrollController = ScrollController();
  final Map<String, ListedRoom> _pageRooms = {};
  late final LiveVoice _voice;
  String? _afterCreatedAt;
  String? _afterId;
  String? _activeRoomId;
  int _pageGeneration = 0;
  bool _hasNext = false;
  bool _loadingPage = false;
  bool _loadingMore = false;
  bool _restoreScrollAfterLoad = false;
  Object? _pageError;

  @override
  String? get restorationId => 'live_discovery';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_searchController, 'search_controller');
    registerForRestoration(_query, 'search_query');
    registerForRestoration(_selectedLanguage, 'selected_language');
    registerForRestoration(_languageChosen, 'language_chosen');
    registerForRestoration(_scrollOffset, 'scroll_offset');
    _query.value = _searchController.value.text.trim().toLowerCase();
    _restoreScrollAfterLoad = _scrollOffset.value > 0;
  }

  @override
  void initState() {
    super.initState();
    _voice = ref.read(liveVoiceProvider);
    _activeRoomId = _voice.roomId;
    _voice.addListener(_onVoiceChanged);
    _scrollController.addListener(_captureScrollOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initializeDiscovery();
    });
  }

  @override
  void dispose() {
    _voice.removeListener(_onVoiceChanged);
    _searchController.dispose();
    _query.dispose();
    _selectedLanguage.dispose();
    _languageChosen.dispose();
    _scrollOffset.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onVoiceChanged() {
    final roomId = _voice.roomId;
    if (_activeRoomId == roomId) return;
    setState(() => _activeRoomId = roomId);
  }

  Future<void> _initializeDiscovery() async {
    final pageGeneration = _pageGeneration;
    if (!_languageChosen.value) {
      try {
        _applyProfileDefault(await ref.read(memberProfileProvider.future));
      } catch (_) {}
    }
    if (mounted && pageGeneration == _pageGeneration) await _loadFirstPage();
  }

  bool _applyProfileDefault(MemberProfile? profile) {
    if (profile == null || _languageChosen.value) return false;
    final relevantLanguages = [...profile.learning, profile.nativeLanguage];
    if (relevantLanguages.isEmpty) {
      _languageChosen.value = true;
      return false;
    }
    final language = relevantLanguages.first;
    if (_selectedLanguage.value == language) {
      _languageChosen.value = true;
      return false;
    }
    setState(() {
      _selectedLanguage.value = language;
      _languageChosen.value = true;
      _scrollOffset.value = 0;
    });
    return true;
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

  void _selectLanguage(String? language) {
    if (_selectedLanguage.value == language && _languageChosen.value) return;
    setState(() {
      _selectedLanguage.value = language;
      _languageChosen.value = true;
      _scrollOffset.value = 0;
      _restoreScrollAfterLoad = false;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _loadFirstPage();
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

  Future<void> _loadFirstPage() async {
    final generation = ++_pageGeneration;
    final language = _selectedLanguage.value;
    setState(() {
      _loadingPage = true;
      _loadingMore = false;
      _pageError = null;
      _pageRooms.clear();
      _afterCreatedAt = null;
      _afterId = null;
      _hasNext = false;
    });
    try {
      final page = await ref
          .read(roomDirectoryPageLoaderProvider)
          .load(language: language);
      if (!mounted || generation != _pageGeneration) return;
      setState(() {
        _pageRooms.addEntries(
          page.rooms.map((room) => MapEntry(room.id, room)),
        );
        _afterCreatedAt = page.afterCreatedAt;
        _afterId = page.afterId;
        _hasNext = page.hasNext;
      });
    } catch (error) {
      if (mounted && generation == _pageGeneration) {
        setState(() => _pageError = error);
      }
    } finally {
      if (mounted && generation == _pageGeneration) {
        setState(() => _loadingPage = false);
        _restoreScrollOffsetAfterLoad();
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore ||
        !_hasNext ||
        _afterCreatedAt == null ||
        _afterId == null) {
      return;
    }
    final generation = _pageGeneration;
    setState(() {
      _loadingMore = true;
      _pageError = null;
    });
    try {
      final page = await ref
          .read(roomDirectoryPageLoaderProvider)
          .load(
            language: _selectedLanguage.value,
            afterCreatedAt: _afterCreatedAt,
            afterId: _afterId,
          );
      if (!mounted || generation != _pageGeneration) return;
      setState(() {
        for (final room in page.rooms) {
          _pageRooms[room.id] = room;
        }
        _afterCreatedAt = page.afterCreatedAt;
        _afterId = page.afterId;
        _hasNext = page.hasNext;
      });
    } catch (error) {
      if (mounted && generation == _pageGeneration) {
        setState(() => _pageError = error);
      }
    } finally {
      if (mounted && generation == _pageGeneration) {
        setState(() => _loadingMore = false);
      }
    }
  }

  Future<void> _openLanguagePicker() => showDiscoveryLanguagePicker(
    context,
    selectedLanguage: _selectedLanguage.value,
    onSelected: _selectLanguage,
  );

  @override
  Widget build(BuildContext context) {
    final language = _selectedLanguage.value;
    final liveDirectoryProviderForLanguage = liveDirectoryProvider(language);
    final liveDirectory = ref.watch(liveDirectoryProviderForLanguage);
    final liveUpdate = liveDirectory.asData?.value;
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final profile = ref.watch(memberProfileProvider).asData?.value;
    final quickLanguages = _quickLanguages(profile);
    final roomsById = <String, ListedRoom>{
      for (final room in _pageRooms.values)
        if (room.id != _activeRoomId &&
            !(liveUpdate?.closedRoomIds.contains(room.id) ?? false))
          room.id: room.withCount(
            liveUpdate?.participantCounts[room.id] ?? room.count,
          ),
    };
    for (final room in liveUpdate?.rooms ?? const <ListedRoom>[]) {
      if (room.id != _activeRoomId) roomsById[room.id] = room;
    }
    final rooms = roomsById.values.toList();
    final query = _query.value;
    final visible = rooms.where((room) {
      final searchable = [
        room.title,
        room.topic,
        room.host ?? '',
        languageLabel(context, room.language),
      ];
      return searchable.any((value) => value.toLowerCase().contains(query));
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.l.discover)),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, bounds) {
            const maxContentWidth = 840.0;
            final horizontalPadding =
                bounds.maxWidth > maxContentWidth + 2 * Space.page
                ? (bounds.maxWidth - maxContentWidth) / 2
                : bounds.maxWidth < 360
                ? Space.lg
                : Space.page;
            final contentWidth = bounds.maxWidth - 2 * horizontalPadding;
            return CustomScrollView(
              controller: _scrollController,
              restorationId: 'live_discovery_scroll',
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    horizontalPadding,
                    Space.md,
                    horizontalPadding,
                    Space.xl,
                  ),
                  sliver: SliverList.list(
                    children: [
                      SearchBar(
                        controller: _searchController.value,
                        hintText: context.l.searchLoadedRooms,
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
                        onChanged: (value) => setState(
                          () => _query.value = value.trim().toLowerCase(),
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                      DiscoveryLanguageFilters(
                        languages: quickLanguages,
                        selectedLanguage: language,
                        onSelected: _selectLanguage,
                        onMore: _openLanguagePicker,
                      ),
                      if (liveDirectory.hasError) ...[
                        const SizedBox(height: Space.sm),
                        RequestFeedback(
                          liveDirectory.error!,
                          () => ref.invalidate(liveDirectoryProvider(language)),
                        ),
                      ],
                      if (_loadingPage ||
                          (liveDirectory.isLoading && _pageRooms.isEmpty)) ...[
                        const SizedBox(height: Space.sm),
                        const LinearProgressIndicator(),
                      ],
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: ListenableBuilder(
                      listenable: ref.watch(liveVoiceProvider),
                      builder: (context, _) {
                        final voice = ref.read(liveVoiceProvider);
                        if (voice.roomId == null) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: Space.md),
                          child: Card(
                            margin: EdgeInsets.zero,
                            color: context.colors.primaryContainer,
                            shape: SadaShapes.large,
                            child: ListTile(
                              leading: Icon(
                                Icons.graphic_eq,
                                color: context.colors.onPrimaryContainer,
                              ),
                              title: Text(
                                voice.joined?.room.title ?? context.l.live,
                                style: context.text.titleMedium?.copyWith(
                                  color: context.colors.onPrimaryContainer,
                                ),
                              ),
                              subtitle: Text(context.l.returnRoom),
                              trailing: const Icon(Icons.arrow_forward),
                              onTap: () => context.push(
                                '/room/${Uri.encodeComponent(voice.roomId!)}',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (rooms.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      horizontalPadding,
                      0,
                      horizontalPadding,
                      Space.sm,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeading(context.l.liveConversations),
                    ),
                  ),
                if (rooms.isEmpty &&
                    !_loadingPage &&
                    !liveDirectory.isLoading &&
                    _pageError == null &&
                    !liveDirectory.hasError)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          EmptyContent(
                            icon: Icons.forum_outlined,
                            text: query.isEmpty
                                ? context.l.noOpenRooms
                                : context.l.noRooms,
                          ),
                          if (language != null)
                            TextButton(
                              onPressed: () => _selectLanguage(null),
                              child: Text(context.l.exploreAllLanguages),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (rooms.isNotEmpty && visible.isEmpty)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EmptyContent(
                            icon: Icons.search_off,
                            text: context.l.noRooms,
                          ),
                          if (language != null)
                            Align(
                              alignment: AlignmentDirectional.center,
                              child: TextButton(
                                onPressed: () => _selectLanguage(null),
                                child: Text(context.l.exploreAllLanguages),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (visible.isNotEmpty && contentWidth >= 600)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverList.builder(
                      itemCount: (visible.length + 1) ~/ 2,
                      itemBuilder: (context, index) {
                        final firstIndex = index * 2;
                        final secondIndex = firstIndex + 1;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: Space.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _roomCard(
                                  visible[firstIndex],
                                  imageOrigin,
                                ),
                              ),
                              const SizedBox(width: Space.md),
                              Expanded(
                                child: secondIndex < visible.length
                                    ? _roomCard(
                                        visible[secondIndex],
                                        imageOrigin,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                if (visible.isNotEmpty && contentWidth < 600)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverList.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: Space.sm),
                        child: _roomCard(visible[index], imageOrigin),
                      ),
                    ),
                  ),
                if (_pageError != null)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: RequestFeedback(
                        _pageError!,
                        _hasNext ? _loadMore : _loadFirstPage,
                      ),
                    ),
                  ),
                if (_hasNext && _pageError == null)
                  SliverPadding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: TextButton.icon(
                          onPressed: _loadingMore ? null : _loadMore,
                          icon: _loadingMore
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more),
                          label: Text(context.l.loadMoreRooms),
                        ),
                      ),
                    ),
                  ),
                if (_loadingMore)
                  const SliverToBoxAdapter(child: LinearProgressIndicator()),
                const SliverToBoxAdapter(child: SizedBox(height: 112)),
              ],
            );
          },
        ),
      ),
      floatingActionButton: ListenableBuilder(
        listenable: ref.watch(liveVoiceProvider),
        builder: (context, _) {
          final voice = ref.read(liveVoiceProvider);
          if (voice.roomId != null || voice.busy) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            onPressed: () => _createRoom(context),
            icon: const Icon(Icons.add),
            label: Text(context.l.createRoom),
          );
        },
      ),
    );
  }

  Widget _roomCard(ListedRoom room, Uri imageOrigin) => ListenableBuilder(
    listenable: ref.watch(liveVoiceProvider),
    builder: (context, _) {
      final voice = ref.read(liveVoiceProvider);
      return RoomDiscoveryCard(
        key: ValueKey('live-discovery-room-${room.id}'),
        room: room,
        imageOrigin: imageOrigin,
        isActive: voice.roomId == room.id,
        onTap: () => context.push('/room/${Uri.encodeComponent(room.id)}'),
      );
    },
  );

  List<String> _quickLanguages(MemberProfile? profile) {
    if (profile == null) return const [];
    final languages = <String>{...profile.learning, profile.nativeLanguage};
    return languages.take(4).toList();
  }
}
