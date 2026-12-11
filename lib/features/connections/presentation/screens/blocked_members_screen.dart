import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';

class BlockedMembersScreen extends ConsumerStatefulWidget {
  const BlockedMembersScreen({super.key});
  @override
  ConsumerState<BlockedMembersScreen> createState() => _BlocksState();
}

class _BlocksState extends ConsumerState<BlockedMembersScreen> {
  final busy = <String>{};
  Future<void> unblock(String id) async {
    if (!busy.add(id)) return;
    setState(() {});
    try {
      await ConnectionsApi(ref.read(userClientProvider)).block(id, false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(requestMessage(context, e))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(memberPageProvider);
        ref.invalidate(blockedMembersProvider);
        setState(() => busy.remove(id));
      }
    }
  }

  @override
  Widget build(BuildContext c) {
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    return Scaffold(
      appBar: AppBar(title: Text(c.l.blockedPeople)),
      body: SafeArea(
        child: PageBody(
          children: [
            ref
                .watch(blockedMembersProvider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => RequestFeedback(
                    e,
                    () => ref.invalidate(blockedMembersProvider),
                  ),
                  data: (members) => Column(
                    children: [
                      if (members.isEmpty)
                        EmptyContent(icon: Icons.block, text: c.l.noBlocks),
                      for (final member in members)
                        ListTile(
                          leading: PersonAvatar(
                            member.name,
                            imageUrl: member.avatarUrl,
                            imageOrigin: imageOrigin,
                          ),
                          title: Text(member.name),
                          trailing: TextButton(
                            onPressed: busy.contains(member.id)
                                ? null
                                : () => unblock(member.id),
                            child: Text(c.l.unblock),
                          ),
                        ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
