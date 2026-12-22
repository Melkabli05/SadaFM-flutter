import 'package:sadafm_mobile/features/connections/presentation/widgets/blocked_person_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/l10n/country_labels.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/people/presentation/providers/member_directory.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';

class BlockedMembersScreen extends ConsumerStatefulWidget {
  const BlockedMembersScreen({super.key});
  @override
  ConsumerState<BlockedMembersScreen> createState() => _BlocksState();
}

class _BlocksState extends ConsumerState<BlockedMembersScreen> {
  final busy = <String>{};
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    setState(() {});
  }

  Future<void> unblock(String id) async {
    if (!busy.add(id)) return;
    setState(() {});
    try {
      await ref.read(memberRelationshipActionsProvider).setBlocked(id, false);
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
      appBar: AppBar(
        toolbarHeight: SadaLayout.stacksForLargeText(c) ? 88 : null,
        title: Text(c.l.blockedPeople, maxLines: 2),
      ),
      body: SafeArea(
        child: PageBody(
          topPadding: Space.sm,
          children: [
            InputDecorationTheme(
              filled: false,
              constraints: const BoxConstraints(),
              child: SearchBar(
                controller: _search,
                leading: const Icon(Icons.search),
                hintText: c.l.searchBlockedPeople,
                trailing: [
                  if (_search.text.isNotEmpty)
                    IconButton(
                      onPressed: _clearSearch,
                      tooltip: c.l.clearSearch,
                      icon: const Icon(Icons.clear),
                    ),
                ],
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: Space.md),
            ref
                .watch(blockedMembersProvider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => RequestFeedback(
                    e,
                    () => ref.invalidate(blockedMembersProvider),
                  ),
                  data: (members) {
                    final query = _search.text.trim().toLowerCase();
                    final filtered = members
                        .where(
                          (member) => [
                            member.name,
                            if (member.username case final username?) ...[
                              username,
                              '@$username',
                            ],
                            if (member.language case final language?)
                              languageLabel(c, language),
                            ?countryLabel(c, member.countryCode),
                          ].any((value) => value.toLowerCase().contains(query)),
                        )
                        .toList();
                    return Column(
                      children: [
                        if (members.isEmpty)
                          EmptyContent(icon: Icons.block, text: c.l.noBlocks)
                        else if (filtered.isEmpty)
                          EmptyContent(
                            icon: Icons.person_search_outlined,
                            text: c.l.noPeopleFoundTryShorter,
                            action: TextButton(
                              onPressed: _clearSearch,
                              child: Text(c.l.clearSearch),
                            ),
                          ),
                        for (final (index, member) in filtered.indexed) ...[
                          if (index > 0) const SizedBox(height: Space.xxs),
                          BlockedPersonTile(
                            name: member.name,
                            avatarUrl: member.avatarUrl,
                            imageOrigin: imageOrigin,
                            details: [
                              if (member.username case final username?)
                                '@$username',
                              if (member.language case final language?)
                                languageLabel(c, language),
                              ?countryLabel(c, member.countryCode),
                            ],
                            busy: busy.contains(member.id),
                            onUnblock: () => unblock(member.id),
                          ),
                        ],
                      ],
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}
