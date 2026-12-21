import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';

class ParticipantStage extends StatefulWidget {
  const ParticipantStage({
    required this.room,
    required this.session,
    super.key,
  });

  final DemoRoom room;
  final RoomSession session;

  @override
  State<ParticipantStage> createState() => _ParticipantStageState();
}

class _ParticipantStageState extends State<ParticipantStage> {
  bool showAll = false;

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final session = widget.session;
    final speakers = room.speakers
        .take(room.count)
        .where(
          (name) => session.onStage || name != 'Jilali' || name == room.host,
        )
        .toList();
    final listenerCount = room.count - speakers.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: Space.sm,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                '${context.l.stage} · ${speakers.length}/${room.maxStageSeats}',
                style: context.text.titleMedium,
              ),
            ),
            if (listenerCount > 0)
              Text(
                '${context.l.listeners} · $listenerCount',
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xs),
        LayoutBuilder(
          builder: (context, bounds) {
            final largeText = SadaLayout.stacksForLargeText(context);
            final columns = largeText
                ? (bounds.maxWidth < 220 ? 1 : 2)
                : (bounds.maxWidth < 300 ? 3 : 4);
            const spacing = Space.xs;
            final width = (bounds.maxWidth - spacing * (columns - 1)) / columns;
            final previewLimit = columns * 2;
            return Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: spacing,
                  runSpacing: Space.sm,
                  children: [
                    for (final name in speakers.take(
                      showAll ? speakers.length : previewLimit,
                    ))
                      SizedBox(
                        width: width,
                        child: _SpeakerTile(
                          name: name,
                          host: name == room.host,
                          muted:
                              (room.owned || name == 'Jilali') &&
                                  session.onStage
                              ? session.muted
                              : null,
                        ),
                      ),
                  ],
                ),
                if (speakers.length > previewLimit)
                  TextButton.icon(
                    key: const ValueKey('preview-toggle-speakers'),
                    onPressed: () => setState(() => showAll = !showAll),
                    icon: Icon(showAll ? Icons.expand_less : Icons.expand_more),
                    label: Text(
                      showAll
                          ? context.l.roomShowFewerSpeakers
                          : context.l.roomSeeAllSpeakers,
                    ),
                  ),
              ],
            );
          },
        ),
        if (listenerCount > 0) ...[
          const SizedBox(height: Space.md),
          Semantics(
            header: true,
            child: Text(
              '${context.l.listeners} · $listenerCount',
              style: context.text.titleSmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final name in room.listeners.take(8))
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PersonAvatar(
                      name,
                      radius: 18,
                      imageUrl: demoAvatarFor(name),
                    ),
                    const SizedBox(height: Space.xxs),
                    Text(
                      name,
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              if (listenerCount > 8)
                CircleAvatar(
                  radius: 18,
                  backgroundColor: context.colors.surfaceContainerHigh,
                  foregroundColor: context.colors.onSurfaceVariant,
                  child: Text(
                    '+${listenerCount - 8}',
                    style: context.text.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SpeakerTile extends StatelessWidget {
  const _SpeakerTile({
    required this.name,
    required this.host,
    required this.muted,
  });

  final String name;
  final bool host;
  final bool? muted;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Stack(
        clipBehavior: Clip.none,
        children: [
          PersonAvatar(name, radius: 22, imageUrl: demoAvatarFor(name)),
          if (muted case final micOff?)
            PositionedDirectional(
              end: -2,
              bottom: -2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    micOff ? Icons.mic_off : Icons.mic,
                    size: 13,
                    color: context.colors.onSurfaceVariant,
                    semanticLabel: micOff ? context.l.micOff : context.l.micOn,
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: Space.xs),
      Text(name, style: context.text.labelLarge, textAlign: TextAlign.center),
      if (host)
        Text(
          context.l.host,
          style: context.text.labelSmall?.copyWith(
            color: context.colors.primary,
          ),
          textAlign: TextAlign.center,
        ),
    ],
  );
}
