import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_item.dart';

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
  final ScrollController scrollController;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onSelectView;
  final VoidCallback onOpenFilters;
  final ValueChanged<String?> onSelectSpokenLanguage;
  final VoidCallback onClearFilters;
  final VoidCallback onRefresh;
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
  bool get _isForYou => view == 'for-you';

  @override
  Widget build(BuildContext context) {
    final filterCount =
        (spokenLanguage == null ? 0 : 1) + (learningLanguage == null ? 0 : 1);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_isDirectory) ...[
            IconButton(
              tooltip: context.l.partnerMatchInfoTitle,
              onPressed: onOpenMatchInfo,
              icon: const Icon(Icons.info_outline),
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
        child: PageBody(
          scrollController: scrollController,
          children: [
            if (_isDirectory) ...[
              SectionHeading(
                _isForYou ? context.l.findPartner : context.l.explorePeople,
                subtitle: _isForYou
                    ? context.l.peopleSubtitle
                    : context.l.explorePeopleSubtitle,
              ),
              const SizedBox(height: Space.md),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 'for-you',
                    label: Text(context.l.forYou),
                  ),
                  ButtonSegment(
                    value: 'explore',
                    label: Text(context.l.explorePeople),
                  ),
                ],
                selected: {view},
                onSelectionChanged: (values) => onSelectView(values.first),
              ),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  Expanded(
                    child: SearchBar(
                      controller: searchController,
                      hintText: context.l.peopleSearchPlaceholder,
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
                  const SizedBox(width: Space.sm),
                  _FilterButton(
                    selectedCount: filterCount,
                    enabled:
                        spokenOptions.isNotEmpty || learningOptions.isNotEmpty,
                    onPressed: onOpenFilters,
                  ),
                ],
              ),
              if (_isForYou && spokenOptions.isNotEmpty) ...[
                const SizedBox(height: Space.md),
                _QuickLanguageFilters(
                  options: spokenOptions.take(3).toList(),
                  value: spokenLanguage,
                  onChanged: onSelectSpokenLanguage,
                ),
              ],
              const SizedBox(height: Space.lg),
              SectionHeading(
                _isForYou ? context.l.forYou : context.l.explorePeople,
              ),
            ],
            if (!_isDirectory)
              SectionHeading(
                title,
                subtitle: list == 'following'
                    ? context.l.peopleIFollow
                    : context.l.followers,
              ),
            if (error != null && members.isEmpty)
              _buildError(context, error!)
            else if (isLoading && members.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.xxl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (members.isEmpty)
              _buildEmptyState(context)
            else ...[
              _buildMemberList(),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: Space.md),
                  child: RequestFeedback(error!, onRetry),
                ),
            ],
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
                    onPressed: isLoadingMore
                        ? null
                        : () => onLoadMore(nextPage!),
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
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    if (_isForYou &&
        searchController.text.trim().isEmpty &&
        error is ApiFailure &&
        error.problemType == 'urn:SadaFM:user:problem:no-learning-language') {
      return EmptyContent(
        icon: Icons.translate_outlined,
        text: context.l.matchNeedsLanguage,
        action: FilledButton.tonalIcon(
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
    if (term.isNotEmpty && term.length < 2) {
      return EmptyContent(
        icon: Icons.search,
        text: context.l.enterTwoCharactersToSearch,
      );
    }
    if (term.length >= 2) {
      return EmptyContent(
        icon: Icons.person_search_outlined,
        text: context.l.noPeopleFoundTryShorter,
      );
    }
    if (spokenLanguage != null || learningLanguage != null) {
      return EmptyContent(
        icon: Icons.filter_alt_off_outlined,
        text: context.l.noPartnersMatchFilters,
        action: TextButton(
          onPressed: onClearFilters,
          child: Text(context.l.clearFilters),
        ),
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

  Widget _buildMemberList() {
    if (!_isDirectory || !_isForYou) {
      return Column(
        children: [for (final member in members) _buildMemberItem(member)],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return Column(
            children: [for (final member in members) _buildMemberItem(member)],
          );
        }
        final itemWidth = (constraints.maxWidth - Space.sm) / 2;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final member in members)
              SizedBox(width: itemWidth, child: _buildMemberItem(member)),
          ],
        );
      },
    );
  }

  Widget _buildMemberItem(MemberSummary member) => MemberDirectoryItem(
    member: member,
    imageOrigin: imageOrigin,
    isMatchCard: _isDirectory && _isForYou,
    showLiveNotifications: list == 'following' && member.following,
    isBusy: busyMemberIds.contains(member.id),
    onOpenProfile: () => onOpenProfile(member),
    onToggleFollow: () => onToggleFollow(member),
    onOpenLiveNotifications: () => onOpenLiveNotifications(member),
    onBlock: () => onBlock(member),
    onJoinRoom: () => onJoinRoom(member),
  );
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.selectedCount,
    required this.enabled,
    required this.onPressed,
  });

  final int selectedCount;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: selectedCount > 0,
    label: Text('$selectedCount'),
    child: IconButton.filledTonal(
      tooltip: selectedCount > 0
          ? '${context.l.peopleFilters}, $selectedCount'
          : context.l.peopleFilters,
      onPressed: enabled ? onPressed : null,
      icon: const Icon(Icons.tune),
    ),
  );
}

class _QuickLanguageFilters extends StatelessWidget {
  const _QuickLanguageFilters({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<LanguageOption> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final option in options) ...[
          if (option != options.first) const SizedBox(width: Space.xs),
          FilterChip(
            label: Text(option.label),
            selected: value == option.code,
            onSelected: (selected) => onChanged(selected ? option.code : null),
          ),
        ],
      ],
    ),
  );
}
