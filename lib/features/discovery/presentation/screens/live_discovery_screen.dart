import 'dart:async';

import 'package:flutter/rendering.dart' show ScrollDirection;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/live_discovery_view.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/account_preferences.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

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
  final RestorableBool _forYouOnly = RestorableBool(false);
  final RestorableBool _searchOpen = RestorableBool(false);
  final RestorableTextEditingController _search =
      RestorableTextEditingController();
  List<ListedRoom> _displayed = const [];
  List<ListedRoom>? _scrollingRooms;
  Set<String> _displayedRecommendedIds = const {};
  Set<String> _scrollingRecommendedIds = const {};
  bool _userScrolling = false;
  bool _creatingRoom = false;
  Timer? _pollExpiryTimer;
  int? _nextPollExpiry;
  final ScrollController _scrollController = ScrollController();
  static const _roomPageSize = 20;
  final Map<String, ListedRoom> _rooms = {};
  LiveDirectoryUpdate? _lastLiveUpdate;
  final List<String> _pinnedRoomOrder = [];
  final Set<String> _hiddenRoomIds = {};
  int _loadGeneration = 0;
  int _languageSyncRevision = 0;
  bool _languageSyncPending = false;
  bool _discoveryInitialized = false;
  bool _loading = false, _loadingMore = false, _hasNextPage = false;
  bool _restoreScrollAfterLoad = false;
  String? _joiningRoomId;
  String? _featuredRoomId;
  String? _afterCreatedAt, _afterId;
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
    registerForRestoration(_forYouOnly, 'for_you_only');
    registerForRestoration(_searchOpen, 'search_open');
    registerForRestoration(_search, 'room_search');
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
    _forYouOnly.dispose();
    _searchOpen.dispose();
    _search.dispose();
    _pollExpiryTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeDiscovery() async {
    final generation = _loadGeneration;
    List<String>? accountLanguages;
    try {
      accountLanguages = (await ref.read(accountPreferencesProvider.future))
          .roomLanguages;
    } catch (_) {
      // A missing/unavailable account preference never blocks discovery.
    }
    if (!mounted) return;
    _discoveryInitialized = true;
    if (generation != _loadGeneration) return;

    if (accountLanguages != null && !_languageSyncPending) {
      final language = _accountLanguage(accountLanguages);
      if (_selectedLanguage.value != language) {
        _scrollOffset.value = 0;
        _restoreScrollAfterLoad = false;
      }
      _selectedLanguage.value = language;
      _languageChosen.value = true;
    } else if (!_languageChosen.value) {
      try {
        final profile = await ref.read(memberProfileProvider.future);
        if (!mounted || generation != _loadGeneration) return;
        _applyProfileDefault(profile);
      } catch (_) {
        if (!mounted) return;
        _languageChosen.value = true;
      }
    }
    if (mounted && generation == _loadGeneration) await _loadRooms();
  }

  // The web client stores one filter in the list. Empty means All.
  String? _accountLanguage(List<String> languages) => languages
      .map((code) => baseLanguageCode(code.replaceAll('_', '-')))
      .where(languageByCode.containsKey)
      .firstOrNull;

  Future<void> _syncLanguage(String? language) async {
    final revision = ++_languageSyncRevision;
    _languageSyncPending = true;
    try {
      final status = await ref.read(accountPreferencesProvider.future);
      if (!mounted ||
          revision != _languageSyncRevision ||
          status.roomLanguages == null) {
        return;
      }
      await ref
          .read(accountPreferencesProvider.notifier)
          .saveRoomLanguage(language);
    } catch (_) {
      if (!mounted || revision != _languageSyncRevision) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l.roomLanguageSyncFailed),
            action: SnackBarAction(
              label: context.l.tryAgain,
              onPressed: () {
                if (mounted && revision == _languageSyncRevision) {
                  unawaited(_syncLanguage(language));
                }
              },
            ),
          ),
        );
    } finally {
      if (mounted && revision == _languageSyncRevision) {
        _languageSyncPending = false;
      }
    }
  }

  void _applyProfileDefault(MemberProfile? profile) {
    if (profile == null || _languageChosen.value) return;
    final preferred = profile.learning.firstOrNull ?? profile.nativeLanguage;
    _selectedLanguage.value = preferred;
    _languageChosen.value = true;
  }

  String get _query =>
      _searchOpen.value ? _search.value.text.trim().toLowerCase() : '';

  void _toggleSearch() {
    setState(() {
      _searchOpen.value = !_searchOpen.value;
      _scrollingRooms = null;
      if (!_searchOpen.value) _search.value.clear();
    });
    if (_searchOpen.value && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    if (!_searchOpen.value) _loadNextPageIfNeeded();
  }

  void _searchChanged() {
    setState(() => _scrollingRooms = null);
    if (_query.isEmpty) _loadNextPageIfNeeded();
  }

  void _setDiscoveryMode(bool forYou) {
    if (_forYouOnly.value == forYou) return;
    setState(() {
      _forYouOnly.value = forYou;
      _scrollingRooms = null;
      _restoreScrollAfterLoad = false;
    });
    final preferred = ref.read(memberProfileProvider).asData?.value?.learning;
    final selected = _selectedLanguage.value;
    if (forYou &&
        selected != null &&
        !(preferred?.contains(selected) ?? false)) {
      _selectLanguage(null, sync: false);
    } else {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      _loadNextPageIfNeeded();
    }
  }

  void _onBrowsingScroll(UserScrollNotification notice) {
    if (notice.depth != 0) return;
    _userScrolling = notice.direction != ScrollDirection.idle;
    if (_userScrolling) {
      if (_displayed.isNotEmpty && _scrollingRooms == null) {
        _scrollingRooms = _displayed;
        _scrollingRecommendedIds = _displayedRecommendedIds;
      }
    } else if (_scrollingRooms != null) {
      // Scroll notifications are delivered after layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _userScrolling || _scrollingRooms == null) return;
        setState(() => _scrollingRooms = null);
        _loadNextPageIfNeeded();
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  void _captureScrollOffset() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (!_restoreScrollAfterLoad) _scrollOffset.value = position.pixels;
    if (_scrollingRooms == null && position.extentAfter < 520) {
      unawaited(_loadNextPage());
    }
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
          _scrollingRooms != null ||
          _loadMoreError != null ||
          _scrollController.position.extentAfter >= 520) {
        return;
      }
      unawaited(_loadNextPage());
    });
  }

  void _selectLanguage(String? language, {bool sync = true}) {
    if (_selectedLanguage.value == language && _languageChosen.value) {
      if (sync) unawaited(_syncLanguage(language));
      return;
    }
    setState(() {
      _selectedLanguage.value = language;
      _languageChosen.value = true;
      _scrollingRooms = null;
      if (language != null &&
          !(ref
                  .read(memberProfileProvider)
                  .asData
                  ?.value
                  ?.learning
                  .contains(language) ??
              false)) {
        _forYouOnly.value = false;
      }
      _scrollOffset.value = 0;
      _restoreScrollAfterLoad = false;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    unawaited(_loadRooms());
    if (sync) unawaited(_syncLanguage(language));
  }

  void _clearFilters() {
    final reload = _selectedLanguage.value != null;
    setState(() {
      _hiddenRoomIds.clear();
      _forYouOnly.value = false;
      _search.value.clear();
      _scrollingRooms = null;
      _selectedLanguage.value = null;
      _languageChosen.value = true;
      _scrollOffset.value = 0;
      _restoreScrollAfterLoad = false;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    if (reload) unawaited(_loadRooms());
    unawaited(_syncLanguage(null));
  }

  Future<void> _loadRooms({
    bool retainResults = false,
    bool refreshStream = false,
  }) async {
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
      final closed = ref
          .read(liveDirectoryProvider(null))
          .asData
          ?.value
          .closedRoomIds;
      if (refreshStream) ref.invalidate(liveDirectoryProvider(null));
      setState(() {
        _rooms.clear();
        _rooms.addEntries(
          page.rooms
              .where((room) => !(closed?.contains(room.id) ?? false))
              .map((room) => MapEntry(room.id, room)),
        );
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
    if (_query.isNotEmpty ||
        _loading ||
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
    ref.invalidate(liveDirectoryProvider(null));
    unawaited(_loadRooms(retainResults: _rooms.isNotEmpty));
  }

  void _rotatePrompt() => setState(() => _promptRotation.value++);

  Future<void> _openRoom(ListedRoom room) async {
    if (_joiningRoomId != null) return;
    final latest = ref.read(liveDirectoryProvider(null));
    final current = ref.read(liveVoiceProvider).roomId == room.id;
    if (!current) {
      if (latest.asData?.value.closedRoomIds.contains(room.id) ?? false) return;
      if (latest.isLoading || latest.hasError) {
        _retryRooms();
        return;
      }
    }
    setState(() => _joiningRoomId = room.id);
    try {
      await context.push('/room/${Uri.encodeComponent(room.id)}');
    } finally {
      if (mounted) setState(() => _joiningRoomId = null);
    }
  }

  Future<void> _createRoom({
    String? title,
    String? language,
    bool allowRoomSwitch = false,
  }) async {
    if (_creatingRoom || ref.read(liveVoiceProvider).busy) return;
    setState(() => _creatingRoom = true);
    try {
      final id = await showCreateRoomSheet(
        context,
        initialTitle: title,
        initialLanguage: language ?? _selectedLanguage.value,
        allowRoomSwitch: allowRoomSwitch,
      );
      if (id != null && mounted) {
        unawaited(context.push<void>('/room/${Uri.encodeComponent(id)}'));
      }
    } finally {
      if (mounted) setState(() => _creatingRoom = false);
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
      _scrollingRooms = null;
      if (_pinnedRoomOrder.remove(roomId)) return;
      _pinnedRoomOrder.insert(0, roomId);
    });
  }

  void _hideRoom(String roomId) {
    setState(() {
      _scrollingRooms = null;
      _hiddenRoomIds.add(roomId);
    });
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
    ref.listen(accountPreferencesProvider, (previous, next) {
      if (!_discoveryInitialized || _languageSyncPending || next.isLoading) {
        return;
      }
      final languages = next.asData?.value.roomLanguages;
      if (languages == null) return;
      final language = _accountLanguage(languages);
      final oldLanguages = previous?.asData?.value.roomLanguages;
      if (oldLanguages != null && _accountLanguage(oldLanguages) == language) {
        return;
      }
      if (_selectedLanguage.value != language) {
        _selectLanguage(language, sync: false);
      }
    });
    final language = _selectedLanguage.value;
    final directory = liveDirectoryProvider(null);
    final liveDirectory = ref.watch(directory);
    ref.listen(directory, (_, next) {
      if (next.isLoading || next.hasError) return;
      final update = next.asData?.value;
      if (update == null) return;
      for (final id in update.closedRoomIds) {
        _rooms.remove(id);
      }
    });
    final voice = ref.watch(liveVoiceProvider);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final profile = ref.watch(memberProfileProvider).asData?.value;
    final relationships = ref.watch(memberRelationshipChangesProvider);
    final followedHosts = {
      for (final entry in relationships.entries)
        if (entry.value.following) entry.key,
    };
    final promptLanguage =
        language ??
        profile?.learning.firstOrNull ??
        profile?.nativeLanguage ??
        'en';
    final now = DateTime.now();
    final serverPrompt = _promptRotation.value == 0
        ? profile?.dailyDiscovery?.forLanguage(promptLanguage, now)
        : null;
    final prompt = serverPrompt != null
        ? DailyConversationPrompt.fromDiscovery(serverPrompt)
        : DailyConversationPrompt.forLanguage(
            promptLanguage,
            now: now,
            interests: profile?.details.interests ?? const [],
            learningObjectives: profile?.details.learningObjectives ?? const [],
            rotation: _promptRotation.value,
          );

    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        // Keep cached cards readable during a disconnect, without presenting
        // their participation or activity as current.
        final freshUpdate = liveDirectory.isLoading || liveDirectory.hasError
            ? null
            : liveDirectory.asData?.value;
        if (freshUpdate != null) _lastLiveUpdate = freshUpdate;
        final liveUpdate = freshUpdate ?? _lastLiveUpdate;
        final roomsById = <String, ListedRoom>{
          for (final room in _rooms.values)
            if (!(liveUpdate?.closedRoomIds.contains(room.id) ?? false))
              room.id: room.withCount(
                liveUpdate?.participantCounts[room.id] ?? room.count,
              ),
        };
        for (final room in liveUpdate?.rooms ?? const <ListedRoom>[]) {
          if (language != null && room.language != language) continue;
          roomsById[room.id] = room.withEngagement(
            roomsById[room.id]?.engagement,
          );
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
        final learningLanguages = profile?.learning.toSet() ?? const <String>{};
        final forYou = _forYouOnly.value && learningLanguages.isNotEmpty;
        final query = _query;
        final unhidden = allRooms
            .where((room) => !_hiddenRoomIds.contains(room.id))
            .toList();
        bool matches(ListedRoom room) {
          if (forYou && !learningLanguages.contains(room.language)) {
            return false;
          }
          if (query.isEmpty) return true;
          return [
            room.title,
            room.topic,
            room.host ?? '',
            languageLabel(context, room.language),
            room.language,
          ].join(' ').toLowerCase().contains(query);
        }

        final frozen = _scrollingRooms;
        final visibleRooms = frozen == null
            ? unhidden.where(matches).toList()
            : [
                for (final room in frozen)
                  if (!_hiddenRoomIds.contains(room.id))
                    roomsById[room.id] ?? room,
              ];
        final endedRoomIds = liveUpdate?.closedRoomIds ?? const <String>{};
        final unlistedRoomIds = {
          for (final room in visibleRooms)
            if (!roomsById.containsKey(room.id)) room.id,
        };
        final preferredIds = frozen != null
            ? _scrollingRecommendedIds
            : {
                for (final room in visibleRooms)
                  if (learningLanguages.contains(room.language) ||
                      followedHosts.contains(room.hostId))
                    room.id,
              };
        final recommendedRooms = visibleRooms
            .where((room) => preferredIds.contains(room.id))
            .toList();
        final recommendedIds = recommendedRooms.map((room) => room.id).toSet();
        final otherRooms = visibleRooms
            .where((room) => !recommendedIds.contains(room.id))
            .toList();
        _displayed = [...recommendedRooms, ...otherRooms];
        _displayedRecommendedIds = preferredIds;
        final availabilityUnknown = freshUpdate == null;
        _schedulePollExpiry(
          availabilityUnknown ? const [] : _displayed,
          now.millisecondsSinceEpoch,
        );
        final canStartRoom =
            voice.roomId == null && !voice.busy && _joiningRoomId == null;
        // Keep one verified recommendation stable while it stays eligible.
        // A cached REST row is never enough to advertise a featured live room.
        final liveIds =
            freshUpdate?.rooms.map((room) => room.id).toSet() ?? const {};
        final eligible = [
          for (final room in recommendedRooms)
            if (liveIds.contains(room.id)) room,
        ];
        final featured = voice.roomId != null || query.isNotEmpty
            ? null
            : eligible
                      .where((room) => room.id == _featuredRoomId)
                      .firstOrNull ??
                  (_scrollingRooms == null
                      ? eligible
                                .where(
                                  (room) => followedHosts.contains(room.hostId),
                                )
                                .firstOrNull ??
                            eligible.firstOrNull
                      : null);
        _featuredRoomId = featured?.id;

        return LiveDiscoveryView(
          scrollController: _scrollController,
          quickLanguages: _quickLanguages(profile, unhidden, language),
          onBrowsingScroll: _onBrowsingScroll,
          forYouOnly: forYou,
          onDiscoveryModeChanged: _setDiscoveryMode,
          searchOpen: _searchOpen.value,
          searchController: _search.value,
          onToggleSearch: _toggleSearch,
          onSearchChanged: _searchChanged,
          hasQuery: query.isNotEmpty,
          endedRoomIds: endedRoomIds,
          unlistedRoomIds: unlistedRoomIds,
          preferredLanguages: learningLanguages,
          followedHosts: followedHosts,
          selectedLanguage: language,
          prompt: prompt,
          featuredRoom: featured,
          recommendedRooms: recommendedRooms,
          otherRooms: otherRooms,
          hasRooms: visibleRooms.isNotEmpty,
          nowMillis: now.millisecondsSinceEpoch,
          hasHiddenRooms: allRooms.isNotEmpty && unhidden.isEmpty,
          loading: _loading,
          loadingMore: _loadingMore,
          liveDirectoryLoading: liveDirectory.isLoading && _rooms.isEmpty,
          liveDirectoryError: liveDirectory.hasError
              ? liveDirectory.error
              : null,
          loadError: _loadError,
          loadMoreError: _loadMoreError,
          canStartRoom: canStartRoom,
          currentRoomId: voice.roomId,
          confirmedRoomId: voice.joined?.room.id,
          joiningRoomId: _joiningRoomId,
          availabilityUnknown: availabilityUnknown,
          pinnedRoomIds: _pinnedRoomOrder.toSet(),
          imageOrigin: imageOrigin,
          onSelectLanguage: _selectLanguage,
          onClearFilters: _clearFilters,
          onOpenLanguagePicker: _openLanguagePicker,
          onRetryRooms: _retryRooms,
          onLoadMore: () => _loadNextPage(retry: true),
          onRefresh: () =>
              _loadRooms(retainResults: _rooms.isNotEmpty, refreshStream: true),
          onCreateRoom: voice.busy || _creatingRoom || _joiningRoomId != null
              ? null
              : () => _createRoom(allowRoomSwitch: true),
          onStartPrompt: () => _createRoom(
            title: prompt.discoveryCard?.creationTitle ?? prompt.topic,
            language: prompt.practiceLanguage,
          ),
          onRotatePrompt: _rotatePrompt,
          onOpenRoom: _openRoom,
          onOpenProfile: (userId) =>
              context.push('/people/${Uri.encodeComponent(userId)}'),
          onTogglePin: _togglePin,
          onHideRoom: _hideRoom,
        );
      },
    );
  }

  void _schedulePollExpiry(List<ListedRoom> rooms, int nowMillis) {
    int? nearest;
    for (final room in rooms) {
      final summary = room.engagement;
      if (summary == null || !summary.hasOpenPoll(nowMillis)) continue;
      final endsAt = summary.pollEndsAtMillis;
      if (endsAt != null && (nearest == null || endsAt < nearest)) {
        nearest = endsAt;
      }
    }
    if (_nextPollExpiry == nearest) return;
    _pollExpiryTimer?.cancel();
    _nextPollExpiry = nearest;
    if (nearest == null) return;
    _pollExpiryTimer = Timer(Duration(milliseconds: nearest - nowMillis), () {
      _nextPollExpiry = null;
      if (mounted) setState(() {});
    });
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
