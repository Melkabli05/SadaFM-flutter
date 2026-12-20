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
            IconButton(
              key: const ValueKey('people-mode-2'),
              tooltip: context.l.connections,
              onPressed: onOpenConnections,
              icon: const Icon(Icons.people_outline),
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: context.l.moreActions,
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                if (_isForYou && searchController.text.trim().isEmpty)
                  PopupMenuItem(
                    value: onOpenMatchInfo,
                    child: Text(context.l.partnerMatchInfoTitle),
                  ),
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
        ListenableBuilder(
          listenable: searchController,
          builder: (context, _) {
            final browsing = searchController.text.trim().isEmpty;
            final filterCount =
                (spokenLanguage == null ? 0 : 1) +
                (learningLanguage == null ? 0 : 1);
            final quickOptions = spokenOptions.take(3).toList();
            final showQuick = browsing && _isForYou && quickOptions.isNotEmpty;
            final showAppliedSpoken =
                spokenLanguage != null &&
                (!showQuick ||
                    !quickOptions.any(
                      (option) => option.code == spokenLanguage,
                    ));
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
                const SizedBox(height: Space.sm),
                PeopleModeTabs(view: view, onSelectView: onSelectView),
                if (!browsing && filterCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xs),
                    child: Text(
                      context.l.peopleSearchAllHint,
                      style: context.text.bodySmall,
                    ),
                  ),
                if (browsing &&
                    (showAppliedSpoken || learningLanguage != null)) ...[
                  const SizedBox(height: Space.xs),
                  Wrap(
                    spacing: Space.sm,
                    children: [
                      if (showAppliedSpoken)
                        _AppliedLanguage(
                          options: spokenOptions,
                          code: spokenLanguage!,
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
                if (showQuick) ...[
                  const SizedBox(height: Space.sm),
                  _QuickLanguageFilters(
                    options: quickOptions,
                    value: spokenLanguage,
                    onChanged: onSelectSpokenLanguage,
                  ),
                ],
              ],
            );
          },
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

  Widget _buildMemberItem(int index) {
    final member = members[index];
    final match = _isDirectory && _isForYou;
    final shape = match
        ? SadaShapes.large
        : RoundedRectangleBorder(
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
      padding: EdgeInsets.only(bottom: match ? Space.sm : Space.xxs),
      child: MemberDirectoryItem(
        member: member,
        imageOrigin: imageOrigin,
        isMatchCard: match,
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

class PeopleModeTabs extends StatelessWidget {
  const PeopleModeTabs({
    required this.view,
    required this.onSelectView,
    super.key,
  });

  final String view;
  final ValueChanged<String> onSelectView;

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
                    alignment: AlignmentDirectional(
                      selectedIndex == 0 ? -1 : 1,
                      0,
                    ),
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
    final ink = active ? colors.onPrimaryContainer : colors.onSurfaceVariant;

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
  Widget build(BuildContext context) => SadaFilterRow(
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
