import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/live_notifications_sheet.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class MemberDirectoryScreen extends ConsumerStatefulWidget {
  const MemberDirectoryScreen({this.list = 'matches', super.key});
  final String list;
  @override
  ConsumerState<MemberDirectoryScreen> createState() => _DirectoryState();
}

class _DirectoryState extends ConsumerState<MemberDirectoryScreen> {
  Timer? _searchDebounce;
  String _searchTerm = '';
  final _nextPages = <MemberQuery>[];
  final _membersBeingUpdated = <String>{};

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _toggleFollow(MemberSummary member) async {
    if (!_membersBeingUpdated.add(member.id)) return;
    setState(() {});
    try {
      await ref
          .read(memberRelationshipActionsProvider)
          .setFollowing(member.id, !member.following);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(requestMessage(context, e))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(memberPageProvider);
        setState(() {
          _membersBeingUpdated.remove(member.id);
          _nextPages.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final rootQuery = (
      term: _searchTerm,
      list: widget.list,
      afterTime: null as String?,
      afterId: null as String?,
      page: 0,
    );
    final pageQueries = [rootQuery, ..._nextPages];

    return Scaffold(
      appBar: AppBar(title: Text(_pageTitle(context))),
      body: SafeArea(
        child: PageBody(
          children: [
            if (widget.list == 'matches') _buildSearchSection(context),
            for (final query in pageQueries)
              _buildMemberPage(
                context,
                query,
                rootQuery,
                pageQueries,
                imageOrigin,
              ),
          ],
        ),
      ),
    );
  }

  String _pageTitle(BuildContext context) => switch (widget.list) {
    'following' => context.l.following,
    'followers' => context.l.followers,
    _ => context.l.people,
  };

  Widget _buildSearchSection(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(context.l.findPartner, style: context.text.headlineMedium),
      const SizedBox(height: 16),
      TextField(
        maxLength: 50,
        decoration: InputDecoration(
          labelText: context.l.search,
          prefixIcon: const Icon(Icons.search),
        ),
        onChanged: _searchMembers,
      ),
    ],
  );

  void _searchMembers(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _searchTerm = value.trim();
        _nextPages.clear();
      });
    });
  }

  Widget _buildMemberPage(
    BuildContext context,
    MemberQuery query,
    MemberQuery rootQuery,
    List<MemberQuery> pageQueries,
    Uri imageOrigin,
  ) => ref
      .watch(memberPageProvider(query))
      .when(
        loading: () => const LinearProgressIndicator(),
        error: (error, _) =>
            error is ApiFailure &&
                error.problemType ==
                    'urn:SadaFM:user:problem:no-learning-language'
            ? Text(context.l.matchNeedsLanguage)
            : RequestFeedback(
                error,
                () => ref.invalidate(memberPageProvider(query)),
              ),
        data: (page) => Column(
          children: [
            if (query == rootQuery && page.members.isEmpty)
              _buildEmptyState(context),
            for (final member in page.members)
              _buildMemberRow(context, member, imageOrigin),
            if (query == pageQueries.last && page.next != null)
              _buildShowMoreButton(context, page.next!),
          ],
        ),
      );

  Widget _buildEmptyState(BuildContext context) => EmptyContent(
    icon: Icons.people_outline,
    text: switch (widget.list) {
      'following' => context.l.noFollowing,
      'followers' => context.l.noFollowers,
      _ => context.l.noPeople,
    },
  );

  Widget _buildMemberRow(
    BuildContext context,
    MemberSummary member,
    Uri imageOrigin,
  ) => ListTile(
    onTap: () => context.push('/people/${Uri.encodeComponent(member.id)}'),
    isThreeLine:
        member.liveRoomId != null ||
        (member.matchExplanation?.reasons.isNotEmpty ?? false),
    contentPadding: EdgeInsets.zero,
    leading: PersonAvatar(
      member.name,
      imageUrl: member.avatarUrl,
      imageOrigin: imageOrigin,
    ),
    title: Text(member.name),
    subtitle: _buildMemberSubtitle(context, member),
    trailing: _buildMemberActions(context, member),
  );

  Widget _buildMemberSubtitle(BuildContext context, MemberSummary member) {
    final identity =
        '@${member.username} · ${languageLabel(context, member.language)}';
    final liveRoomId = member.liveRoomId;
    final reasons = member.matchExplanation?.reasons ?? const [];
    final matchReason = reasons.isEmpty ? null : reasons.first;
    if (liveRoomId == null && matchReason == null) return Text(identity);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(identity, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (matchReason != null) MatchReasonLabel(matchReason),
        if (liveRoomId != null)
          TextButton.icon(
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 48),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () =>
                context.push('/room/${Uri.encodeComponent(liveRoomId)}'),
            icon: const Icon(Icons.headphones, size: 18),
            label: Text(context.l.joinLiveRoom),
          ),
      ],
    );
  }

  Widget _buildMemberActions(BuildContext context, MemberSummary member) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (widget.list == 'following' && member.following)
        IconButton(
          tooltip: context.l.liveNotifications,
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            useSafeArea: true,
            isScrollControlled: true,
            builder: (_) => LiveNotificationsSheet(member: member),
          ),
          icon: const Icon(Icons.notifications_active_outlined),
        ),
      IconButton.filledTonal(
        tooltip: member.following ? context.l.unfollow : context.l.follow,
        onPressed: _membersBeingUpdated.contains(member.id)
            ? null
            : () => _toggleFollow(member),
        icon: Icon(
          member.following
              ? Icons.person_remove_outlined
              : Icons.person_add_alt,
        ),
      ),
    ],
  );

  Widget _buildShowMoreButton(BuildContext context, MemberQuery nextPage) =>
      TextButton(
        onPressed: () => setState(() => _nextPages.add(nextPage)),
        child: Text(context.l.showMore),
      );
}
