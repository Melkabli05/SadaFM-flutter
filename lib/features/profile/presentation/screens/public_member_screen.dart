import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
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
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class PublicMemberScreen extends ConsumerStatefulWidget {
  const PublicMemberScreen(this.id, {super.key, this.preview});
  final String id;
  final MemberSummary? preview;

  @override
  ConsumerState<PublicMemberScreen> createState() => _MemberState();
}

class _MemberState extends ConsumerState<PublicMemberScreen> {
  bool busy = false;
  final _followingFocus = FocusNode(debugLabel: 'Public profile following');

  @override
  void dispose() {
    _followingFocus.dispose();
    super.dispose();
  }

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
      if (!consent || !mounted || busy) return;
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
        ref.invalidate(publicMemberLiveRoomProvider(widget.id));
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(publicMemberProvider(widget.id));
    final own = ref.watch(memberProfileProvider).asData?.value?.id == widget.id;
    final confirmed = !state.hasError && state.value?.member.id == widget.id;
    final canShare = confirmed && canShareProfile(widget.id);
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final preview = widget.preview?.id == widget.id ? widget.preview : null;
    final largeText = SadaLayout.stacksForLargeText(context);

    final menuTheme = MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(
          context.colors.surfaceContainerHigh,
        ),
        shape: const WidgetStatePropertyAll(SadaShapes.large),
        side: WidgetStatePropertyAll(
          BorderSide(color: context.colors.outlineVariant),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: Space.xs),
        ),
      ),
    );
    final screen = Scaffold(
      appBar: AppBar(
        actionsPadding: const EdgeInsetsDirectional.only(end: Space.xs),
        titleSpacing: largeText ? Space.xs : null,
        title: Text(
          context.l.profile,
          style: largeText ? context.text.titleMedium : null,
        ),
        actions: [
          if (canShare)
            ProfileShareButton(widget.id, publicProfileActions: true),
          if (canShare && !own) const SizedBox(width: Space.xxs),
          if (confirmed && !own)
            PopupMenuButton<String>(
              tooltip: context.l.moreActions,
              style: IconButton.styleFrom(
                backgroundColor: context.colors.surfaceContainer,
                foregroundColor: context.colors.onSurfaceVariant,
                minimumSize: const Size.square(Space.xxxxl),
              ),
              popUpAnimationStyle: SadaMotion.shouldReduceMotion(context)
                  ? AnimationStyle.noAnimation
                  : null,
              onSelected: (_) => change(block: true, follow: false),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'block',
                  enabled: !busy,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.block, color: context.colors.error),
                    title: Text(context.l.block),
                    textColor: context.colors.error,
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          topPadding: Space.sm,
          children: state.when(
            skipError: false,
            loading: () => [
              if (preview != null) ...[
                MemberIdentityHeader(
                  name: preview.name,
                  username: preview.username,
                  avatarUrl: preview.avatarUrl,
                  imageOrigin: imageOrigin,
                  countryCode: preview.countryCode,
                  spokenLanguages: preview.nativeLanguages,
                  learningLanguages: preview.learningLanguages,
                  compactPublic: true,
                ),
                const SizedBox(height: Space.md),
              ],
              const LinearProgressIndicator(),
            ],
            error: (error, _) => [
              RequestFeedback(
                error,
                () => ref.invalidate(publicMemberProvider(widget.id)),
              ),
            ],
            data: (value) {
              final member = value.member;
              if (!confirmed) return const <Widget>[];
              final numbers = MaterialLocalizations.of(context);
              final reasons = own
                  ? null
                  : member.matchExplanation?.reasons.where(
                      (reason) => matchReasonText(context, reason).isNotEmpty,
                    );
              final reason =
                  reasons
                      ?.where(
                        (reason) =>
                            reason.code == 'SHARED_INTERESTS' ||
                            reason.code == 'SHARED_OBJECTIVES',
                      )
                      .firstOrNull ??
                  reasons?.firstOrNull;
              return [
                MemberIdentityHeader(
                  name: member.name,
                  username: member.username,
                  avatarUrl: member.avatarUrl,
                  imageOrigin: imageOrigin,
                  countryCode: member.countryCode,
                  spokenLanguages: member.nativeLanguages.isNotEmpty
                      ? member.nativeLanguages
                      : [
                          if (member.nativeLanguage.isNotEmpty)
                            member.nativeLanguage,
                        ],
                  learningLanguages: member.learning,
                  compactPublic: true,
                  summary: DefaultTextStyle(
                    style: context.text.bodySmall!.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    child: Wrap(
                      spacing: Space.md,
                      runSpacing: Space.xs,
                      children: [
                        Text(
                          '${numbers.formatDecimal(value.followers)} ${context.l.followers}',
                        ),
                        if (member.socialStats case final stats?)
                          Text(
                            '${numbers.formatDecimal(stats.followingCount)} ${context.l.following}',
                          ),
                      ],
                    ),
                  ),
                  actions: own
                      ? null
                      : _actions(
                          context,
                          member.id,
                          member.name,
                          member.nativeLanguages.isNotEmpty
                              ? member.nativeLanguages
                              : [
                                  if (member.nativeLanguage.isNotEmpty)
                                    member.nativeLanguage,
                                ],
                          value.following,
                          value.followsMe,
                        ),
                ),
                if (!own) _PublicLiveRoom(member.id),
                const SizedBox(height: Space.lg),
                LanguageMatrixSection(userId: member.id, editable: false),
                if (member.bio.trim().isNotEmpty) ...[
                  const SizedBox(height: Space.lg),
                  Semantics(
                    header: true,
                    child: Text(
                      context.l.aboutMe,
                      style: context.text.titleLarge,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(member.bio),
                ],
                if (reason != null) ...[
                  const SizedBox(height: Space.md),
                  MatchReasonLabel(reason),
                ],
                if (member.details.interests.isNotEmpty ||
                    member.details.learningObjectives.isNotEmpty ||
                    member.details.availability.isNotEmpty) ...[
                  const SizedBox(height: Space.lg),
                  ProfileDetailsSummary(member.details),
                ],
                if (member.createdAt case final date?) ...[
                  const SizedBox(height: Space.xl),
                  Text(
                    context.l.memberSince(numbers.formatMonthYear(date)),
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ];
            },
          ),
        ),
      ),
    );
    return MenuTheme(data: menuTheme, child: screen);
  }

  Widget _actions(
    BuildContext context,
    String memberId,
    String name,
    List<String> spokenLanguages,
    bool following,
    bool followsMe,
  ) {
    final hasKnownChat = DmInboxTab.values.any((tab) {
      final inbox = dmInboxProvider((tab: tab, cursor: null));
      return ref.watch(inbox.exists) &&
          (ref
                  .watch(inbox)
                  .asData
                  ?.value
                  .page
                  .items
                  .any((chat) => chat.peerId == memberId) ??
              false);
    });
    return LayoutBuilder(
      builder: (context, bounds) {
        final stack =
            bounds.maxWidth <
                SadaBreakpoints.extraCompact -
                    2 * SadaLayout.pageInset(SadaBreakpoints.extraCompact) ||
            SadaLayout.stacksForLargeText(context, at: 14);
        ButtonStyle pressStyle(OutlinedBorder resting) => ButtonStyle(
          animationDuration: SadaMotion.duration(context, SadaMotion.fast),
          shape: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed)
                ? SadaShapes.medium
                : resting,
          ),
        );
        final followStyle = pressStyle(
          stack ? SadaShapes.pill : SadaShapes.actionGroupEnd,
        );
        final actions = <Widget>[
          DmOpenButton(
            key: ValueKey(memberId),
            peerId: memberId,
            peerName: name,
            offerGreeting: true,
            peerSpokenLanguages: spokenLanguages,
            hasKnownChat: hasKnownChat,
            emphasized: true,
            emphasizedStyle: pressStyle(
              stack ? SadaShapes.pill : SadaShapes.actionGroupStart,
            ),
          ),
          if (following)
            MenuAnchor(
              childFocusNode: _followingFocus,
              animated: !SadaMotion.shouldReduceMotion(context),
              consumeOutsideTap: true,
              alignmentOffset: const Offset(0, Space.xs),
              reservedPadding: const EdgeInsets.all(Space.sm),
              menuChildren: [
                MenuItemButton(
                  leadingIcon: const Icon(Icons.notifications_outlined),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    useSafeArea: true,
                    isScrollControlled: true,
                    builder: (_) => LiveNotificationsSheet(
                      memberId: memberId,
                      memberName: name,
                    ),
                  ),
                  child: Text(context.l.liveNotifications),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.person_remove_outlined),
                  onPressed: busy
                      ? null
                      : () => change(block: false, follow: false),
                  child: Text(context.l.unfollow),
                ),
              ],
              builder: (context, controller, _) => OutlinedButton.icon(
                focusNode: _followingFocus,
                style: followStyle.copyWith(
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.disabled)
                        ? null
                        : context.colors.surfaceContainer,
                  ),
                ),
                onPressed: busy
                    ? null
                    : () => controller.isOpen
                          ? controller.close()
                          : controller.open(),
                icon: const Icon(Icons.expand_more),
                iconAlignment: IconAlignment.end,
                label: Text(context.l.following),
              ),
            )
          else
            OutlinedButton(
              style: followStyle,
              onPressed: busy ? null : () => change(block: false, follow: true),
              child: Text(
                followsMe ? context.l.alertFollowBack : context.l.follow,
              ),
            ),
        ];
        return Wrap(
          spacing: Space.xxs,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final action in actions)
              SizedBox(width: stack ? bounds.maxWidth : null, child: action),
          ],
        );
      },
    );
  }
}

