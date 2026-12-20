import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_item.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/people_browse_header.dart';

class MemberDirectoryView extends StatelessWidget {
  const MemberDirectoryView({
    required this.title,
    required this.list,
    required this.view,
    required this.searchController,
    required this.spokenOptions,
    required this.learningOptions,
    required this.spokenLanguage,
    required this.learningLanguage,
    required this.members,
    required this.imageOrigin,
    required this.isLoading,
    required this.isLoadingMore,
    required this.error,
    required this.moreError,
    required this.nextPage,
    required this.busyMemberIds,
    required this.scrollController,
    required this.onSearch,
    required this.onClearSearch,
    required this.onSelectView,
    required this.onOpenFilters,
    required this.onSelectSpokenLanguage,
    required this.onClearFilters,
    required this.onRemoveSpokenFilter,
    required this.onRemoveLearningFilter,
    required this.onRefresh,
    required this.onRetry,
    required this.onLoadMore,
    required this.onOpenMatchInfo,
    required this.onOpenProfile,
    required this.onToggleFollow,
    required this.onOpenLiveNotifications,
    required this.onBlock,
    required this.onJoinRoom,
    required this.onOpenProfileSetup,
    this.newFollowerIds = const {},
    this.knownChatPeers = const {},
    super.key,
  });

  final String title;
  final String list;
  final String view;
  final TextEditingController searchController;
  final List<LanguageOption> spokenOptions;
  final List<LanguageOption> learningOptions;
  final String? spokenLanguage;
  final String? learningLanguage;
  final List<MemberSummary> members;
  final Uri imageOrigin;
  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;
  final Object? moreError;
  final MemberQuery? nextPage;
  final Set<String> busyMemberIds;
  final Set<String> newFollowerIds, knownChatPeers;
  final ScrollController scrollController;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onSelectView;
  final VoidCallback onOpenFilters;
  final ValueChanged<String?> onSelectSpokenLanguage;
  final VoidCallback onClearFilters;
  final VoidCallback onRemoveSpokenFilter;
  final VoidCallback onRemoveLearningFilter;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final ValueChanged<MemberQuery> onLoadMore;
  final VoidCallback onOpenMatchInfo;
  final ValueChanged<MemberSummary> onOpenProfile;
  final ValueChanged<MemberSummary> onToggleFollow;
  final ValueChanged<MemberSummary> onOpenLiveNotifications;
  final ValueChanged<MemberSummary> onBlock;
  final ValueChanged<MemberSummary> onJoinRoom;
  final VoidCallback onOpenProfileSetup;

