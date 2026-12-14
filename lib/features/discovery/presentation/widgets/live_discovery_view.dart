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

class LiveDiscoveryView extends StatefulWidget {
  const LiveDiscoveryView({
    required this.scrollController,
    required this.searchController,
    required this.query,
    required this.quickLanguages,
    required this.preferredLanguage,
    required this.selectedLanguage,
    required this.prompt,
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
    required this.onStartPrompt,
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
  final String? preferredLanguage;
  final String? selectedLanguage;
  final DailyConversationPrompt prompt;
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
  final VoidCallback onStartPrompt;
  final ValueChanged<ListedRoom> onOpenRoom;
  final ValueChanged<String> onOpenProfile;
  final VoidCallback onRetryPage;
  final VoidCallback onLoadMore;

  @override
  State<LiveDiscoveryView> createState() => _LiveDiscoveryViewState();
}

class _LiveDiscoveryViewState extends State<LiveDiscoveryView> {
  late bool _searchExpanded = widget.query.isNotEmpty;

  @override
  void didUpdateWidget(covariant LiveDiscoveryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query.isNotEmpty) _searchExpanded = true;
  }

  void _openSearch() => setState(() => _searchExpanded = true);

  void _closeSearch() {
    FocusScope.of(context).unfocus();
    setState(() => _searchExpanded = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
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
          final isLoading =
              widget.loadingPage ||
              (widget.liveDirectoryLoading && !widget.hasRooms);

          return CustomScrollView(
            controller: widget.scrollController,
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
                    DailyConversationCard(
                      prompt: widget.prompt,
                      canStartRoom: widget.canCreateRoom,
                      onStartRoom: widget.onStartPrompt,
                    ),
                    const SizedBox(height: Space.xxl),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: Space.sm,
                            runSpacing: Space.xs,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  context.l.liveConversations,
                                  style: context.text.headlineMedium,
                                ),
                              ),
                              Text(
                                context.l.audioOnly,
                                style: context.text.bodyLarge?.copyWith(
                                  color: context.colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!_searchExpanded)
                          IconButton(
                            tooltip: context.l.searchLoadedRooms,
                            onPressed: _openSearch,
                            icon: const Icon(Icons.search),
                          )
                        else if (widget.query.isEmpty)
                          IconButton(
                            tooltip: context.l.close,
                            onPressed: _closeSearch,
                            icon: const Icon(Icons.close),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                    if (_searchExpanded) ...[
                      const SizedBox(height: Space.sm),
                      SearchBar(
                        controller: widget.searchController,
                        hintText: context.l.searchLoadedRooms,
                        leading: const Icon(Icons.search),
                        trailing: [
                          if (widget.searchController.text.isNotEmpty)
                            IconButton(
                              tooltip: context.l.clearSearch,
                              onPressed: widget.onClearSearch,
                              icon: const Icon(Icons.clear),
                            ),
                        ],
                        elevation: const WidgetStatePropertyAll(0),
                        onChanged: widget.onSearchChanged,
                      ),
                    ],
                    const SizedBox(height: Space.md),
                    DiscoveryLanguageFilters(
                      languages: widget.quickLanguages,
                      preferredLanguage: widget.preferredLanguage,
                      selectedLanguage: widget.selectedLanguage,
                      onSelected: widget.onSelectLanguage,
                      onMore: widget.onOpenLanguagePicker,
                    ),
                    if (widget.liveDirectoryError != null) ...[
                      const SizedBox(height: Space.sm),
                      RequestFeedback(
                        widget.liveDirectoryError!,
                        widget.onRetryLiveDirectory,
                      ),
                    ],
                    if (isLoading) ...[
                      const SizedBox(height: Space.sm),
                      const LinearProgressIndicator(),
                    ],
                  ],
                ),
              ),
              if (!widget.hasRooms &&
                  !isLoading &&
                  widget.liveDirectoryError == null &&
                  widget.pageError == null)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _emptyRoomsCard(context, widget.selectedLanguage),
                  ),
                ),
              if (widget.hasRooms && widget.rooms.isEmpty)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: EmptyContent(
                      icon: Icons.search_off,
                      text: context.l.noRooms,
                    ),
                  ),
                ),
              if (widget.rooms.isNotEmpty && contentWidth >= 600)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverList.builder(
                    itemCount: (widget.rooms.length + 1) ~/ 2,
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
                                context,
                                widget.rooms[firstIndex],
                              ),
                            ),
                            const SizedBox(width: Space.md),
                            Expanded(
                              child: secondIndex < widget.rooms.length
                                  ? _roomCard(
                                      context,
                                      widget.rooms[secondIndex],
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              if (widget.rooms.isNotEmpty && contentWidth < 600)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverList.builder(
                    itemCount: widget.rooms.length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: _roomCard(context, widget.rooms[index]),
                    ),
                  ),
                ),
              if (widget.pageError != null)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: RequestFeedback(
                      widget.pageError!,
                      widget.onRetryPage,
                    ),
                  ),
                ),
              if (widget.hasNext && widget.pageError == null)
                SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: horizontalPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: TextButton.icon(
                        onPressed: widget.loadingMore
                            ? null
                            : widget.onLoadMore,
                        icon: widget.loadingMore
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
              if (widget.loadingMore)
                const SliverToBoxAdapter(child: LinearProgressIndicator()),
              const SliverToBoxAdapter(child: SizedBox(height: 112)),
            ],
          );
        },
      ),
    ),
    floatingActionButton: widget.canCreateRoom
        ? FloatingActionButton(
            tooltip: context.l.startARoom,
            onPressed: widget.onCreateRoom,
            child: const Icon(Icons.add),
          )
        : null,
  );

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
              onPressed: () => widget.onSelectLanguage(null),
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
    imageOrigin: widget.imageOrigin,
    onOpenRoom: () => widget.onOpenRoom(room),
    onOpenProfile: widget.onOpenProfile,
  );
}
