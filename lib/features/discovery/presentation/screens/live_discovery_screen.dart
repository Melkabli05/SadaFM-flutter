import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/live_discovery_view.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class LiveDiscoveryScreen extends ConsumerStatefulWidget {
  const LiveDiscoveryScreen({super.key});

  @override
  ConsumerState<LiveDiscoveryScreen> createState() => _DiscoveryState();
}

class _DiscoveryState extends ConsumerState<LiveDiscoveryScreen>
    with RestorationMixin {
  final RestorableStringN _selectedLanguage = RestorableStringN(null);
  final RestorableBool _languageChosen = RestorableBool(false);
  final RestorableDouble _scrollOffset = RestorableDouble(0);
  final RestorableInt _promptRotation = RestorableInt(0);
  final ScrollController _scrollController = ScrollController();
  static const _roomPageSize = 20;
  final Map<String, ListedRoom> _rooms = {};
  final List<String> _pinnedRoomOrder = [];
  final Set<String> _hiddenRoomIds = {};
  int _loadGeneration = 0;
  bool _loading = false, _loadingMore = false, _hasNextPage = false;
  bool _restoreScrollAfterLoad = false;
  String? _joiningRoomId;
  String? _afterCreatedAt, _afterId, _bannerRoomId;
  Object? _loadError;
  Object? _loadMoreError;

  @override
  String? get restorationId => 'live_discovery';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_selectedLanguage, 'selected_language');
    registerForRestoration(_languageChosen, 'language_chosen');
    registerForRestoration(_scrollOffset, 'scroll_offset');
    registerForRestoration(_promptRotation, 'prompt_rotation');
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
    _selectedLanguage.dispose();
    _languageChosen.dispose();
    _scrollOffset.dispose();
    _promptRotation.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeDiscovery() async {
    final generation = _loadGeneration;
    if (!_languageChosen.value) {
      try {
        _applyProfileDefault(await ref.read(memberProfileProvider.future));
      } catch (_) {
        _languageChosen.value = true;
      }
    }
    if (mounted && generation == _loadGeneration) await _loadRooms();
  }

  void _applyProfileDefault(MemberProfile? profile) {
    if (profile == null || _languageChosen.value) return;
    final preferred = profile.learning.firstOrNull ?? profile.nativeLanguage;
    _selectedLanguage.value = preferred;
    _languageChosen.value = true;
  }

  void _captureScrollOffset() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (!_restoreScrollAfterLoad) _scrollOffset.value = position.pixels;
    if (position.extentAfter < 520) unawaited(_loadNextPage());
  }

  void _restoreScrollOffsetAfterLoad() {
    if (!_restoreScrollAfterLoad) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (_scrollOffset.value > position.maxScrollExtent && _hasNextPage) {
        position.jumpTo(position.maxScrollExtent);
        unawaited(_loadNextPage());
        return;
      }
      _scrollController.jumpTo(
        _scrollOffset.value
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble(),
      );
      _restoreScrollAfterLoad = false;
      _loadNextPageIfNeeded();
    });
  }

  void _loadNextPageIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_scrollController.hasClients ||
          _restoreScrollAfterLoad ||
          _loadMoreError != null ||
          _scrollController.position.extentAfter >= 520) {
        return;
      }
      unawaited(_loadNextPage());
    });
  }

  void _selectLanguage(String? language) {
    if (_selectedLanguage.value == language && _languageChosen.value) return;
    setState(() {
      _selectedLanguage.value = language;
      _languageChosen.value = true;
      _scrollOffset.value = 0;
      _restoreScrollAfterLoad = false;
      _bannerRoomId = null;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    unawaited(_loadRooms());
  }

  void _clearFilters() {
    final reload = _selectedLanguage.value != null;
    setState(() {
      _hiddenRoomIds.clear();
      _selectedLanguage.value = null;
      _languageChosen.value = true;
      _scrollOffset.value = 0;
      _restoreScrollAfterLoad = false;
      _bannerRoomId = null;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    if (reload) unawaited(_loadRooms());
  }

  Future<void> _loadRooms({bool retainResults = false}) async {
    final generation = ++_loadGeneration;
    final language = _selectedLanguage.value;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _loadError = null;
      _loadMoreError = null;
      if (!retainResults) {
        _rooms.clear();
        _hasNextPage = false;
        _afterCreatedAt = null;
        _afterId = null;
      }
    });
    try {
      final page = await ref
          .read(roomDirectoryPageLoaderProvider)
          .load(language: language, size: _roomPageSize);
      if (!mounted || generation != _loadGeneration) return;
      final retainedRooms = retainResults
          ? Map<String, ListedRoom>.of(_rooms)
          : const <String, ListedRoom>{};
      setState(() {
        _rooms.clear();
        _rooms.addEntries(page.rooms.map((room) => MapEntry(room.id, room)));
        for (final entry in retainedRooms.entries) {
          _rooms.putIfAbsent(entry.key, () => entry.value);
        }
        _hasNextPage = page.hasNext;
        _afterCreatedAt = page.afterCreatedAt;
        _afterId = page.afterId;
      });
    } catch (error) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loadError = error);
      }
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loading = false);
        _restoreScrollOffsetAfterLoad();
        _loadNextPageIfNeeded();
      }
    }
  }

  Future<void> _loadNextPage({bool retry = false}) async {
    final afterCreatedAt = _afterCreatedAt;
    final afterId = _afterId;
    if (_loading ||
        _loadingMore ||
        (_loadMoreError != null && !retry) ||
        !_hasNextPage ||
        afterCreatedAt == null ||
        afterId == null) {
      return;
    }
    final generation = _loadGeneration;
    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    try {
      final page = await ref
          .read(roomDirectoryPageLoaderProvider)
          .load(
            language: _selectedLanguage.value,
            size: _roomPageSize,
            afterCreatedAt: afterCreatedAt,
            afterId: afterId,
          );
      if (!mounted || generation != _loadGeneration) return;
      if (page.hasNext &&
          page.afterCreatedAt == afterCreatedAt &&
          page.afterId == afterId) {
        throw const FormatException('Room feed cursor did not advance');
      }
      setState(() {
        _rooms.addEntries(page.rooms.map((room) => MapEntry(room.id, room)));
        _hasNextPage = page.hasNext;
        _afterCreatedAt = page.afterCreatedAt;
        _afterId = page.afterId;
      });
    } catch (error) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loadMoreError = error);
      }
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loadingMore = false);
        _restoreScrollOffsetAfterLoad();
        _loadNextPageIfNeeded();
      }
    }
  }

  void _retryRooms() {
    ref.invalidate(liveDirectoryProvider(_selectedLanguage.value));
    unawaited(_loadRooms(retainResults: _rooms.isNotEmpty));
  }

  void _rotatePrompt() => setState(() => _promptRotation.value++);

  Future<void> _openRoom(ListedRoom room) async {
    if (_joiningRoomId != null) return;
    setState(() => _joiningRoomId = room.id);
    await context.push('/room/${Uri.encodeComponent(room.id)}');
    if (mounted && _joiningRoomId == room.id) {
      setState(() => _joiningRoomId = null);
    }
  }

  Future<void> _createRoom({String? title, String? language}) async {
    final id = await showCreateRoomSheet(
      context,
      initialTitle: title,
      initialLanguage: language,
    );
    if (id != null && mounted) {
      await context.push('/room/${Uri.encodeComponent(id)}');
    }
  }

  Future<void> _openLanguagePicker() {
    final profile = ref.read(memberProfileProvider).asData?.value;
    return showDiscoveryLanguagePicker(
      context,
      selectedLanguage: _selectedLanguage.value,
      preferredLanguages: [...?profile?.learning, ...?profile?.nativeLanguages],
      onSelected: _selectLanguage,
    );
  }

  void _togglePin(String roomId) {
    setState(() {
      if (_pinnedRoomOrder.remove(roomId)) return;
      _pinnedRoomOrder.insert(0, roomId);
    });
  }

  void _hideRoom(String roomId) {
    setState(() => _hiddenRoomIds.add(roomId));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l.roomHidden),
          action: SnackBarAction(
            label: context.l.undo,
            onPressed: () {
              if (mounted) setState(() => _hiddenRoomIds.remove(roomId));
            },
          ),
        ),
      );
  }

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
    final prompt = DailyConversationPrompt.forLanguage(
      promptLanguage,
      interests: profile?.details.interests ?? const [],
      learningObjectives: profile?.details.learningObjectives ?? const [],
      rotation: _promptRotation.value,
    );

    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final liveUpdate = liveDirectory.asData?.value;
        final roomsById = <String, ListedRoom>{
          for (final room in _rooms.values)
            if (!(liveUpdate?.closedRoomIds.contains(room.id) ?? false))
              room.id: room.withCount(
                liveUpdate?.participantCounts[room.id] ?? room.count,
              ),
        };
        for (final room in liveUpdate?.rooms ?? const <ListedRoom>[]) {
          roomsById[room.id] = room;
        }

        final allRooms = roomsById.values.toList();
        final feedOrder = {
          for (var index = 0; index < allRooms.length; index++)
            allRooms[index].id: index,
        };
        allRooms.sort((left, right) {
          int order(ListedRoom room) {
            final pinIndex = _pinnedRoomOrder.indexOf(room.id);
            return pinIndex < 0
                ? _pinnedRoomOrder.length + (feedOrder[room.id] ?? 0)
                : pinIndex;
          }

          return order(left).compareTo(order(right));
        });
        final visibleRooms = allRooms
            .where((room) => !_hiddenRoomIds.contains(room.id))
            .toList();
        final learningLanguages = profile?.learning.toSet() ?? const <String>{};
        final recommendedRooms = visibleRooms
            .where((room) => learningLanguages.contains(room.language))
            .toList();
        final recommendedIds = recommendedRooms.map((room) => room.id).toSet();
        final otherRooms = visibleRooms
            .where((room) => !recommendedIds.contains(room.id))
            .toList();
        final selectedBannerRoom = recommendedRooms
            .where((room) => room.id == _bannerRoomId)
            .firstOrNull;
        final recommendedRoom = voice.roomId == null
            ? selectedBannerRoom ?? recommendedRooms.firstOrNull
            : null;
        if (recommendedRoom != null) _bannerRoomId = recommendedRoom.id;
        final canStartRoom =
            voice.roomId == null && !voice.busy && _joiningRoomId == null;

        return LiveDiscoveryView(
          scrollController: _scrollController,
          quickLanguages: _quickLanguages(profile, visibleRooms, language),
          preferredLanguages: learningLanguages,
          selectedLanguage: language,
          prompt: prompt,
          recommendedRoom: recommendedRoom,
          recommendedRooms: recommendedRooms,
          otherRooms: otherRooms,
          hasRooms: visibleRooms.isNotEmpty,
          hasHiddenRooms: allRooms.isNotEmpty && visibleRooms.isEmpty,
          loading: _loading,
          loadingMore: _loadingMore,
          liveDirectoryLoading: liveDirectory.isLoading && _rooms.isEmpty,
          liveDirectoryError: liveDirectory.hasError
              ? liveDirectory.error
              : null,
          loadError: _loadError,
          loadMoreError: _loadMoreError,
          showBanner: canStartRoom,
          canStartRoom: canStartRoom,
          currentRoomId: voice.roomId,
          joiningRoomId: _joiningRoomId,
          availabilityUnknown: liveDirectory.hasError,
          pinnedRoomIds: _pinnedRoomOrder.toSet(),
          imageOrigin: imageOrigin,
          onSelectLanguage: _selectLanguage,
          onClearFilters: _clearFilters,
          onOpenLanguagePicker: _openLanguagePicker,
          onRetryRooms: _retryRooms,
          onLoadMore: () => _loadNextPage(retry: true),
          onRefresh: () => _loadRooms(retainResults: _rooms.isNotEmpty),
          onStartRoom: () => _createRoom(language: language),
          onStartPrompt: () => _createRoom(
            title: prompt.topic,
            language: prompt.practiceLanguage,
          ),
          onRotatePrompt: _rotatePrompt,
          onJoinRecommendedRoom: (room) => _openRoom(room),
          onOpenRoom: _openRoom,
          onOpenProfile: (userId) =>
              context.push('/people/${Uri.encodeComponent(userId)}'),
          onTogglePin: _togglePin,
          onHideRoom: _hideRoom,
        );
      },
    );
  }

  List<String> _quickLanguages(
    MemberProfile? profile,
    List<ListedRoom> rooms,
    String? selected,
  ) {
    final roomLanguages = rooms.map((room) => room.language).toSet().toList()
      ..sort();
    final candidates = <String>[
      ...?profile?.learning,
      ?selected,
      'en',
      'es',
      'fr',
      'ar',
      'ja',
      'de',
      ...roomLanguages,
    ];
    return candidates.toSet().take(6).toList();
  }
}