  bool get _isDirectory => list == 'matches' || list == 'explore';
  bool get _isConnections => list == 'followers' || list == 'following';
  bool get _isForYou => view == 'for-you';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_isDirectory) ...[
            ListenableBuilder(
              listenable: searchController,
              builder: (context, _) =>
                  _isForYou && searchController.text.trim().isEmpty
                  ? IconButton(
                      tooltip: context.l.partnerMatchInfoTitle,
                      onPressed: onOpenMatchInfo,
                      icon: const Icon(Icons.info_outline),
                    )
                  : const SizedBox.shrink(),
            ),
            IconButton(
              tooltip: context.l.refresh,
              onPressed: isLoading ? null : onRefresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final contentWidth =
                bounds.maxWidth - 2 * SadaLayout.pageInset(bounds.maxWidth);
            final columns =
                _isDirectory &&
                    _isForYou &&
                    contentWidth >= SadaBreakpoints.discoveryGrid &&
                    !SadaLayout.stacksForLargeText(context, at: 16)
                ? 2
                : 1;
            final resultRows = (members.length + columns - 1) ~/ columns;
            final footer = _buildFooter(context);
            return RefreshIndicator.adaptive(
              onRefresh: onRefresh,
              child: PageBody.builder(
                scrollController: scrollController,
                topPadding: Space.sm,
                itemCount: 1 + resultRows + footer.length,
                itemBuilder: (context, index) {
                  if (index == 0) return _buildControls(context);
                  final row = index - 1;
                  if (row >= resultRows) return footer[row - resultRows];
                  final first = row * columns;
                  if (columns == 1) return _buildMemberItem(first);
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Space.sm,
                    children: [
                      Expanded(child: _buildMemberItem(first)),
                      Expanded(
                        child: first + 1 < members.length
                            ? _buildMemberItem(first + 1)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildControls(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_isDirectory) ...[
        PeopleBrowseHeader(
          view: view,
          searchController: searchController,
          spokenOptions: spokenOptions,
          learningOptions: learningOptions,
          spokenLanguage: spokenLanguage,
          learningLanguage: learningLanguage,
          onSearch: onSearch,
          onClearSearch: onClearSearch,
          onSearchAll: onClearFilters,
          onSelectView: onSelectView,
          onOpenFilters: onOpenFilters,
          onSelectSpokenLanguage: onSelectSpokenLanguage,
          onRemoveSpokenFilter: onRemoveSpokenFilter,
          onRemoveLearningFilter: onRemoveLearningFilter,
        ),
        const SizedBox(height: Space.sm),
      ],
      if (_isConnections) ...[
        LayoutBuilder(
          builder: (context, bounds) => SegmentedButton<String>(
            direction:
                MediaQuery.textScalerOf(context).scale(14) > 20 ||
                    bounds.maxWidth < 220
                ? Axis.vertical
                : Axis.horizontal,
            segments: [
              ButtonSegment(
                value: 'followers',
                label: Text(context.l.followers),
              ),
              ButtonSegment(
                value: 'following',
                label: Text(context.l.following),
              ),
            ],
            selected: {view},
            showSelectedIcon: false,
            onSelectionChanged: (selected) => onSelectView(selected.single),
          ),
        ),
        const SizedBox(height: Space.sm),
        ListenableBuilder(
          listenable: searchController,
          builder: (context, _) => SearchBar(
            controller: searchController,
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: WidgetStatePropertyAll(
              context.colors.surfaceContainer,
            ),
            hintText: context.l.searchConnections,
            leading: const Icon(Icons.search),
            trailing: [
              if (searchController.text.isNotEmpty)
                IconButton(
                  tooltip: context.l.clearSearch,
                  onPressed: onClearSearch,
                  icon: const Icon(Icons.clear),
                ),
            ],
            onChanged: onSearch,
          ),
        ),
        const SizedBox(height: Space.sm),
      ],
    ],
  );

  List<Widget> _buildFooter(BuildContext context) => [
    if (error != null && members.isEmpty)
      _buildError(context, error!)
    else if (isLoading && members.isEmpty)
      const Padding(
        padding: EdgeInsets.symmetric(vertical: Space.xxl),
        child: Center(child: CircularProgressIndicator()),
      )
    else if (members.isEmpty)
      _buildEmptyState(context)
    else if (error != null)
      Padding(
        padding: const EdgeInsets.only(top: Space.md),
        child: RequestFeedback(error!, onRetry),
      ),
    if (isLoading && members.isNotEmpty)
      const Padding(
        padding: EdgeInsets.symmetric(vertical: Space.sm),
        child: LinearProgressIndicator(),
      ),
    if (moreError != null)
      Padding(
        padding: const EdgeInsets.only(top: Space.md),
        child: RequestFeedback(moreError!, onRetry),
      ),
    if (nextPage != null)
      Padding(
        padding: const EdgeInsets.only(top: Space.md),
        child: Center(
          child: OutlinedButton.icon(
            onPressed: isLoadingMore ? null : () => onLoadMore(nextPage!),
            icon: isLoadingMore
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.expand_more),
            label: Text(context.l.morePartners),
          ),
        ),
      ),
  ];

  Widget _buildError(BuildContext context, Object error) {
    if (_isForYou &&
        searchController.text.trim().isEmpty &&
        error is ApiFailure &&
        error.problemType == 'urn:SadaFM:user:problem:no-learning-language') {
      return EmptyContent(
        icon: Icons.translate_outlined,
        text: context.l.matchNeedsLanguage,
        action: FilledButton.tonalIcon(
          style: context.tonalActionStyle,
          onPressed: onOpenProfileSetup,
          icon: const Icon(Icons.translate),
          label: Text(context.l.manageLanguage),
        ),
      );
    }
    return RequestFeedback(error, onRetry);
  }

  Widget _buildEmptyState(BuildContext context) {
    final term = searchController.text.trim();
    if (_isConnections && term.isNotEmpty) {
      return EmptyContent(
        icon: Icons.person_search_outlined,
        text: context.l.noPeopleFoundTryShorter,
        action: TextButton(
          onPressed: onClearSearch,
          child: Text(context.l.clearSearch),
        ),
      );
    }
    if (term.isNotEmpty && term.length < 2) {
      return EmptyContent(
        icon: Icons.search,
        text: context.l.enterTwoCharactersToSearch,
      );
    }
    if (term.length >= 2 &&
        spokenLanguage == null &&
        learningLanguage == null) {
      return EmptyContent(
        icon: Icons.person_search_outlined,
        text: context.l.noPeopleFoundTryShorter,
      );
    }
    if (spokenLanguage != null || learningLanguage != null) {
      return EmptyContent(
        icon: Icons.filter_alt_off_outlined,
        text: context.l.noPartnersMatchFilters,
        action: term.isEmpty
            ? TextButton(
                onPressed: onClearFilters,
                child: Text(context.l.clearFilters),
              )
            : null,
      );
    }
    if (_isDirectory && _isForYou) {
      return EmptyContent(
        icon: Icons.people_outline,
        text: context.l.noPartnersFound,
        action: TextButton.icon(
          onPressed: () => onSelectView('explore'),
          icon: const Icon(Icons.arrow_forward),
          label: Text(context.l.explorePeople),
        ),
      );
    }
    return EmptyContent(
      icon: Icons.people_outline,
      text: switch (list) {
        'following' => context.l.noFollowing,
        'followers' => context.l.noFollowers,
        _ => context.l.noPeople,
      },
    );
  }

  Widget _buildMemberItem(int index) {
    final member = members[index];
    final match = _isDirectory && _isForYou;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(
          index == 0 ? SadaRadii.surface : SadaRadii.extraSmall,
        ),
        bottom: Radius.circular(
          index == members.length - 1
              ? SadaRadii.surface
              : SadaRadii.extraSmall,
        ),
      ),
    );
    return Padding(
      key: ValueKey(member.id),
      padding: const EdgeInsets.only(bottom: Space.xxs),
      child: MemberDirectoryItem(
        member: member,
        imageOrigin: imageOrigin,
        isMatchCard: match,
        hasKnownChat: knownChatPeers.contains(member.id),
        showConnectionActions: _isConnections,
        showLiveNotifications: list == 'following' && member.following,
        isBusy: busyMemberIds.contains(member.id),
        isNewFollower: member.followsMe && newFollowerIds.contains(member.id),
        shape: shape,
        onOpenProfile: () => onOpenProfile(member),
        onToggleFollow: () => onToggleFollow(member),
        onOpenLiveNotifications: () => onOpenLiveNotifications(member),
        onBlock: () => onBlock(member),
        onJoinRoom: () => onJoinRoom(member),
      ),
    );
  }
}
