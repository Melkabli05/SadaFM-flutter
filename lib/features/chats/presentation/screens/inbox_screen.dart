import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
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
        title: Text(context.l.chats),
        actions: [
          IconButton(
            tooltip: context.l.newChat,
            onPressed: () => setState(() => filter = 3),
            icon: const Icon(Icons.edit_square),
          ),
        ],
      ),
      body: PageBody(
        children: [
          const DemoNote(),
          TextField(
            onChanged: (v) => setState(() => search = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.l.searchChats,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final (i, label) in [
                context.l.all,
                context.l.unread,
                '${context.l.requests} (${s.requests.difference(blocked).length})',
                context.l.newChat,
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
                (drafts[p.id]?.trim().isNotEmpty ?? false)
                    ? '${context.l.draftSaved}: ${drafts[p.id]}'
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
