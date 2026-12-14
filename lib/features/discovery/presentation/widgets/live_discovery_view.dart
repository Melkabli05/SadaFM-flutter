import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/daily_conversation_card.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class LiveDiscoveryView extends StatelessWidget {
  const LiveDiscoveryView({
    required this.scrollController,
    required this.quickLanguages,
    required this.preferredLanguages,
    required this.selectedLanguage,
    required this.prompt,
    required this.recommendedRoom,
    required this.recommendedRooms,
    required this.otherRooms,
    required this.hasRooms,
    required this.loading,
    required this.liveDirectoryLoading,
    required this.liveDirectoryError,
    required this.loadError,
    required this.showBanner,
    required this.canStartRoom,
    required this.currentRoomId,
    required this.joiningRoomId,
    required this.availabilityUnknown,
    required this.pinnedRoomIds,
    required this.imageOrigin,
    required this.onSelectLanguage,
    required this.onOpenLanguagePicker,
    required this.onRetryRooms,
    required this.onStartPrompt,
    required this.onJoinRecommendedRoom,
    required this.onOpenRoom,
    required this.onOpenProfile,
    required this.onTogglePin,
    required this.onHideRoom,
    super.key,
  });

  final ScrollController scrollController;
  final List<String> quickLanguages;
  final Set<String> preferredLanguages;
  final String? selectedLanguage;
  final DailyConversationPrompt prompt;
  final ListedRoom? recommendedRoom;
  final List<ListedRoom> recommendedRooms;
  final List<ListedRoom> otherRooms;
  final bool hasRooms;
  final bool loading;
  final bool liveDirectoryLoading;
  final Object? liveDirectoryError;
  final Object? loadError;
  final bool showBanner;
  final bool canStartRoom;
  final String? currentRoomId;
  final String? joiningRoomId;
  final bool availabilityUnknown;
  final Set<String> pinnedRoomIds;
  final Uri imageOrigin;
  final ValueChanged<String?> onSelectLanguage;
  final VoidCallback onOpenLanguagePicker;
  final VoidCallback onRetryRooms;
  final VoidCallback onStartPrompt;
  final ValueChanged<ListedRoom> onJoinRecommendedRoom;
  final ValueChanged<ListedRoom> onOpenRoom;
  final ValueChanged<String> onOpenProfile;
  final ValueChanged<String> onTogglePin;
  final ValueChanged<String> onHideRoom;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, bounds) {
          const maxContentWidth = SadaBreakpoints.contentMaxWidth;
          final horizontalPadding =
              bounds.maxWidth > maxContentWidth + 2 * Space.page
              ? (bounds.maxWidth - maxContentWidth) / 2
              : bounds.maxWidth < SadaBreakpoints.extraCompact
              ? Space.lg
              : Space.page;
          final contentWidth = bounds.maxWidth - 2 * horizontalPadding;
          final isLoading = loading || (liveDirectoryLoading && !hasRooms);

          return CustomScrollView(
            controller: scrollController,
            restorationId: 'live_discovery_scroll',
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
                    if (showBanner) ...[
                      DailyConversationCard(
                        prompt: prompt,
                        recommendedRoom: recommendedRoom,
                        canStartRoom: canStartRoom,
                        onStartRoom: onStartPrompt,
                        onJoinRecommendedRoom: () {
                          final room = recommendedRoom;
                          if (room != null) onJoinRecommendedRoom(room);
                        },
                      ),
                      const SizedBox(height: Space.xxl),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              context.l.liveConversations,
                              style: context.text.headlineMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.sm),
                        Text(
                          context.l.audioOnly,
                          style: context.text.bodyLarge?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.md),
                    DiscoveryLanguageFilters(
                      languages: quickLanguages,
                      preferredLanguages: preferredLanguages,
                      selectedLanguage: selectedLanguage,
                      onSelected: onSelectLanguage,
                      onMore: onOpenLanguagePicker,
                    ),
                    if (liveDirectoryError != null || loadError != null) ...[
                      const SizedBox(height: Space.sm),
                      RequestFeedback(
                        loadError ?? liveDirectoryError!,
                        onRetryRooms,
                      ),
                    ],
                    if (isLoading) ...[
                      const SizedBox(height: Space.sm),
                      _RoomsLoadingState(),
                    ],
                  ],
                ),
              ),
              if (!hasRooms &&
                  !isLoading &&
                  liveDirectoryError == null &&
                  loadError == null)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _emptyRoomsCard(context, selectedLanguage),
                  ),
                ),
              if (hasRooms && recommendedRooms.isEmpty && otherRooms.isEmpty)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: EmptyContent(
                      icon: Icons.mic_none,
                      text: context.l.noOpenRooms,
                    ),
                  ),
                ),
              ..._roomSlivers(
                context,
                rooms: recommendedRooms,
                heading: context.l.forYou,
                contentWidth: contentWidth,
                horizontalPadding: horizontalPadding,
              ),
              ..._roomSlivers(
                context,
                rooms: otherRooms,
                heading: recommendedRooms.isEmpty
                    ? null
                    : context.l.moreHappeningNow,
                contentWidth: contentWidth,
                horizontalPadding: horizontalPadding,
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 112)),
            ],
          );
        },
      ),
    ),
  );

  List<Widget> _roomSlivers(
    BuildContext context, {
    required List<ListedRoom> rooms,
    required String? heading,
    required double contentWidth,
    required double horizontalPadding,
  }) {
    if (rooms.isEmpty) return const [];
    final wide = contentWidth >= SadaBreakpoints.discoveryGrid;
    return [
      if (heading != null)
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            horizontalPadding,
            Space.sm,
            horizontalPadding,
            Space.xs,
          ),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              header: true,
              child: Text(heading, style: context.text.titleMedium),
            ),
          ),
        ),
      SliverPadding(
        padding: EdgeInsetsDirectional.symmetric(horizontal: horizontalPadding),
        sliver: wide
            ? SliverList.builder(
                itemCount: (rooms.length + 1) ~/ 2,
                itemBuilder: (context, index) {
                  final first = index * 2;
                  final second = first + 1;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: Space.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _roomCard(context, rooms[first])),
                        const SizedBox(width: Space.md),
                        Expanded(
                          child: second < rooms.length
                              ? _roomCard(context, rooms[second])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  );
                },
              )
            : SliverList.builder(
                itemCount: rooms.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: _roomCard(context, rooms[index]),
                ),
              ),
      ),
    ];
  }

  Widget _emptyRoomsCard(BuildContext context, String? language) => Card(
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.extraExtraLarge,
    child: Padding(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        children: [
          Material(
            color: context.colors.primaryContainer,
            shape: SadaShapes.large,
            child: SizedBox.square(
              dimension: 64,
              child: Icon(
                Icons.translate,
                color: context.colors.onPrimaryContainer,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          Text(
            language == null
                ? context.l.noOpenRooms
                : context.l.noRoomsInLanguage(languageLabel(context, language)),
            textAlign: TextAlign.center,
            style: context.text.headlineSmall,
          ),
          if (language != null) ...[
            const SizedBox(height: Space.md),
            FilledButton.tonal(
              onPressed: () => onSelectLanguage(null),
              style: FilledButton.styleFrom(
                backgroundColor: context.colors.primaryContainer,
                foregroundColor: context.colors.onPrimaryContainer,
              ),
              child: Text(context.l.allLanguages),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _roomCard(BuildContext context, ListedRoom room) => RoomDiscoveryCard(
    key: ValueKey('live-discovery-room-${room.id}'),
    room: room,
    imageOrigin: imageOrigin,
    currentRoom: room.id == currentRoomId,
    availabilityUnknown: availabilityUnknown,
    joining: joiningRoomId == room.id,
    pinned: pinnedRoomIds.contains(room.id),
    onAction: () => onOpenRoom(room),
    onRetry: onRetryRooms,
    onTogglePin: () => onTogglePin(room.id),
    onHide: () => onHideRoom(room.id),
    onOpenProfile: onOpenProfile,
  );
}

class _RoomsLoadingState extends StatelessWidget {
  const _RoomsLoadingState();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Card(
      margin: EdgeInsets.zero,
      color: context.colors.surfaceContainer,
      shape: SadaShapes.large,
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 36,
              child: CircularProgressIndicator(
                color: context.colors.primary,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: Space.sm),
            Text(context.l.loadingRooms),
          ],
        ),
      ),
    ),
  );
}
