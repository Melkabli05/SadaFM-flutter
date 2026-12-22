import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/expressive_navigation.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/rooms_nav_tuck_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/preview_discovery_language.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/join_demo_room.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';

import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/create_room_fab.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/daily_conversation_card.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/live_discovery_view.dart';

class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key});
  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  static const _topRevealThreshold = 16.0;
  static const _minScrollableExtent = 160.0;
  static const _tuckTravel = 56.0;
  static const _revealTravel = 20.0;

  int promptRotation = 0;
  double _travel = 0;
  int _direction = 0;
  bool _suspended = false;

  bool _onScroll(ScrollNotification notification) {
    if (_suspended) return false;
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final notifier = ref.read(roomsNavTuckProvider.notifier);
    if (MediaQuery.accessibleNavigationOf(context)) {
      notifier.reveal();
      return false;
    }
    final metrics = notification.metrics;
    if (metrics.maxScrollExtent < _minScrollableExtent ||
        metrics.pixels <= _topRevealThreshold) {
      _travel = 0;
      _direction = 0;
      notifier.reveal();
      return false;
    }
    // Ignore overscroll bounce and non-user updates (programmatic jumps / layout).
    if (metrics.pixels < metrics.minScrollExtent ||
        metrics.pixels > metrics.maxScrollExtent) {
      return false;
    }
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      final delta = notification.scrollDelta ?? 0;
      if (delta == 0) return false;
      final dir = delta > 0 ? 1 : -1;
      if (dir != _direction) {
        _direction = dir;
        _travel = 0;
      }
      _travel += delta.abs();
      if (_direction > 0 && _travel >= _tuckTravel) {
        notifier.tuck();
      } else if (_direction < 0 && _travel >= _revealTravel) {
        notifier.reveal();
      }
    }
    return false;
  }

  Future<void> _openFilterSheet(Iterable<String> preferredLanguages) async {
    _suspended = true;
    ref.read(roomsNavTuckProvider.notifier).reveal();
    await showDiscoveryLanguagePicker(
      context,
      selectedLanguage: ref.read(previewDiscoveryLanguageProvider),
      preferredLanguages: preferredLanguages,
      onSelected: ref.read(previewDiscoveryLanguageProvider.notifier).select,
    );
    _suspended = false;
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(previewDiscoveryLanguageProvider);
    final selectLanguage = ref
        .read(previewDiscoveryLanguageProvider.notifier)
        .select;
    final local = ref.watch(roomSessionProvider).room;
    final learning = ref.watch(profileProvider).learning;
    final roomsById = {for (final room in demoRooms) room.id: room};
    if (local != null) roomsById[local.id] = local;
    final rooms = <DemoRoom>[
      if (filter != null)
        ...roomsById.values.where((room) => room.language == filter)
      else ...[
        ?local,
        for (final room in roomsById.values)
          if (room.id != local?.id && learning.containsKey(room.language)) room,
        for (final room in roomsById.values)
          if (room.id != local?.id && !learning.containsKey(room.language))
            room,
      ],
    ];
    final prompt = DailyConversationPrompt.forLanguage(
      filter ?? learning.keys.firstOrNull ?? 'en',
      rotation: promptRotation,
    );
    final showCreate = CreateRoomFab.visible(context);
    final bottomClearance = showCreate
        ? MediaQuery.paddingOf(context).bottom +
              CreateRoomFab.scrollClearance(context) +
              Space.sm
        : local == null
        ? MediaQuery.paddingOf(context).bottom +
              SadaExpressiveNavigation.createExtent +
              Space.xl
        : Space.xl;

    Widget card(DemoRoom room) => RoomDiscoveryCard(
      key: ValueKey('preview-discovery-room-${room.id}'),
      room: ListedRoom(
        room.id,
        room.title,
        room.topic ?? '',
        room.language,
        room.host,
        room.count,
        demoAvatarFor(room.host),
        [
          for (final name in room.speakers)
            if (name != room.host)
              RoomSpeakerPreview('speaker-$name', name, demoAvatarFor(name)),
        ],
      ),
      imageOrigin: Uri(),
      currentRoom: room.id == local?.id,
      membershipConfirmed: room.id == local?.id,
      availabilityUnknown: false,
      joining: false,
      pinned: false,
      onAction: () {
        ref.read(roomsNavTuckProvider.notifier).reveal();
        joinDemoRoom(context, ref, room);
      },
    );

    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: showCreate
          ? CreateRoomFab(onPressed: () => createDemoRoom(context, ref))
          : null,
      body: Semantics(
        label: context.l.rooms,
        namesRoute: true,
        explicitChildNodes: true,
        child: SafeArea(
          bottom: false,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: LayoutBuilder(
              builder: (context, bounds) {
                final contentWidth =
                    bounds.maxWidth - 2 * SadaLayout.pageInset(bounds.maxWidth);
                final wide = RoomDiscoveryCard.useGrid(context, contentWidth);
                return PageBody(
                  topPadding: Space.sm,
                  bottomPadding: bottomClearance,
                  children: [
                    const DemoNote(),
                    if (local == null) ...[
                      DailyConversationCard(
                        prompt: prompt,
                        onStartRoom: () =>
                            createDemoRoom(context, ref, prompt: prompt),
                        onRotatePrompt: () => setState(() => promptRotation++),
                      ),
                      const SizedBox(height: Space.md),
                    ],
                    DiscoveryDirectoryHeading(liveCount: rooms.length),
                    const SizedBox(height: Space.sm),
                    DiscoveryLanguageFilters(
                      languages: {'en', 'fr', 'ar', ?local?.language}.toList(),
                      selectedLanguage: filter,
                      onSelected: selectLanguage,
                      onMore: () => _openFilterSheet(learning.keys),
                    ),
                    const SizedBox(height: Space.md),
                    if (rooms.isEmpty)
                      EmptyContent(
                        icon: Icons.search_off,
                        text: context.l.noRooms,
                        action: filter == null
                            ? null
                            : TextButton(
                                onPressed: () => selectLanguage(null),
                                child: Text(context.l.allLanguages),
                              ),
                      ),
                    for (
                      var index = 0;
                      index < rooms.length;
                      index += wide ? 2 : 1
                    )
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.sm),
                        child: !wide
                            ? card(rooms[index])
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: Space.md,
                                children: [
                                  Expanded(child: card(rooms[index])),
                                  Expanded(
                                    child: index + 1 < rooms.length
                                        ? card(rooms[index + 1])
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> createDemoRoom(
  BuildContext context,
  WidgetRef ref, {
  DailyConversationPrompt? prompt,
}) async {
  final profile = ref.read(profileProvider);
  final active = ref.read(roomSessionProvider).room;
  final id = await showCreateRoomSheet(
    context,
    allowRoomSwitch: true,
    initialTitle: prompt?.topic,
    initialLanguage:
        prompt?.practiceLanguage ?? ref.read(previewDiscoveryLanguageProvider),
    preview: (
      profile: MemberProfile(
        'preview-self',
        profile.name,
        'jilali',
        'ar',
        profile.learning.keys.toList(),
        profile.bio,
        null,
        nativeLanguages: const ['ar'],
      ),
      activeRoomId: active?.id,
      activeTitle: active?.title,
      open:
          ({
            required title,
            required topic,
            required practiceLanguage,
            required speakerLanguage,
            required maxStageSeats,
          }) {
            if (!context.mounted ||
                ref.read(roomSessionProvider).room?.id != active?.id) {
              return null;
            }
            final room = DemoRoom(
              'local-${DateTime.now().microsecondsSinceEpoch}',
              title,
              practiceLanguage,
              profile.name,
              1,
              owned: true,
              topic: topic,
              nativeLanguage: speakerLanguage,
              maxStageSeats: maxStageSeats,
            );
            ref.read(roomSessionProvider.notifier).join(room);
            return room.id;
          },
    ),
  );
  if (context.mounted && id != null) context.push('/room/$id');
}
