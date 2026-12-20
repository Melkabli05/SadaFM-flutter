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
    required this.onOpenConnections,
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
  final Set<String> newFollowerIds;
  final ScrollController scrollController;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onSelectView;
  final VoidCallback onOpenConnections;
  final VoidCallback onOpenFilters;
  final ValueChanged<String?> onSelectSpokenLanguage;
  final VoidCallback onClearFilters;
  final VoidCallback onRemoveSpokenFilter;
  final VoidCallback onRemoveLearningFilter;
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
            PopupMenuButton<VoidCallback>(
              tooltip: context.l.moreActions,
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                PopupMenuItem(
                  enabled: !isLoading,
                  value: onRefresh,
                  child: Text(context.l.refresh),
                ),
              ],
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: PageBody(
          scrollController: scrollController,
          topPadding: Space.sm,
          children: [
            if (_isDirectory) ...[
              _PeopleModes(
                view: view,
                onSelectView: onSelectView,
                onOpenConnections: onOpenConnections,
              ),
              const SizedBox(height: Space.md),
              ListenableBuilder(
                listenable: searchController,
                builder: (context, _) {
                  final browsing = searchController.text.trim().isEmpty;
                  final filterCount =
                      (spokenLanguage == null ? 0 : 1) +
                      (learningLanguage == null ? 0 : 1);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SearchBar(
                              controller: searchController,
                              elevation: const WidgetStatePropertyAll(0),
                              backgroundColor: WidgetStatePropertyAll(
                                context.colors.surfaceContainer,
                              ),
                              hintText: context.l.searchPeople,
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
                          if (browsing) ...[
                            const SizedBox(width: Space.sm),
                            _FilterButton(
                              selectedCount: filterCount,
                              enabled:
                                  filterCount > 0 ||
                                  spokenOptions.isNotEmpty ||
                                  learningOptions.isNotEmpty,
                              onPressed: onOpenFilters,
                            ),
                          ],
                        ],
                      ),
                      if (browsing && filterCount > 0) ...[
                        const SizedBox(height: Space.xs),
                        Wrap(
                          spacing: Space.sm,
                          children: [
                            if (spokenLanguage case final code?)
                              _AppliedLanguage(
                                options: spokenOptions,
                                code: code,
                                spoken: true,
                                onRemove: onRemoveSpokenFilter,
                              ),
                            if (learningLanguage case final code?)
                              _AppliedLanguage(
                                options: learningOptions,
                                code: code,
                                spoken: false,
                                onRemove: onRemoveLearningFilter,
                              ),
                          ],
                        ),
                      ],
                      if (browsing &&
                          _isForYou &&
                          spokenOptions.isNotEmpty) ...[
                        const SizedBox(height: Space.sm),
                        _QuickLanguageFilters(
                          options: spokenOptions.take(3).toList(),
                          value: spokenLanguage,
                          onChanged: onSelectSpokenLanguage,
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: Space.md),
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
                  onSelectionChanged: (selected) =>
                      onSelectView(selected.single),
                ),
              ),
              const SizedBox(height: Space.md),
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
              const SizedBox(height: Space.md),
            ],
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
    isNewFollower: member.followsMe && newFollowerIds.contains(member.id),
    onOpenProfile: () => onOpenProfile(member),
    onToggleFollow: () => onToggleFollow(member),
    onOpenLiveNotifications: () => onOpenLiveNotifications(member),
    onBlock: () => onBlock(member),
    onJoinRoom: () => onJoinRoom(member),
  );
}

class _PeopleModes extends StatelessWidget {
  const _PeopleModes({
    required this.view,
    required this.onSelectView,
    required this.onOpenConnections,
  });

  final String view;
  final ValueChanged<String> onSelectView;
  final VoidCallback onOpenConnections;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedIndex = view == 'explore' ? 1 : 0;
    final options = [
      (label: context.l.forYou, action: () => onSelectView('for-you')),
      (
        label: context.l.explorePeopleTab,
        action: () => onSelectView('explore'),
      ),
      (label: context.l.connections, action: onOpenConnections),
    ];

