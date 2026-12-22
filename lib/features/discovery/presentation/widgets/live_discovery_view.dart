import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/daily_conversation_prompt.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/create_room_fab.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/daily_conversation_card.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/last_room_summary_card.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class LiveDiscoveryView extends StatelessWidget {
  const LiveDiscoveryView({
    required this.scrollController,
    required this.quickLanguages,
    required this.onBrowsingScroll,
    required this.forYouOnly,
    required this.onDiscoveryModeChanged,
    required this.searchOpen,
    required this.searchController,
    required this.onToggleSearch,
    required this.onSearchChanged,
    required this.hasQuery,
    required this.endedRoomIds,
    required this.unlistedRoomIds,
    required this.preferredLanguages,
    required this.followedHosts,
    required this.selectedLanguage,
    required this.prompt,
    required this.featuredRoom,
    required this.recommendedRooms,
    required this.otherRooms,
    required this.hasRooms,
    required this.nowMillis,
    required this.hasHiddenRooms,
    required this.loading,
    required this.loadingMore,
    required this.liveDirectoryLoading,
    required this.liveDirectoryError,
    required this.loadError,
    required this.loadMoreError,
    required this.canStartRoom,
    required this.currentRoomId,
    required this.confirmedRoomId,
    required this.joiningRoomId,
    required this.availabilityUnknown,
    required this.pinnedRoomIds,
    required this.imageOrigin,
    required this.onSelectLanguage,
    required this.onClearFilters,
    required this.onOpenLanguagePicker,
    required this.onRetryRooms,
    required this.onLoadMore,
    required this.onRefresh,
    required this.onStartPrompt,
    required this.onRotatePrompt,
    required this.onOpenRoom,
    required this.onOpenProfile,
    required this.onTogglePin,
    required this.onHideRoom,
    this.onCreateRoom,
    super.key,
  });

  final ScrollController scrollController;
  final List<String> quickLanguages;
  final ValueChanged<UserScrollNotification> onBrowsingScroll;
  final bool forYouOnly;
  final ValueChanged<bool> onDiscoveryModeChanged;
  final bool searchOpen;
  final TextEditingController searchController;
  final VoidCallback onToggleSearch;
  final VoidCallback onSearchChanged;
  final bool hasQuery;
  final Set<String> endedRoomIds;
  final Set<String> unlistedRoomIds;
  final Set<String> preferredLanguages;
  final Set<String> followedHosts;
  final String? selectedLanguage;
  final DailyConversationPrompt prompt;
  final ListedRoom? featuredRoom;
  final List<ListedRoom> recommendedRooms;
  final List<ListedRoom> otherRooms;
  final bool hasRooms;
  final int nowMillis;
  final bool hasHiddenRooms;
  final bool loading;
  final bool loadingMore;
  final bool liveDirectoryLoading;
  final Object? liveDirectoryError;
  final Object? loadError;
  final Object? loadMoreError;
  final bool canStartRoom;
  final String? currentRoomId;
  final String? confirmedRoomId;
  final String? joiningRoomId;
  final bool availabilityUnknown;
  final Set<String> pinnedRoomIds;
  final Uri imageOrigin;
  final ValueChanged<String?> onSelectLanguage;
  final VoidCallback onClearFilters;
  final VoidCallback onOpenLanguagePicker;
  final VoidCallback onRetryRooms;
  final VoidCallback onLoadMore;
  final Future<void> Function() onRefresh;
  final VoidCallback onStartPrompt;
  final VoidCallback onRotatePrompt;
  final ValueChanged<ListedRoom> onOpenRoom;
  final ValueChanged<String> onOpenProfile;
  final ValueChanged<String> onTogglePin;
  final ValueChanged<String> onHideRoom;
  final VoidCallback? onCreateRoom;

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    floatingActionButton: CreateRoomFab.visible(context)
        ? CreateRoomFab(onPressed: onCreateRoom)
        : null,
    body: Semantics(
      label: context.l.rooms,
      namesRoute: true,
      explicitChildNodes: true,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final horizontalPadding = SadaLayout.pageInset(bounds.maxWidth);
            final contentWidth = bounds.maxWidth - 2 * horizontalPadding;
            final isLoading = !hasRooms && (loading || liveDirectoryLoading);
            final showPrompt =
                canStartRoom &&
                !hasQuery &&
                !forYouOnly &&
                !hasRooms &&
                !hasHiddenRooms &&
                !isLoading &&
                liveDirectoryError == null &&
                loadError == null;

            return NotificationListener<UserScrollNotification>(
              onNotification: (notice) {
                onBrowsingScroll(notice);
                return false;
              },
              child: RefreshIndicator.adaptive(
                onRefresh: onRefresh,
                child: CustomScrollView(
                  controller: scrollController,
                  restorationId: 'live_discovery_scroll',
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (loading && hasRooms)
                      const SliverToBoxAdapter(
                        child: LinearProgressIndicator(minHeight: 2),
                      ),
                    SliverPadding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        horizontalPadding,
                        Space.sm,
                        horizontalPadding,
                        Space.lg,
                      ),
                      sliver: SliverList.list(
                        children: [
                          if (featuredRoom case final room?) ...[
                            _FeaturedRoomBanner(
                              room: room,
                              followedHost: followedHosts.contains(room.hostId),
                              joining: joiningRoomId == room.id,
                              onJoin: joiningRoomId == null
                                  ? () => onOpenRoom(room)
                                  : null,
                            ),
                            const SizedBox(height: Space.md),
                          ] else if (showPrompt) ...[
                            DailyConversationCard(
                              prompt: prompt,
                              onStartRoom: onStartPrompt,
                              onRotatePrompt: onRotatePrompt,
                            ),
                            const SizedBox(height: Space.md),
                          ],
                          if (!hasQuery) const LastRoomSummaryCard(),
                          DiscoveryDirectoryHeading(
                            liveCount: availabilityUnknown || isLoading
                                ? 0
                                : recommendedRooms.length + otherRooms.length,
                            trailing: IconButton(
                              tooltip: searchOpen
                                  ? MaterialLocalizations.of(context)
                                        .closeButtonTooltip
                                  : context.l.searchLoadedRooms,
                              icon: Icon(
                                searchOpen ? Icons.close : Icons.search,
                              ),
                              onPressed: onToggleSearch,
                            ),
                          ),
                          if (searchOpen) ...[
                            const SizedBox(height: Space.sm),
                            TextField(
                              key: const ValueKey('rooms-loaded-search'),
                              controller: searchController,
                              autofocus: true,
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: context.l.searchLoadedRooms,
                                isDense: true,
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: hasQuery
                                    ? IconButton(
                                        tooltip: context.l.clearSearch,
                                        onPressed: () {
                                          searchController.clear();
                                          onSearchChanged();
                                        },
                                        icon: const Icon(Icons.clear),
                                      )
                                    : null,
                              ),
                              onChanged: (_) => onSearchChanged(),
                            ),
                          ],
                          if (preferredLanguages.isNotEmpty) ...[
                            const SizedBox(height: Space.sm),
                            Wrap(
                              spacing: Space.sm,
                              runSpacing: Space.xs,
                              children: [
                                ChoiceChip(
                                  label: Text(context.l.discoveryAllRooms),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  selected: !forYouOnly,
                                  onSelected: (_) =>
                                      onDiscoveryModeChanged(false),
                                ),
                                ChoiceChip(
                                  label: Text(context.l.forYou),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  selected: forYouOnly,
                                  onSelected: (_) =>
                                      onDiscoveryModeChanged(true),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    PinnedHeaderSliver(
                      child: Material(
                        color: context.colors.surface,
                        child: Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            horizontalPadding,
                            Space.xs,
                            horizontalPadding,
                            Space.xs,
                          ),
                          child: DiscoveryLanguageFilters(
                            languages: quickLanguages,
                            selectedLanguage: selectedLanguage,
                            onSelected: onSelectLanguage,
                            onMore: onOpenLanguagePicker,
                          ),
                        ),
                      ),
                    ),
                    if (isLoading ||
                        liveDirectoryError != null ||
                        loadError != null)
                      SliverPadding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          horizontalPadding,
                          Space.sm,
                          horizontalPadding,
                          Space.sm,
                        ),
                        sliver: SliverList.list(
                          children: [
                            if (liveDirectoryError != null ||
                                loadError != null) ...[
                              const SizedBox(height: Space.sm),
                              RequestFeedback(
                                loadError ?? liveDirectoryError!,
                                onRetryRooms,
                              ),
                            ],
                            if (isLoading) ...[
                              const SizedBox(height: Space.sm),
                              const _RoomsLoadingState(),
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
                          child: _emptyRoomsCard(
                            context,
                            selectedLanguage,
                            hasHiddenRooms: hasHiddenRooms,
                          ),
                        ),
                      ),
                    ..._roomSlivers(
                      context,
                      rooms: recommendedRooms,
                      heading: forYouOnly ? null : context.l.forYou,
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
                    if (!hasQuery && (loadingMore || loadMoreError != null))
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            horizontalPadding,
                            Space.sm,
                            horizontalPadding,
                            Space.md,
                          ),
                          child: loadMoreError == null
                              ? const Center(
                                  child: SadaLoadingIndicator(showLabel: true),
                                )
                              : RequestFeedback(loadMoreError!, onLoadMore),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height:
                            Space.lg + CreateRoomFab.scrollClearance(context),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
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

  Widget _emptyRoomsCard(
    BuildContext context,
    String? language, {
    required bool hasHiddenRooms,
  }) => Card(
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.large,
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        children: [
          Material(
            color: context.colors.primaryContainer,
            shape: SadaShapes.large,
            child: SizedBox.square(
              dimension: 52,
              child: Icon(
                language == null ? Icons.mic_none : Icons.translate,
                color: context.colors.onPrimaryContainer,
                size: 24,
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          Text(
            hasQuery
                ? context.l.discoveryNoLoadedMatches
                : forYouOnly
                ? context.l.discoveryNoPreferredRooms
                : hasHiddenRooms
                ? context.l.noRooms
                : language == null
                ? context.l.quietRoomsTitle
                : context.l.noRoomsInLanguage(languageLabel(context, language)),
            textAlign: TextAlign.center,
            style: context.text.titleLarge,
          ),
          const SizedBox(height: Space.xs),
          if (!hasHiddenRooms && !hasQuery && !forYouOnly)
            Text(
              language == null
                  ? context.l.quietRoomsMessage
                  : context.l.tryAllLanguages,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          if (hasQuery || forYouOnly || hasHiddenRooms || language != null)
            const SizedBox(height: Space.md),
          if (hasQuery)
            FilledButton.tonal(
              style: context.tonalActionStyle,
              onPressed: () {
                searchController.clear();
                onSearchChanged();
              },
              child: Text(context.l.clearSearch),
            )
          else if (forYouOnly)
            FilledButton.tonal(
              style: context.tonalActionStyle,
              onPressed: () => onDiscoveryModeChanged(false),
              child: Text(context.l.discoveryAllRooms),
            )
          else if (hasHiddenRooms)
            FilledButton.tonal(
              style: context.tonalActionStyle,
              onPressed: onClearFilters,
              child: Text(context.l.clearFilters),
            )
          else if (language != null)
            FilledButton.tonal(
              style: context.tonalActionStyle,
              onPressed: () => onSelectLanguage(null),
              child: Text(context.l.allLanguages),
            ),
        ],
      ),
    ),
  );

  Widget _roomCard(BuildContext context, ListedRoom room) => RoomDiscoveryCard(
    key: ValueKey('live-discovery-room-${room.id}'),
    room: room,
    imageOrigin: imageOrigin,
    currentRoom: room.id == currentRoomId,
    membershipConfirmed: room.id == confirmedRoomId,
    nowMillis: nowMillis,
    recommended: preferredLanguages.contains(room.language),
    followedHost: followedHosts.contains(room.hostId),
    availabilityUnknown:
        availabilityUnknown || unlistedRoomIds.contains(room.id),
    ended: endedRoomIds.contains(room.id),
    joinBlocked: joiningRoomId != null || unlistedRoomIds.contains(room.id),
    joining: joiningRoomId == room.id,
    pinned: pinnedRoomIds.contains(room.id),
    onAction: () {
      if (availabilityUnknown && room.id != currentRoomId) {
        onRetryRooms();
      } else {
        onOpenRoom(room);
      }
    },
    onTogglePin: () => onTogglePin(room.id),
    onHide: () => onHideRoom(room.id),
    onOpenProfile: onOpenProfile,
  );
}

/// Shared directory heading for the signed-in app and its offline preview.
class DiscoveryDirectoryHeading extends StatelessWidget {
  const DiscoveryDirectoryHeading({
    required this.liveCount,
    this.trailing,
    super.key,
  });

  final int liveCount;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final title = Wrap(
      spacing: Space.sm,
      runSpacing: Space.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l.discoveryHappeningNow,
            style: context.text.titleLarge,
          ),
        ),
        if (liveCount > 0)
          Text(
            context.l.discoveryLiveCount(liveCount),
            style: context.text.labelLarge?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
      ],
    );
    final action = trailing;
    if (action == null) return title;
    return Row(
      children: [
        Expanded(child: title),
        action,
      ],
    );
  }
}

class _FeaturedRoomBanner extends StatelessWidget {
  const _FeaturedRoomBanner({
    required this.room,
    required this.followedHost,
    required this.joining,
    required this.onJoin,
  });

  final ListedRoom room;
  final bool followedHost;
  final bool joining;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    // The screen only supplies a featured room from a fresh live snapshot.
    final accent = joining ? SadaAccent.ocean : SadaAccent.featuredRoom;
    final tone = accent.colors(context.colors);
    final foreground = tone.onContainer;
    return Card(
      key: const ValueKey('discovery-featured-room'),
      margin: EdgeInsets.zero,
      color: tone.container,
      shape: SadaShapes.expressiveSurface,
      clipBehavior: Clip.antiAlias,
      child: AnimatedContainer(
        duration: SadaMotion.duration(context, SadaMotion.standard),
        curve: SadaMotion.effectsCurve,
        decoration: BoxDecoration(color: tone.container),
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SadaAccentIcon(
                  icon: joining ? Icons.sync : Icons.sensors,
                  accent: joining ? SadaAccent.ocean : SadaAccent.featuredRoom,
                  extent: Space.xxl,
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    followedHost
                        ? context.l.roomRecommendationFollowedHost
                        : context.l.forYouLanguage(
                            languageLabel(context, room.language),
                          ),
                    style: context.text.labelMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text(
              room.title,
              style: context.text.titleLarge?.copyWith(color: foreground),
            ),
            const SizedBox(height: Space.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: onJoin,
                child: Text(
                  joining ? context.l.joining : context.l.join,
                  semanticsLabel: joining
                      ? context.l.roomJoiningStatus(room.title)
                      : context.l.roomJoinNamed(room.title),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomsLoadingState extends StatelessWidget {
  const _RoomsLoadingState();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: context.l.loadingRooms,
    child: Column(
      children: [
        for (var index = 0; index < 2; index++) ...[
          if (index > 0) const SizedBox(height: Space.sm),
          Card(
            margin: EdgeInsets.zero,
            color: context.colors.surfaceContainerLow,
            shape: SadaShapes.large,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonLine(width: index == 0 ? 116 : 88, height: 14),
                  const SizedBox(height: Space.md),
                  _SkeletonLine(width: double.infinity, height: 20),
                  const SizedBox(height: Space.sm),
                  Row(
                    children: [
                      const CircleAvatar(radius: 16),
                      const SizedBox(width: Space.sm),
                      const Expanded(child: _SkeletonLine(height: 14)),
                      _SkeletonLine(width: 76, height: 38),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({this.width, required this.height});

  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: ShapeDecoration(
      color: context.colors.surfaceContainerHigh,
      shape: SadaShapes.small,
    ),
  );
}
