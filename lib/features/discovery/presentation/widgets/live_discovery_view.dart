import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/discovery_language_filters.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';

class LiveDiscoveryView extends StatelessWidget {
  const LiveDiscoveryView({
    required this.scrollController,
    required this.searchController,
    required this.query,
    required this.quickLanguages,
    required this.selectedLanguage,
    required this.rooms,
    required this.hasRooms,
    required this.loadingPage,
    required this.liveDirectoryLoading,
    required this.liveDirectoryError,
    required this.pageError,
    required this.hasNext,
    required this.loadingMore,
    required this.canCreateRoom,
    required this.imageOrigin,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelectLanguage,
    required this.onOpenLanguagePicker,
    required this.onRetryLiveDirectory,
    required this.onCreateRoom,
    required this.onOpenRoom,
    required this.onOpenProfile,
    required this.onRetryPage,
    required this.onLoadMore,
    super.key,
  });

  final ScrollController scrollController;
  final TextEditingController searchController;
  final String query;
  final List<String> quickLanguages;
  final String? selectedLanguage;
  final List<ListedRoom> rooms;
  final bool hasRooms;
  final bool loadingPage;
  final bool liveDirectoryLoading;
  final Object? liveDirectoryError;
  final Object? pageError;
  final bool hasNext;
  final bool loadingMore;
  final bool canCreateRoom;
  final Uri imageOrigin;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String?> onSelectLanguage;
  final VoidCallback onOpenLanguagePicker;
  final VoidCallback onRetryLiveDirectory;
  final VoidCallback onCreateRoom;
  final ValueChanged<ListedRoom> onOpenRoom;
  final ValueChanged<String> onOpenProfile;
  final VoidCallback onRetryPage;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) => Scaffold(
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
          final isLoading = loadingPage || (liveDirectoryLoading && !hasRooms);

          return CustomScrollView(
            controller: scrollController,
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
                    SectionHeading(
                      context.l.liveConversations,
                      subtitle: context.l.audioOnly,
                    ),
                    const SizedBox(height: Space.lg),
                    SearchBar(
                      controller: searchController,
                      hintText: context.l.searchLoadedRooms,
                      leading: const Icon(Icons.search),
                      trailing: [
                        if (searchController.text.isNotEmpty)
                          IconButton(
                            tooltip: context.l.clearSearch,
                            onPressed: onClearSearch,
                            icon: const Icon(Icons.clear),
                          ),
                      ],
                      elevation: const WidgetStatePropertyAll(0),
                      onChanged: onSearchChanged,
                    ),
                    const SizedBox(height: Space.sm),
                    DiscoveryLanguageFilters(
                      languages: quickLanguages,
                      selectedLanguage: selectedLanguage,
                      onSelected: onSelectLanguage,
                      onMore: onOpenLanguagePicker,
                    ),
                    if (liveDirectoryError != null) ...[
                      const SizedBox(height: Space.sm),
                      RequestFeedback(
                        liveDirectoryError!,
                        onRetryLiveDirectory,
                      ),
                    ],
                    if (isLoading) ...[
                      const SizedBox(height: Space.sm),
                      const LinearProgressIndicator(),
                    ],
                  ],
                ),
              ),
              if (!hasRooms &&
                  !isLoading &&
                  liveDirectoryError == null &&
                  pageError == null)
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
                        if (selectedLanguage != null)
                          TextButton(
                            onPressed: () => onSelectLanguage(null),
                            child: Text(context.l.exploreAllLanguages),
                          ),
                      ],
                    ),
                  ),
                ),
              if (hasRooms && rooms.isEmpty)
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
                        if (selectedLanguage != null)
                          Align(
                            alignment: AlignmentDirectional.center,
                            child: TextButton(
                              onPressed: () => onSelectLanguage(null),
                              child: Text(context.l.exploreAllLanguages),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (rooms.isNotEmpty && contentWidth >= 600)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverList.builder(
                    itemCount: (rooms.length + 1) ~/ 2,
                    itemBuilder: (context, index) {
                      final firstIndex = index * 2;
                      final secondIndex = firstIndex + 1;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: Space.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _roomCard(context, rooms[firstIndex]),
                            ),
                            const SizedBox(width: Space.md),
                            Expanded(
                              child: secondIndex < rooms.length
                                  ? _roomCard(context, rooms[secondIndex])
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              if (rooms.isNotEmpty && contentWidth < 600)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverList.builder(
                    itemCount: rooms.length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: _roomCard(context, rooms[index]),
                    ),
                  ),
                ),
              if (pageError != null)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: RequestFeedback(pageError!, onRetryPage),
                  ),
                ),
              if (hasNext && pageError == null)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: TextButton.icon(
                        onPressed: loadingMore ? null : onLoadMore,
                        icon: loadingMore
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
              if (loadingMore)
                const SliverToBoxAdapter(child: LinearProgressIndicator()),
              const SliverToBoxAdapter(child: SizedBox(height: 112)),
            ],
          );
        },
      ),
    ),
    floatingActionButton: canCreateRoom
        ? FloatingActionButton.extended(
            onPressed: onCreateRoom,
            icon: const Icon(Icons.add),
            label: Text(context.l.createRoom),
          )
        : null,
  );

  Widget _roomCard(BuildContext context, ListedRoom room) => RoomDiscoveryCard(
    key: ValueKey('live-discovery-room-${room.id}'),
    room: room,
    imageOrigin: imageOrigin,
    onOpenRoom: () => onOpenRoom(room),
    onOpenProfile: onOpenProfile,
  );
}
