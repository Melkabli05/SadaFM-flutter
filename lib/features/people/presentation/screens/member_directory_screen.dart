import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_filter_sheet.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/live_notifications_sheet.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/member_directory_view.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class MemberDirectoryScreen extends ConsumerStatefulWidget {
  const MemberDirectoryScreen({this.list = 'matches', super.key});

  final String list;

  @override
  ConsumerState<MemberDirectoryScreen> createState() => _MemberDirectoryState();
}

class _MemberDirectoryState extends ConsumerState<MemberDirectoryScreen>
    with RestorationMixin {
  static const _searchLimit = 50;
  static const _searchDelay = Duration(milliseconds: 300);

  Timer? _searchDebounce;
  final RestorableString _searchTerm = RestorableString('');
  final RestorableString _directoryView = RestorableString('for-you');
  final RestorableString _spokenLanguageFilter = RestorableString('');
  final RestorableString _learningLanguageFilter = RestorableString('');
  final RestorableTextEditingController _searchController =
      RestorableTextEditingController();
  final RestorableDouble _scrollOffset = RestorableDouble(0);
  final ScrollController _scrollController = ScrollController();
  final List<MemberQuery> _nextPages = [];
  final Set<String> _membersBeingUpdated = {};
  bool _restoreScrollAfterData = false;

  @override
  String? get restorationId => 'member_directory_${widget.list}';

  String? get _spokenFilter =>
      _spokenLanguageFilter.value.isEmpty ? null : _spokenLanguageFilter.value;
  String? get _learningFilter => _learningLanguageFilter.value.isEmpty
      ? null
      : _learningLanguageFilter.value;

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_searchTerm, 'search_term');
    registerForRestoration(_directoryView, 'directory_view');
    registerForRestoration(_spokenLanguageFilter, 'spoken_language_filter');
    registerForRestoration(_learningLanguageFilter, 'learning_language_filter');
    registerForRestoration(_searchController, 'search_controller');
    registerForRestoration(_scrollOffset, 'scroll_offset');
    _searchTerm.value = _searchController.value.text.trim();
    if (_directoryView.value != 'explore') _directoryView.value = 'for-you';
    _restoreScrollAfterData = _scrollOffset.value > 0;
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_captureScrollOffset);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchTerm.dispose();
    _directoryView.dispose();
    _spokenLanguageFilter.dispose();
    _learningLanguageFilter.dispose();
    _scrollOffset.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  MemberQuery get _rootQuery => (
    term: _searchTerm.value,
    list: widget.list == 'matches'
        ? _directoryView.value == 'explore'
              ? 'explore'
              : 'matches'
        : widget.list,
    spokenLanguage: _spokenFilter,
    learningLanguage: _learningFilter,
    afterTime: null,
    afterId: null,
    page: 0,
  );

  void _captureScrollOffset() {
    if (_restoreScrollAfterData || !_scrollController.hasClients) return;
    _scrollOffset.value = _scrollController.position.pixels;
  }

  void _restoreScrollOffsetAfterData() {
    if (!_restoreScrollAfterData) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      final offset = _scrollOffset.value
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      _scrollController.jumpTo(offset);
      _restoreScrollAfterData = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pageQueries = [_rootQuery, ..._nextPages];
    final pageStates = [
      for (final query in pageQueries) ref.watch(memberPageProvider(query)),
    ];
    final rootState = pageStates.first;
    final members = <MemberSummary>[
      for (final pageState in pageStates) ...?pageState.asData?.value.members,
    ];
    if (rootState.hasValue) _restoreScrollOffsetAfterData();

    Object? moreError;
    var isLoadingMore = false;
    MemberQuery? nextPage;
    for (final pageState in pageStates.skip(1)) {
      if (pageState.hasError) moreError = pageState.error;
      isLoadingMore = isLoadingMore || pageState.isLoading;
    }
    for (final pageState in pageStates) {
      nextPage = pageState.asData?.value.next ?? nextPage;
    }

    final profile = ref.watch(memberProfileProvider).asData?.value;
    final nativeLanguages = profile == null
        ? const <String>[]
        : profile.nativeLanguages.isEmpty
        ? [profile.nativeLanguage]
        : profile.nativeLanguages;
    final spokenOptions = _optionsFor(
      profile?.learning ?? const [],
      selected: _spokenFilter,
    );
    final learningOptions = _optionsFor(
      nativeLanguages,
      selected: _learningFilter,
    );
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);

    return MemberDirectoryView(
      title: _pageTitle(context),
      list: _rootQuery.list,
      view: _directoryView.value,
      searchController: _searchController.value,
      spokenOptions: spokenOptions,
      learningOptions: learningOptions,
      spokenLanguage: _spokenFilter,
      learningLanguage: _learningFilter,
      members: members,
      imageOrigin: imageOrigin,
      isLoading: rootState.isLoading,
      isLoadingMore: isLoadingMore,
      error: rootState.hasError ? rootState.error : null,
      moreError: moreError,
      nextPage: nextPage,
      busyMemberIds: _membersBeingUpdated,
      scrollController: _scrollController,
      onSearch: _searchMembers,
      onClearSearch: _clearSearch,
      onSelectView: _selectView,
      onOpenFilters: () => _openFilters(spokenOptions, learningOptions),
      onSelectSpokenLanguage: _selectSpokenLanguage,
      onClearFilters: _clearFilters,
      onRefresh: _refresh,
      onRetry: _retry,
      onLoadMore: _loadMore,
      onOpenMatchInfo: () => _showMatchInfo(context),
      onOpenProfile: (member) =>
          context.push('/people/${Uri.encodeComponent(member.id)}'),
      onToggleFollow: _toggleFollow,
      onOpenLiveNotifications: _openLiveNotifications,
      onBlock: _blockMember,
      onJoinRoom: (member) =>
          context.push('/room/${Uri.encodeComponent(member.liveRoomId!)}'),
      onOpenProfileSetup: () => context.go('/profile'),
    );
  }

  String _pageTitle(BuildContext context) => switch (widget.list) {
    'following' => context.l.following,
    'followers' => context.l.followers,
    _ => context.l.people,
  };

  List<LanguageOption> _optionsFor(
    List<String> codes, {
    required String? selected,
  }) {
    final options = <String>{...codes};
    if (selected != null) options.add(selected);
    return [
      for (final code in options)
        (code: code, label: languageLabel(context, code)),
    ];
  }

  void _searchMembers(String value) {
    final bounded = value.characters.take(_searchLimit).toString();
    if (bounded != value) {
      _searchController.value.value = TextEditingValue(
        text: bounded,
        selection: TextSelection.collapsed(offset: bounded.length),
      );
    }
    _searchDebounce?.cancel();
    _searchDebounce = Timer(_searchDelay, () {
      if (!mounted) return;
      setState(() {
        _searchTerm.value = bounded.trim();
        _nextPages.clear();
      });
    });
  }

  void _clearSearch() {
    _searchController.value.clear();
    _searchMembers('');
  }

  void _selectView(String view) {
    if (view == _directoryView.value) return;
    setState(() {
      _directoryView.value = view;
      _nextPages.clear();
    });
  }

  void _selectSpokenLanguage(String? language) {
    if (_spokenFilter == language) return;
    setState(() {
      _spokenLanguageFilter.value = language ?? '';
      _nextPages.clear();
    });
  }

  void _clearFilters() {
    setState(() {
      _spokenLanguageFilter.value = '';
      _learningLanguageFilter.value = '';
      _nextPages.clear();
    });
  }

  Future<void> _openFilters(
    List<LanguageOption> spokenOptions,
    List<LanguageOption> learningOptions,
  ) async {
    final selection = await showModalBottomSheet<PeopleFiltersSelection>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => MemberDirectoryFilterSheet(
        spokenOptions: spokenOptions,
        learningOptions: learningOptions,
        spokenLanguage: _spokenFilter,
        learningLanguage: _learningFilter,
      ),
    );
    if (!mounted || selection == null) return;
    setState(() {
      _spokenLanguageFilter.value = selection.spokenLanguage ?? '';
      _learningLanguageFilter.value = selection.learningLanguage ?? '';
      _nextPages.clear();
    });
  }

  void _refresh() {
    setState(_nextPages.clear);
    ref.invalidate(memberPageProvider(_rootQuery));
  }

  void _retry() {
    final queries = [_rootQuery, ..._nextPages];
    for (final query in queries) {
      ref.invalidate(memberPageProvider(query));
    }
  }

  void _loadMore(MemberQuery nextPage) {
    if (_nextPages.contains(nextPage)) return;
    setState(() => _nextPages.add(nextPage));
  }

  Future<void> _toggleFollow(MemberSummary member) async {
    if (!_membersBeingUpdated.add(member.id)) return;
    setState(() {});
    try {
      await ref
          .read(memberRelationshipActionsProvider)
          .setFollowing(member.id, !member.following);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(memberPageProvider);
        setState(() => _membersBeingUpdated.remove(member.id));
      }
    }
  }

  void _openLiveNotifications(MemberSummary member) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => LiveNotificationsSheet(member: member),
    );
  }

  Future<void> _blockMember(MemberSummary member) async {
    if (_membersBeingUpdated.contains(member.id)) return;
    final confirmed = await confirmAction(
      context,
      context.l.blockConfirm,
      description: context.l.blockEffect,
      action: context.l.block,
      isDestructive: true,
      icon: Icons.block,
    );
    if (!confirmed || !mounted) return;
    setState(() => _membersBeingUpdated.add(member.id));
    try {
      await ref
          .read(memberRelationshipActionsProvider)
          .setBlocked(member.id, true);
      if (!mounted) return;
      ref.invalidate(memberPageProvider);
      ref.invalidate(blockedMembersProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l.blockedPeople)));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(requestMessage(context, error))));
      }
    } finally {
      if (mounted) setState(() => _membersBeingUpdated.remove(member.id));
    }
  }

  Future<void> _showMatchInfo(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        builder: (context) => Padding(
          padding: const EdgeInsets.all(Space.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l.partnerMatchInfoTitle,
                style: context.text.titleLarge,
              ),
              const SizedBox(height: Space.md),
              Text(context.l.partnerMatchInfo),
              const SizedBox(height: Space.lg),
            ],
          ),
        ),
      );
}
