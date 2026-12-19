import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';

class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});
  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  int filter = 0;
  String search = '';
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _setMode(int mode) {
    searchController.clear();
    setState(() {
      filter = mode;
      search = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(chatProvider);
    final blocked = ref.watch(blocksProvider);
    final drafts = ref.watch(chatDraftProvider);
    final matches = demoPeople
        .where(
          (p) =>
              !blocked.contains(p.id) &&
              !s.declined.contains(p.id) &&
              p.name.toLowerCase().contains(search.toLowerCase()) &&
              (filter == 3 ||
                  (filter == 2
                      ? s.requests.contains(p.id)
                      : s.messages.containsKey(p.id) &&
                            !s.requests.contains(p.id) &&
                            (filter == 0 || s.unread.contains(p.id)))),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(filter == 3 ? context.l.newChat : context.l.chats),
        leading: filter == 3 ? BackButton(onPressed: () => _setMode(0)) : null,
        actions: [
          if (filter != 3)
            IconButton(
              tooltip: context.l.newChat,
              onPressed: () => _setMode(3),
              icon: const Icon(Icons.edit_square),
            ),
        ],
      ),
      body: PageBody(
        topPadding: Space.sm,
        children: [
          const DemoNote(),
          TextField(
            controller: searchController,
            onChanged: (v) => setState(() => search = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: filter == 3
                  ? context.l.searchPeople
                  : context.l.searchChats,
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          if (filter != 3)
            Wrap(
              spacing: 8,
              children: [
                for (final (i, label) in [
                  context.l.all,
                  context.l.unread,
                  '${context.l.requests} (${s.requests.difference(blocked).length})',
                ].indexed)
                  FilterChip(
                    label: Text(label),
                    selected: filter == i,
                    onSelected: (_) => setState(() => filter = i),
                  ),
              ],
            ),
          if (matches.isEmpty)
            EmptyContent(
              icon: Icons.chat_bubble_outline,
              text: filter == 2
                  ? context.l.noRequests
                  : filter == 1
                  ? context.l.noUnreadChats
                  : context.l.noChats,
            ),
          for (final p in matches)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: PersonAvatar(p.name),
              title: Text(p.name),
              subtitle: Text(
                (drafts[p.id]?.text.trim().isNotEmpty ?? false)
                    ? '${context.l.draftSaved}: ${drafts[p.id]?.text}'
                    : s.messages[p.id]?.lastOrNull?.text ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: s.unread.contains(p.id)
                  ? Icon(Icons.circle, size: 10, color: context.colors.primary)
                  : s.muted.contains(p.id)
                  ? const Icon(Icons.notifications_off_outlined, size: 18)
                  : null,
              onTap: () {
                ref.read(chatProvider.notifier).open(p.id);
                context.push('/chat/${p.id}');
              },
            ),
        ],
      ),
    );
  }
}
