import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/language_matrix_section.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/match_reason_label.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_summary.dart';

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
      final consent = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(c.l.blockConfirm),
          content: Text(c.l.blockEffect),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.l.block),
            ),
          ],
        ),
      );
      if (consent != true || !mounted) return;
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
                      PersonAvatar(
                        m.name,
                        radius: 36,
                        imageUrl: m.avatarUrl,
                        imageOrigin: imageOrigin,
                      ),
                      const SizedBox(height: 12),
                      Text(m.name, style: c.text.headlineMedium),
                      Text('@${m.username}'),
                      if (m.bio.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(m.bio),
                        ),
                      if (!own && m.matchExplanation != null)
                        for (final reason in m.matchExplanation!.reasons.take(
                          3,
                        ))
                          MatchReasonLabel(reason),
                      ProfileDetailsSummary(m.details),
                      if (!own && value.liveRoomId != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: FilledButton.icon(
                            onPressed: () => c.push(
                              '/room/${Uri.encodeComponent(value.liveRoomId!)}',
                            ),
                            icon: const Icon(Icons.headphones),
                            label: Text(c.l.joinLiveRoom),
                          ),
                        ),
                      Text('${c.l.followers} · ${value.followers}'),
                      LanguageMatrixSection(userId: m.id, editable: own),
                      if (!own)
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton.tonal(
                              onPressed: busy
                                  ? null
                                  : () => change(
                                      block: false,
                                      follow: !value.following,
                                    ),
                              child: Text(
                                value.following ? c.l.unfollow : c.l.follow,
                              ),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => change(block: true, follow: false),
                              child: Text(c.l.block),
                            ),
                          ],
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