    Widget item(int index, {required bool stacked}) {
      final selected = index == selectedIndex;
      return Semantics(
        selected: selected,
        child: TextButton(
          key: ValueKey('people-mode-$index'),
          onPressed: options[index].action,
          style: TextButton.styleFrom(
            foregroundColor: selected
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
            backgroundColor: stacked && selected
                ? colors.primaryContainer
                : Colors.transparent,
            minimumSize: const Size(Space.xxxxl, Space.xxxxl),
            padding: const EdgeInsets.all(Space.xs),
            shape: SadaShapes.pill,
          ),
          child: Text(options[index].label, textAlign: TextAlign.center),
        ),
      );
    }

    return Material(
      color: colors.surfaceContainer,
      shape: SadaShapes.surface,
      child: Padding(
        padding: const EdgeInsets.all(Space.xs),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final stacked =
                bounds.maxWidth < 240 ||
                SadaLayout.stacksForLargeText(context, at: 16);
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < options.length; index++)
                    item(index, stacked: true),
                ],
              );
            }
            return Stack(
              children: [
                Positioned.fill(
                  child: AnimatedAlign(
                    alignment: AlignmentDirectional(selectedIndex - 1.0, 0),
                    duration: SadaMotion.duration(context, SadaMotion.standard),
                    curve: SadaMotion.spatialCurve,
                    child: FractionallySizedBox(
                      widthFactor: 1 / options.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: colors.primaryContainer,
                          shape: SadaShapes.pill,
                        ),
                      ),
                    ),
                  ),
                ),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < options.length; index++)
                        Expanded(child: item(index, stacked: false)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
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
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = selectedCount > 0;
    final label = active
        ? context.l.peopleFilterCount(selectedCount)
        : context.l.peopleFilters;
    final ink = active ? colors.onPrimary : colors.onPrimaryContainer;

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        onTap: enabled ? onPressed : null,
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: SadaMotion.duration(context, SadaMotion.fast),
            curve: SadaMotion.effectsCurve,
            decoration: ShapeDecoration(
              color: enabled
                  ? active
                        ? colors.primary
                        : colors.primaryContainer
                  : colors.surfaceContainer,
              shape: active ? SadaShapes.large : SadaShapes.pill,
            ),
            child: TextButton(
              key: const ValueKey('people-filter-trigger'),
              style: TextButton.styleFrom(
                foregroundColor: ink,
                padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                minimumSize: const Size.square(Space.xxxxl),
                shape: active ? SadaShapes.large : SadaShapes.pill,
              ),
              onPressed: enabled ? onPressed : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.tune),
                  if (active) ...[
                    const SizedBox(width: Space.xs),
                    Text('$selectedCount'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppliedLanguage extends StatelessWidget {
  const _AppliedLanguage({
    required this.options,
    required this.code,
    required this.spoken,
    required this.onRemove,
  });

  final List<LanguageOption> options;
  final String code;
  final bool spoken;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final name =
        options.where((option) => option.code == code).firstOrNull?.label ??
        code;
    final colors = context.colors;
    return InputChip(
      key: ValueKey(
        spoken ? 'people-applied-spoken' : 'people-applied-learning',
      ),
      deleteIcon: const Icon(Icons.close),
      label: Text(
        spoken
            ? context.l.peopleSpeaksLabel(name)
            : context.l.peopleLearningLabel(name),
      ),
      deleteButtonTooltipMessage: spoken
          ? context.l.removePeopleSpokenFilter(name)
          : context.l.removePeopleLearningFilter(name),
      onDeleted: onRemove,
      backgroundColor: spoken
          ? colors.primaryContainer
          : colors.tertiaryContainer,
      labelStyle: TextStyle(
        color: spoken ? colors.onPrimaryContainer : colors.onTertiaryContainer,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      side: BorderSide.none,
    );
  }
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
  Widget build(BuildContext context) => Wrap(
    spacing: Space.xs,
    children: [
      FilterChip(
        label: Text(context.l.all),
        selected: value == null,
        onSelected: (_) => onChanged(null),
      ),
      for (final option in options)
        FilterChip(
          label: Text(option.label),
          selected: value == option.code,
          onSelected: (selected) => onChanged(selected ? option.code : null),
        ),
    ],
  );
}
