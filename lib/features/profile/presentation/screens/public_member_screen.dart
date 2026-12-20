import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_open_button.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';
import 'package:sadafm_mobile/features/people/presentation/widgets/live_notifications_sheet.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_share_button.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class PublicMemberScreen extends ConsumerStatefulWidget {
  const PublicMemberScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<PublicMemberScreen> createState() => _MemberState();
}

class _MemberState extends ConsumerState<PublicMemberScreen> {
  bool busy = false;
  Future<void> change({required bool block, required bool follow}) async {
    if (busy) return;
    if (block) {
      final consent = await confirmAction(
        context,
        context.l.blockConfirm,
        description: context.l.blockEffect,
        action: context.l.block,
        isDestructive: true,
      );
      if (!consent || !mounted) return;
    }
    setState(() => busy = true);
    try {
      if (block) {
        await ref
            .read(memberRelationshipActionsProvider)
            .setBlocked(widget.id, true);
      } else {
        await ref
            .read(memberRelationshipActionsProvider)
            .setFollowing(widget.id, follow);
      }
      if (mounted && block) {
        context.go('/people');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(requestMessage(context, e))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(memberPageProvider);
        ref.invalidate(blockedMembersProvider);
        ref.invalidate(publicMemberProvider(widget.id));
        setState(() => busy = false);
      }
    }
  }

  Widget _section(BuildContext c, Widget child, {Color? color}) => Material(
    color: color ?? c.colors.surface,
    shape: SadaShapes.large,
    child: Padding(padding: const EdgeInsets.all(Space.md), child: child),
  );

