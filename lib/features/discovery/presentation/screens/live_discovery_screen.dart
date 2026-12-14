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
import 'package:sadafm_mobile/features/discovery/presentation/widgets/open_room_sheet.dart';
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
  final ScrollController _scrollController = ScrollController();
  final Map<String, ListedRoom> _rooms = {};
  final List<String> _pinnedRoomOrder = [];
  final Set<String> _hiddenRoomIds = {};
  int _loadGeneration = 0;
  bool _loading = false;
  bool _restoreScrollAfterLoad = false;
  String? _joiningRoomId;
  Object? _loadError;

  @override
  String? get restorationId => 'live_discovery';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_selectedLanguage, 'selected_language');
    registerForRestoration(_languageChosen, 'language_chosen');
    registerForRestoration(_scrollOffset, 'scroll_offset');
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
    if (_restoreScrollAfterLoad || !_scrollController.hasClients) return;
    _scrollOffset.value = _scrollController.position.pixels;
  }

  void _restoreScrollOffsetAfterLoad() {
    if (!_restoreScrollAfterLoad) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      _scrollController.jumpTo(
        _scrollOffset.value
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble(),
      );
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
    unawaited(_loadRooms());
  }

  Future<void> _loadRooms() async {
    final generation = ++_loadGeneration;
    final language = _selectedLanguage.value;
    setState(() {
      _loading = true;
      _loadError = null;
      _rooms.clear();
      _hiddenRoomIds.clear();
    });
    try {
      final page = await ref
          .read(roomDirectoryPageLoaderProvider)
          .load(language: language, size: 100);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _rooms.addEntries(page.rooms.map((room) => MapEntry(room.id, room)));
      });
    } catch (error) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loadError = error);
      }
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loading = false);
        _restoreScrollOffsetAfterLoad();
      }
    }
  }

  Future<void> _openRoom(ListedRoom room) async {
    if (_joiningRoomId != null) return;
    setState(() => _joiningRoomId = room.id);
    await context.push('/room/${Uri.encodeComponent(room.id)}');
    if (mounted && _joiningRoomId == room.id) {
      setState(() => _joiningRoomId = null);
    }
  }

  Future<void> _createRoom({String? title, String? language}) async {
    final id = await showOpenRoomSheet(
      context,
      initialTitle: title,
      initialLanguage: language,
    );
    if (id != null && mounted) {
      await context.push('/room/${Uri.encodeComponent(id)}');
    }
  }

  Future<void> _openLanguagePicker() => showDiscoveryLanguagePicker(
    context,
    selectedLanguage: _selectedLanguage.value,
    onSelected: _selectLanguage,
  );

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
    final prompt = DailyConversationPrompt.forLanguage(promptLanguage);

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
        final recommendedRoom = voice.roomId == null
            ? recommendedRooms.firstOrNull
            : null;

        return LiveDiscoveryView(
          scrollController: _scrollController,
          quickLanguages: _quickLanguages(profile, visibleRooms, language),
          preferredLanguages: learningLanguages,
          selectedLanguage: language,
          prompt: prompt,
          recommendedRoom: recommendedRoom,
          recommendedRooms: recommendedRooms,
          otherRooms: otherRooms,
          hasRooms: allRooms.isNotEmpty,
          loading: _loading,
          liveDirectoryLoading: liveDirectory.isLoading && _rooms.isEmpty,
          liveDirectoryError: liveDirectory.hasError
              ? liveDirectory.error
              : null,
          loadError: _loadError,
          showBanner: voice.roomId == null && !voice.busy,
          canStartRoom: voice.roomId == null && !voice.busy,
          currentRoomId: voice.roomId,
          joiningRoomId: _joiningRoomId,
          availabilityUnknown: liveDirectory.hasError,
          pinnedRoomIds: _pinnedRoomOrder.toSet(),
          imageOrigin: imageOrigin,
          onSelectLanguage: _selectLanguage,
          onOpenLanguagePicker: _openLanguagePicker,
          onRetryRooms: () {
            ref.invalidate(liveDirectoryProvider(language));
            unawaited(_loadRooms());
          },
          onStartPrompt: () => _createRoom(
            title: prompt.topic,
            language: prompt.practiceLanguage,
          ),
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
