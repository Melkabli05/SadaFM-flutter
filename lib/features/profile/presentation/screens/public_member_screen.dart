import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_open_button.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/member_identity_header.dart';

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

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(c.l.profile)),
    body: SafeArea(
      child: PageBody(
        topPadding: Space.sm,
        children: [
          ref
              .watch(publicMemberProvider(widget.id))
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => RequestFeedback(
                  e,
                  () => ref.invalidate(publicMemberProvider(widget.id)),
                ),
                data: (value) {
                  final imageOrigin = Uri.parse(
                    ref.watch(configurationProvider).userOrigin,
                  );
                  final m = value.member,
                      own =
                          ref.watch(memberProfileProvider).requireValue!.id ==
                          m.id;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                        summary: Text(
                          '${value.followers} ${c.l.followers}',
                          style: c.text.bodyMedium?.copyWith(
                            color: c.colors.onSurfaceVariant,
                          ),
                        ),
                        actions: own
                            ? null
                            : Wrap(
                                spacing: Space.sm,
                                runSpacing: Space.xs,
                                children: [
                                  DmOpenButton(peerId: m.id),
                                  OutlinedButton(
                                    onPressed: busy
                                        ? null
                                        : () => change(
                                            block: false,
                                            follow: !value.following,
                                          ),
                                    child: Text(
                                      value.following
                                          ? c.l.unfollow
                                          : c.l.follow,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      if (!own && value.liveRoomId != null)
                        Padding(
                          padding: const EdgeInsets.only(top: Space.sm),
                          child: FilledButton.icon(
                            onPressed: () => c.push(
                              '/room/${Uri.encodeComponent(value.liveRoomId!)}',
                            ),
                            icon: const Icon(Icons.headphones),
                            label: Text(c.l.joinLiveRoom),
                          ),
                        ),
                      const SizedBox(height: Space.lg),
                      if (m.bio.trim().isNotEmpty) ...[
                        Text(c.l.aboutMe, style: c.text.titleLarge),
                        const SizedBox(height: Space.sm),
                        Text(m.bio),
                        const SizedBox(height: Space.lg),
                      ],
                      LanguageMatrixSection(userId: m.id, editable: false),
                      if (!own && m.matchExplanation != null)
                        for (final reason in m.matchExplanation!.reasons.take(
                          3,
                        ))
                          MatchReasonLabel(reason),
                      const SizedBox(height: Space.lg),
                      ProfileDetailsSummary(m.details),
                      if (!own)
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () => change(block: true, follow: false),
                          icon: const Icon(Icons.block),
                          label: Text(c.l.block),
                        ),
                    ],
                  );
                },
              ),
        ],
      ),
    ),
  );
}
