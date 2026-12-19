import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';

import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key});
  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  String filter = 'all', query = '';
  Future<void> createRoom() async {
    var title = '';
    final key = GlobalKey<FormState>();
    final profile = ref.read(profileProvider);
    var language =
        profile.learning.keys
            .where((v) => ['en', 'fr', 'ar'].contains(v))
            .firstOrNull ??
        'ar';
    final room = await showModalBottomSheet<DemoRoom>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              20 + MediaQuery.viewInsetsOf(c).bottom,
            ),
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(c.l.createRoom, style: c.text.headlineSmall),
                  const SizedBox(height: 16),
                  TextFormField(
                    onChanged: (v) => title = v,
                    decoration: InputDecoration(labelText: c.l.roomTitle),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? c.l.roomTitleRequired
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: language,
                    items: [
                      for (final code in ['en', 'fr', 'ar'])
                        DropdownMenuItem(
                          value: code,
                          child: Text(languageLabel(c, code)),
                        ),
                    ],
                    onChanged: (v) =>
                        setDialogState(() => language = v ?? 'ar'),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      if (key.currentState!.validate()) {
                        Navigator.pop(
                          c,
                          DemoRoom(
                            'local-${DateTime.now().microsecondsSinceEpoch}',
                            title.trim(),
                            language,
                            profile.name,
                            1,
                            owned: true,
                          ),
                        );
                      }
                    },
                    child: Text(c.l.createRoom),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(c.l.cancel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted && room != null) await join(room);
  }

  Future<void> join(DemoRoom room) async {
    final current = ref.read(roomSessionProvider).room;
    if (current != null &&
        current.id != room.id &&
        !await confirmAction(
          context,
          context.l.switchConfirm,
          description: context.l.switchDetails,
          action: context.l.proceed,
        )) {
      return;
    }
    if (!mounted) return;
    ref.read(roomSessionProvider.notifier).join(room);
    context.push('/room/${room.id}');
  }

  @override
  Widget build(BuildContext context) {
    final local = ref.watch(roomSessionProvider).room;
    final learning = ref.watch(profileProvider).learning;
    final rooms = [...demoRooms, if (local?.owned == true) local!]
        .where(
          (r) =>
              (filter == 'all' || r.language == filter) &&
              '${r.title} ${r.host} ${languageLabel(context, r.language)}'
                  .toLowerCase()
                  .contains(query.trim().toLowerCase()),
        )
        .toList();
    if (filter == 'all' && query.trim().isEmpty) {
      final original = List.of(rooms);
      rooms.sort((a, b) {
        int rank(DemoRoom room) => room.id == local?.id
            ? 0
            : learning.containsKey(room.language)
            ? 1
            : 2;
        final order = rank(a).compareTo(rank(b));
        return order == 0
            ? original.indexOf(a).compareTo(original.indexOf(b))
            : order;
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text('SadaFM')),
      body: PageBody(
        children: [
          const DemoNote(),
          Text(context.l.rooms, style: context.text.headlineMedium),
          const SizedBox(height: 16),
          SearchBar(
            hintText: context.l.searchRooms,
            leading: const Icon(Icons.search),
            onChanged: (v) => setState(() => query = v),
            elevation: const WidgetStatePropertyAll(0),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.tonalIcon(
              style: context.tonalActionStyle,
              onPressed: createRoom,
              icon: const Icon(Icons.add),
              label: Text(context.l.createRoom),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final k in ['all', 'en', 'fr', 'ar'])
                ChoiceChip(
                  label: Text(
                    k == 'all' ? context.l.all : languageLabel(context, k),
                  ),
                  selected: filter == k,
                  onSelected: (_) => setState(() => filter = k),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(context.l.liveConversations, style: context.text.titleLarge),
          const SizedBox(height: 12),
          if (rooms.isEmpty)
            EmptyContent(icon: Icons.search_off, text: context.l.noRooms),
          for (final room in rooms)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: context.colors.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () => join(room),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.graphic_eq,
                              color: context.colors.onSurface,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              context.l.live,
                              style: context.text.labelLarge?.copyWith(
                                color: context.colors.onSurface,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.headphones, size: 18),
                            const SizedBox(width: 4),
                            Text('${room.count}'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(room.title, style: context.text.titleLarge),
                        const SizedBox(height: 4),
                        Chip(
                          avatar: Icon(
                            Icons.translate,
                            size: 18,
                            color: context.colors.onTertiaryContainer,
                          ),
                          label: Text(languageLabel(context, room.language)),
                          labelStyle: context.text.labelLarge?.copyWith(
                            color: context.colors.onTertiaryContainer,
                          ),
                          backgroundColor: context.colors.tertiaryContainer,
                          side: BorderSide.none,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            PersonAvatar(room.host, radius: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                room.host,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                room.id == local?.id
                                    ? context.l.resumeRoom
                                    : context.l.join,
                                style: context.text.labelLarge,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