class _PublicLiveRoom extends ConsumerWidget {
  const _PublicLiveRoom(this.memberId);

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomId = ref
        .watch(publicMemberLiveRoomProvider(memberId))
        .asData
        ?.value;
    if (roomId == null) return const SizedBox.shrink();

    final directory = ref.watch(liveDirectoryProvider(null)).value;
    if (directory?.closedRoomIds.contains(roomId) == true) {
      return const SizedBox.shrink();
    }
    // Room metadata may enrich a visibility-filtered room, never infer presence.
    final room = directory?.rooms
        .where((room) => room.id == roomId)
        .firstOrNull;
    final voice = ref.watch(liveVoiceProvider);
    final tone = SadaAccent.positive.colors(context.colors);
    final location = '/room/${Uri.encodeComponent(roomId)}';

    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final unavailable = voice.unavailableRoom;
        if (unavailable?.roomId == roomId && unavailable?.ended == true) {
          return const SizedBox.shrink();
        }
        final current = voice.roomId == roomId;
        final displayed = room ?? (current ? voice.joined?.room : null);
        return Padding(
          padding: const EdgeInsets.only(top: Space.md),
          child: Material(
            color: tone.container,
            shape: SadaShapes.large,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                spacing: Space.xs,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SadaStatusCue(
                    icon: Icons.graphic_eq,
                    label: context.l.live,
                    color: tone.onContainer,
                  ),
                  if (displayed != null) ...[
                    Text(
                      displayed.title,
                      style: context.text.titleMedium?.copyWith(
                        color: tone.onContainer,
                      ),
                    ),
                    DefaultTextStyle(
                      style: context.text.bodyMedium!.copyWith(
                        color: tone.onContainer,
                      ),
                      child: Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.xxs,
                        children: [
                          if (displayed.language.isNotEmpty)
                            Text(languageLabel(context, displayed.language)),
                          Text(context.l.roomAttendance(displayed.count)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.xs),
                  FilledButton.icon(
                    onPressed: () => context.push(location),
                    icon: const Icon(Icons.headphones),
                    label: Text(
                      current ? context.l.returnRoom : context.l.joinLiveRoom,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
