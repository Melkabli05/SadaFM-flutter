import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/live_discovery_view.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/open_room_sheet.dart';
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
  String? _afterCreatedAt;
  String? _afterId;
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
    _scrollController.addListener(_captureScrollOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initializeDiscovery();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _query.dispose();
    _selectedLanguage.dispose();
    _languageChosen.dispose();
    _scrollOffset.dispose();
    _scrollController.dispose();
    super.dispose();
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

  Future<void> _createRoom(
    BuildContext context, {
    String? initialTitle,
    String? initialLanguage,
  }) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => OpenRoomSheet(
        initialTitle: initialTitle,
        initialLanguage: initialLanguage,
      ),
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
    final liveDirectory = ref.watch(liveDirectoryProvider(language));
    final voice = ref.watch(liveVoiceProvider);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final profile = ref.watch(memberProfileProvider).asData?.value;
    final promptLanguage =
        language ??
        profile?.learning.firstOrNull ??
        profile?.nativeLanguage ??
        'en';
    final prompt = DailyConversationPrompt.forLanguage(promptLanguage);

    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final liveUpdate = liveDirectory.asData?.value;
        final roomsById = <String, ListedRoom>{
          for (final room in _pageRooms.values)
            if (room.id != voice.roomId &&
                !(liveUpdate?.closedRoomIds.contains(room.id) ?? false))
              room.id: room.withCount(
                liveUpdate?.participantCounts[room.id] ?? room.count,
              ),
        };
        for (final room in liveUpdate?.rooms ?? const <ListedRoom>[]) {
          if (room.id != voice.roomId) roomsById[room.id] = room;
        }
        final rooms = roomsById.values.toList();
        final query = _query.value;
        final visibleRooms = rooms.where((room) {
          final searchable = [
            room.title,
            room.topic,
            room.host ?? '',
            languageLabel(context, room.language),
          ];
          return searchable.any((value) => value.toLowerCase().contains(query));
        }).toList();

        return LiveDiscoveryView(
          scrollController: _scrollController,
          searchController: _searchController.value,
          query: query,
          quickLanguages: _quickLanguages(profile),
          preferredLanguage: profile?.learning.firstOrNull,
          selectedLanguage: language,
          prompt: prompt,
          rooms: visibleRooms,
          hasRooms: rooms.isNotEmpty,
          loadingPage: _loadingPage,
          liveDirectoryLoading: liveDirectory.isLoading && _pageRooms.isEmpty,
          liveDirectoryError: liveDirectory.hasError
              ? liveDirectory.error
              : null,
          pageError: _pageError,
          hasNext: _hasNext,
          loadingMore: _loadingMore,
          canCreateRoom: voice.roomId == null && !voice.busy,
          imageOrigin: imageOrigin,
          onSearchChanged: (value) =>
              setState(() => _query.value = value.trim().toLowerCase()),
          onClearSearch: () {
            _searchController.value.clear();
            setState(() => _query.value = '');
          },
          onSelectLanguage: _selectLanguage,
          onOpenLanguagePicker: _openLanguagePicker,
          onRetryLiveDirectory: () =>
              ref.invalidate(liveDirectoryProvider(language)),
          onCreateRoom: () => _createRoom(context),
          onStartPrompt: () => _createRoom(
            context,
            initialTitle: prompt.topic,
            initialLanguage: prompt.practiceLanguage,
          ),
          onOpenRoom: (room) =>
              context.push('/room/${Uri.encodeComponent(room.id)}'),
          onOpenProfile: (userId) =>
              context.push('/people/${Uri.encodeComponent(userId)}'),
          onRetryPage: _hasNext ? _loadMore : _loadFirstPage,
          onLoadMore: _loadMore,
        );
      },
    );
  }

  List<String> _quickLanguages(MemberProfile? profile) {
    if (profile == null) return const [];
    final languages = <String>{...profile.learning, profile.nativeLanguage};
    return languages.take(4).toList();
  }
}
