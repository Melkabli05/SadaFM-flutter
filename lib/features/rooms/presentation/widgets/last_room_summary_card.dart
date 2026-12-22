import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

/// A lightweight session recap, not a transcript or a saved notebook.
class LastRoomSummaryCard extends ConsumerWidget {
  const LastRoomSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voice = ref.watch(liveVoiceProvider);
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final summary = voice.lastRoomSummary;
        if (summary == null || voice.roomId != null || voice.busy) {
          return const SizedBox.shrink();
        }

        final colors = context.colors;
        final duration = summary.elapsed;
        final label = duration.inMinutes == 0
            ? context.l.roomRecapUnderMinute
            : context.l.roomRecapMinutes(duration.inMinutes);
        return Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: Card.filled(
            color: colors.tertiaryContainer,
            child: ListTile(
              title: Text(
                context.l.lastRoomRecap,
                style: context.text.titleMedium?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
              subtitle: Text(
                context.l.roomRecapDetails(summary.title, label),
                style: context.text.bodyMedium?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
              trailing: IconButton(
                color: colors.onTertiaryContainer,
                tooltip: context.l.dismissRoomRecap,
                onPressed: voice.dismissLastRoomSummary,
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        );
      },
    );
  }
}
