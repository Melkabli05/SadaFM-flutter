import 'package:go_router/go_router.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class MemberDirectoryScreen extends ConsumerStatefulWidget {
  const MemberDirectoryScreen({this.list = 'matches', super.key});
  final String list;
  @override
  ConsumerState<MemberDirectoryScreen> createState() => _DirectoryState();
}

class _DirectoryState extends ConsumerState<MemberDirectoryScreen> {
  Timer? debounce;
  String term = '';
  final extra = <MemberQuery>[];
  final busy = <String>{};
  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  Future<void> follow(MemberSummary person) async {
    if (!busy.add(person.id)) return;
    setState(() {});
    try {
      await ConnectionsApi(ref.read(userClientProvider))
          .follow(person.id, !person.following);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(requestMessage(context, e))));
      }
    } finally {
      if (mounted) {
        ref.invalidate(memberPageProvider);
        setState(() {
          busy.remove(person.id);
          extra.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext c) {
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    final root = (
      term: term,
      list: widget.list,
      afterTime: null as String?,
      afterId: null as String?,
      page: 0,
    );
    final pages = [root, ...extra];
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (widget.list) {
          'following' => c.l.following,
          'followers' => c.l.followers,
          _ => c.l.people,
        }),
      ),
      body: SafeArea(
        child: PageBody(
          children: [
            if (widget.list == 'matches') ...[
              Text(c.l.findPartner, style: c.text.headlineMedium),
              const SizedBox(height: 16),
              TextField(
                maxLength: 50,
                decoration: InputDecoration(
                  labelText: c.l.search,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) {
                  debounce?.cancel();
                  debounce = Timer(const Duration(milliseconds: 300), () {
                    if (mounted) {
                      setState(() {
                        term = v.trim();
                        extra.clear();
                      });
                    }
                  });
                },
              ),
            ],
            for (final key in pages)
              ref
                  .watch(memberPageProvider(key))
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) =>
                        e is ApiFailure &&
                            e.problemType ==
                                'urn:SadaFM:user:problem:no-learning-language'
                        ? Text(c.l.matchNeedsLanguage)
                        : RequestFeedback(
                            e,
                            () => ref.invalidate(memberPageProvider(key)),
                          ),
                    data: (p) => Column(
                      children: [
                        if (key == root && p.members.isEmpty)
                          EmptyContent(
                            icon: Icons.people_outline,
                            text: switch (widget.list) {
                              'following' => c.l.noFollowing,
                              'followers' => c.l.noFollowers,
                              _ => c.l.noPeople,
                            },
                          ),
                        for (final member in p.members)
                          ListTile(
                            onTap: () => c.push(
                              '/people/${Uri.encodeComponent(member.id)}',
                            ),
                            contentPadding: EdgeInsets.zero,
                            leading: PersonAvatar(
                              member.name,
                              imageUrl: member.avatarUrl,
                              imageOrigin: imageOrigin,
                            ),
                            title: Text(member.name),
                            subtitle: Text(
                              '@${member.username} · ${languageLabel(c, member.language)}',
                            ),
                            trailing: IconButton.filledTonal(
                              tooltip: member.following
                                  ? c.l.unfollow
                                  : c.l.follow,
                              onPressed: busy.contains(member.id)
                                  ? null
                                  : () => follow(member),
                              icon: Icon(
                                member.following
                                    ? Icons.person_remove_outlined
                                    : Icons.person_add_alt,
                              ),
                            ),
                          ),
                        if (key == pages.last && p.next != null)
                          TextButton(
                            onPressed: () => setState(() => extra.add(p.next!)),
                            child: Text(c.l.showMore),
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
