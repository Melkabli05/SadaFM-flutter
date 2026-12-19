import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/create_room_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';

import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/room_discovery_card.dart';

class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key});
  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  String filter = 'all', query = '';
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
        topPadding: Space.sm,
        children: [
          const DemoNote(),
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.l.searchRooms,
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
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
              child: RoomDiscoveryCard(
                room: ListedRoom(
                  room.id,
                  room.title,
                  room.topic ?? '',
                  room.language,
                  room.host,
                  room.count,
                ),
                imageOrigin: Uri(),
                currentRoom: room.id == local?.id,
                availabilityUnknown: false,
                joining: false,
                pinned: false,
                onAction: () => joinDemoRoom(context, ref, room),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> createDemoRoom(BuildContext context, WidgetRef ref) async {
  final profile = ref.read(profileProvider);
  final active = ref.read(roomSessionProvider).room;
  final id = await showCreateRoomSheet(
    context,
    allowRoomSwitch: true,
    preview: (
      profile: MemberProfile(
        'preview-self',
        profile.name,
        'jilali',
        'ar',
        profile.learning.keys.toList(),
        profile.bio,
        null,
        nativeLanguages: const ['ar'],
      ),
      activeRoomId: active?.id,
      activeTitle: active?.title,
      open:
          ({
            required title,
            required topic,
            required practiceLanguage,
            required speakerLanguage,
            required maxStageSeats,
          }) {
            if (!context.mounted ||
                ref.read(roomSessionProvider).room?.id != active?.id) {
              return null;
            }
            final room = DemoRoom(
              'local-${DateTime.now().microsecondsSinceEpoch}',
              title,
              practiceLanguage,
              profile.name,
              1,
              owned: true,
              topic: topic,
              nativeLanguage: speakerLanguage,
              maxStageSeats: maxStageSeats,
            );
            ref.read(roomSessionProvider.notifier).join(room);
            return room.id;
          },
    ),
  );
  if (context.mounted && id != null) context.push('/room/$id');
}

Future<void> joinDemoRoom(
  BuildContext context,
  WidgetRef ref,
  DemoRoom room,
) async {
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
  if (!context.mounted) return;
  ref.read(roomSessionProvider.notifier).join(room);
  context.push('/room/${room.id}');
}