  @override
  Widget build(BuildContext c) {
    final state = ref.watch(publicMemberProvider(widget.id));
    final loadedId = state.asData?.value.member.id;
    final canShare = loadedId == widget.id && canShareProfile(widget.id);
    final own = ref.watch(memberProfileProvider).asData?.value?.id == widget.id;
    final positive = SadaAccent.positive.colors(c.colors);
    return Scaffold(
      appBar: AppBar(
        title: Text(c.l.profile),
        actions: [
          if (canShare) ProfileShareButton(widget.id),
          if (state.hasValue && (canShare || !own))
            PopupMenuButton<String>(
              tooltip: c.l.moreActions,
              onSelected: (action) async {
                if (action == 'copy') {
                  if (canShare) await copyProfileLink(context, widget.id);
                } else {
                  await change(block: true, follow: false);
                }
              },
              itemBuilder: (_) => [
                if (canShare)
                  PopupMenuItem(
                    value: 'copy',
                    child: Text(c.l.publicResourceCopy),
                  ),
                if (!own)
                  PopupMenuItem(
                    value: 'block',
                    enabled: !busy,
                    child: Text(
                      c.l.block,
                      style: TextStyle(color: c.colors.error),
                    ),
                  ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          topPadding: Space.sm,
          children: [
            state.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => RequestFeedback(
                e,
                () => ref.invalidate(publicMemberProvider(widget.id)),
              ),
              data: (value) {
                final m = value.member;
                final roomId = value.liveRoomId;
                // Presence decides whether this person is visible in a room.
                // The shared directory can enrich that ID, not infer presence.
                final directory = !own && roomId != null
                    ? ref.watch(liveDirectoryProvider(null))
                    : null;
                final showLive =
                    roomId != null &&
                    directory?.value?.closedRoomIds.contains(roomId) != true;
                final listedRoom = directory?.asData?.value.rooms
                    .where((room) => room.id == roomId)
                    .firstOrNull;
                final imageOrigin = Uri.parse(
                  ref.watch(configurationProvider).userOrigin,
                );
                final numbers = MaterialLocalizations.of(c);
                final reasons =
                    m.matchExplanation?.reasons
                        .where(
                          (reason) => matchReasonText(c, reason).isNotEmpty,
                        )
                        .toList() ??
                    [];
                return Material(
                  color: c.colors.surfaceContainerLow,
                  shape: SadaShapes.large,
                  child: Padding(
                    padding: const EdgeInsets.all(Space.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Space.sm,
                      children: [
                        _section(
                          c,
                          MemberIdentityHeader(
                            name: m.name,
                            username: m.username,
                            avatarUrl: m.avatarUrl,
                            imageOrigin: imageOrigin,
                            countryCode: m.countryCode,
                            spokenLanguages:
                                m.nativeLanguages.isEmpty &&
                                    m.nativeLanguage.isNotEmpty
                                ? [m.nativeLanguage]
                                : m.nativeLanguages,
                            learningLanguages: m.learning,
                            compactPublic: true,
                            summary: Wrap(
                              spacing: Space.md,
                              runSpacing: Space.xs,
                              children: [
                                Text(
                                  '${numbers.formatDecimal(value.followers)} ${c.l.followers}',
                                  style: c.text.bodyMedium?.copyWith(
                                    color: c.colors.onSurfaceVariant,
                                  ),
                                ),
                                if (showLive)
                                  Text(
                                    c.l.live,
                                    style: c.text.labelLarge?.copyWith(
                                      color: positive.ink,
                                    ),
                                  ),
                                if (m.socialStats case final stats?)
                                  Text(
                                    '${numbers.formatDecimal(stats.followingCount)} ${c.l.following}',
                                    style: c.text.bodyMedium?.copyWith(
                                      color: c.colors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                            actions: own
                                ? null
                                : Wrap(
                                    spacing: Space.sm,
                                    runSpacing: Space.xs,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      DmOpenButton(peerId: m.id),
                                      if (value.following)
                                        MenuAnchor(
                                          menuChildren: [
                                            MenuItemButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => change(
                                                      block: false,
                                                      follow: false,
                                                    ),
                                              child: Text(c.l.unfollow),
                                            ),
                                          ],
                                          builder: (context, controller, _) =>
                                              FilledButton.tonalIcon(
                                                onPressed: busy
                                                    ? null
                                                    : () => controller.isOpen
                                                          ? controller.close()
                                                          : controller.open(),
                                                icon: const Icon(
                                                  Icons.expand_more,
                                                ),
                                                label: Text(c.l.following),
                                              ),
                                        )
                                      else
                                        FilledButton(
                                          onPressed: busy
                                              ? null
                                              : () => change(
                                                  block: false,
                                                  follow: true,
                                                ),
                                          child: Text(
                                            value.followsMe
                                                ? c.l.alertFollowBack
                                                : c.l.follow,
                                          ),
                                        ),
                                      if (value.following)
                                        IconButton.filledTonal(
                                          tooltip: c.l.liveNotifications,
                                          onPressed: () =>
                                              showModalBottomSheet<void>(
                                                context: c,
                                                useSafeArea: true,
                                                isScrollControlled: true,
                                                builder: (_) =>
                                                    LiveNotificationsSheet(
                                                      memberId: m.id,
                                                      memberName: m.name,
                                                    ),
                                              ),
                                          icon: const Icon(
                                            Icons.notifications_outlined,
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        ),
                        if (m.bio.trim().isNotEmpty)
                          _section(
                            c,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: Space.sm,
                              children: [
                                Text(c.l.aboutMe, style: c.text.titleMedium),
                                Text(m.bio),
                              ],
                            ),
                          ),
                        _section(
                          c,
                          LanguageMatrixSection(userId: m.id, editable: false),
                        ),
                        if (!own &&
                            (reasons.isNotEmpty ||
                                m.matchExplanation?.score != null))
                          _section(
                            c,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: Space.sm,
                              children: [
                                Row(
                                  spacing: Space.sm,
                                  children: [
                                    Icon(
                                      Icons.handshake_outlined,
                                      color: c.colors.primary,
                                    ),
                                    Expanded(
                                      child: Text(
                                        c.l.profileCompatibility,
                                        style: c.text.titleMedium,
                                      ),
                                    ),
                                    if (m.matchExplanation?.score
                                        case final score?)
                                      Text(
                                        c.l.profileMatchScore(score),
                                        style: c.text.titleSmall,
                                      ),
                                  ],
                                ),
                                for (final reason in reasons)
                                  Material(
                                    color: c.colors.surface,
                                    shape: SadaShapes.medium,
                                    child: Padding(
                                      padding: const EdgeInsets.all(Space.sm),
                                      child: MatchReasonLabel(reason),
                                    ),
                                  ),
                              ],
                            ),
                            color: c.colors.primaryContainer,
                          ),
                        if (m.details.interests.isNotEmpty ||
                            m.details.learningObjectives.isNotEmpty ||
                            m.details.availability.isNotEmpty)
                          _section(c, ProfileDetailsSummary(m.details)),
                        if (!own && showLive)
                          _section(
                            c,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: Space.sm,
                              children: [
                                Row(
                                  spacing: Space.sm,
                                  children: [
                                    Icon(
                                      Icons.headphones,
                                      color: positive.onContainer,
                                    ),
                                    Expanded(
                                      child: Text(
                                        c.l.live,
                                        style: c.text.titleMedium?.copyWith(
                                          color: positive.onContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (listedRoom case final room?) ...[
                                  Text(
                                    room.title,
                                    style: c.text.titleMedium?.copyWith(
                                      color: positive.onContainer,
                                    ),
                                  ),
                                  DefaultTextStyle.merge(
                                    style: c.text.bodyMedium?.copyWith(
                                      color: positive.onContainer,
                                    ),
                                    child: Wrap(
                                      spacing: Space.sm,
                                      runSpacing: Space.xs,
                                      children: [
                                        Text(c.l.roomAttendance(room.count)),
                                        if (room.language.isNotEmpty)
                                          Text(languageLabel(c, room.language)),
                                      ],
                                    ),
                                  ),
                                ],
                                FilledButton.icon(
                                  onPressed: () => c.push(
                                    '/room/${Uri.encodeComponent(roomId)}',
                                  ),
                                  icon: const Icon(Icons.headphones),
                                  label: Text(c.l.joinLiveRoom),
                                ),
                              ],
                            ),
                            color: positive.container,
                          ),
                        if (m.createdAt case final date?)
                          Padding(
                            padding: const EdgeInsets.all(Space.sm),
                            child: Text(
                              c.l.memberSince(numbers.formatMonthYear(date)),
                              textAlign: TextAlign.center,
                              style: c.text.bodySmall?.copyWith(
                                color: c.colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
