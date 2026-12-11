import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/providers/live_directory_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/discovery/presentation/widgets/open_room_sheet.dart';

class LiveDiscoveryScreen extends ConsumerStatefulWidget {
  const LiveDiscoveryScreen({super.key});
  @override
  ConsumerState<LiveDiscoveryScreen> createState() => _DiscoveryState();
}

class _DiscoveryState extends ConsumerState<LiveDiscoveryScreen> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final imageOrigin = Uri.parse(ref.watch(configurationProvider).userOrigin);
    return Scaffold(
      appBar: AppBar(title: const Text('SadaFM')),
      floatingActionButton: ListenableBuilder(
        listenable: ref.watch(liveVoiceProvider),
        builder: (c, _) {
          final voice = ref.read(liveVoiceProvider);
          if (voice.roomId != null || voice.busy) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: Text(c.l.createRoom),
            onPressed: () async {
              final id = await showModalBottomSheet<String>(
                context: c,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => const OpenRoomSheet(),
              );
              if (id != null && c.mounted) {
                c.push('/room/${Uri.encodeComponent(id)}');
              }
            },
          );
        },
      ),
      body: SafeArea(
        top: false,
        child: PageBody(
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l.discover,
                style: context.text.headlineMedium,
              ),
            ),
            const SizedBox(height: 16),
            SearchBar(
              hintText: context.l.searchRooms,
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 16),
            ref
                .watch(liveDirectoryProvider)
                .when(
                  skipLoadingOnRefresh: false,
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => RequestFeedback(
                    e,
                    () => ref.invalidate(liveDirectoryProvider),
                  ),
                  data: (rooms) {
                    final visible = rooms
                        .where(
                          (r) => [
                            r.title,
                            r.host ?? '',
                            languageLabel(context, r.language),
                          ].any((v) => v.toLowerCase().contains(query)),
                        )
                        .toList();
                    if (visible.isEmpty) {
                      return EmptyContent(
                        icon: Icons.forum_outlined,
                        text: query.isEmpty
                            ? context.l.noOpenRooms
                            : context.l.noRooms,
                      );
                    }
                    return Column(
                      children: [
                        for (final room in visible)
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 4,
                            ),
                            leading: PersonAvatar(
                              room.host ?? context.l.host,
                              radius: 24,
                              imageUrl: room.hostAvatarUrl,
                              imageOrigin: imageOrigin,
                            ),
                            title: Text(
                              room.title,
                              style: context.text.titleMedium,
                            ),
                            subtitle: Text(
                              [
                                languageLabel(context, room.language),
                                if (room.host != null) room.host!,
                                context.l.roomAttendance(room.count),
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(
                              '/room/${Uri.encodeComponent(room.id)}',
                            ),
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
}
