import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';

class ParticipantStage extends StatelessWidget {
  const ParticipantStage({
    super.key,
    required this.room,
    required this.session,
  });
  final DemoRoom room;
  final RoomSession session;

  @override
  Widget build(BuildContext context) {
    final speakers = room.speakers
        .take(room.count)
        .where(
          (name) => session.onStage || name != 'Jilali' || name == room.host,
        )
        .toList();
    final audience = (room.count - speakers.length).clamp(0, 8).toInt();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${context.l.stage} · ${speakers.length}/${room.maxStageSeats}',
          style: context.text.titleMedium,
        ),
        const SizedBox(height: 12),
        Card.filled(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (c, b) {
                final largeText = SadaLayout.stacksForLargeText(c);
                final columns = largeText
                    ? (b.maxWidth < 220 ? 1 : 2)
                    : speakers.length <= 2
                    ? speakers.length.clamp(1, 2).toInt()
                    : b.maxWidth < 300
                    ? 2
                    : b.maxWidth < 420
                    ? 3
                    : speakers.length <= 6
                    ? 3
                    : 4;
                final width = b.maxWidth / columns;
                final radius = (width * .32)
                    .clamp(20.0, speakers.length <= 2 ? 40.0 : 30.0)
                    .toDouble();
                return Wrap(
                  alignment: WrapAlignment.center,
                  runSpacing: 16,
                  children: [
                    for (final name in speakers)
                      SizedBox(
                        width: width,
                        child: Column(
                          children: [
                            PersonAvatar(name, radius: radius),
                            const SizedBox(height: 6),
                            Text(name, textAlign: TextAlign.center),
                            if (name == 'Jilali' && session.onStage)
                              Icon(
                                session.muted ? Icons.mic_off : Icons.mic,
                                size: 18,
                                semanticLabel: session.muted
                                    ? c.l.micOff
                                    : c.l.micOn,
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '${context.l.listeners} · ${room.count - speakers.length}',
          style: context.text.titleMedium,
        ),
        if (audience > 0) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: audience,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => PersonAvatar('L${i + 1}', radius: 20),
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
