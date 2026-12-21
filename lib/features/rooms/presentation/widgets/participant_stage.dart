import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/rooms/models/room_session.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_audience_rail.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';

class ParticipantStage extends StatefulWidget {
  const ParticipantStage({
    required this.room,
    required this.session,
    this.compact = false,
    this.summaryOnly = false,
    this.allowExpansion = true,
    super.key,
  });

  final DemoRoom room;
  final RoomSession session;
  final bool compact, summaryOnly, allowExpansion;

  @override
  State<ParticipantStage> createState() => _ParticipantStageState();
}

class _ParticipantStageState extends State<ParticipantStage> {
  bool showAll = false;

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final session = widget.session;
    final speakers = session.speakers;
    final audience = session.listeners;
    final listenerCount = audience.length;
    if (widget.summaryOnly) {
      return Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => _showAudience(context, speakers, stage: true),
              child: Text(
                '${context.l.stage} · ${speakers.length}/${room.maxStageSeats}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (listenerCount > 0)
            TextButton(
              key: const ValueKey('room-listener-count'),
              onPressed: () => _showAudience(context, audience),
              child: Text('${context.l.listeners} · $listenerCount'),
            ),
        ],
      );
    }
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
            final previewLimit = widget.compact ? columns : columns * 2;
            return Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: spacing,
                  runSpacing: Space.xs,
                  children: [
                    for (final name in speakers.take(
                      showAll && widget.allowExpansion
                          ? speakers.length
                          : previewLimit,
                    ))
                      SizedBox(
                        width: width,
                        child: _SpeakerTile(
                          name: name,
                          host: name == room.host,
                          speaking: name == room.previewSpeaker,
                          muted: name == room.viewer ? session.muted : null,
                          moderator:
                              name == room.viewer &&
                              room.canManage &&
                              !room.owned,
                        ),
                      ),
                  ],
                ),
                if (speakers.length > previewLimit)
                  TextButton.icon(
                    key: const ValueKey('preview-toggle-speakers'),
                    onPressed: () {
                      if (widget.allowExpansion) {
                        setState(() => showAll = !showAll);
                      } else {
                        _showAudience(context, speakers, stage: true);
                      }
                    },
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
        if (listenerCount > 0)
          RoomAudienceRail(
            count: listenerCount,
            avatarCount: audience.length,
            onViewAll: () => _showAudience(context, audience),
            avatarBuilder: (context, index) => RoomAudienceAvatar(
              name: audience[index],
              imageUrl: demoAvatarFor(audience[index]),
            ),
          ),
      ],
    );
  }

  Future<void> _showAudience(
    BuildContext context,
    List<String> audience, {
    bool stage = false,
  }) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    shape: SadaShapes.sheet,
    sheetAnimationStyle: SadaMotion.controlSheet(context),
    builder: (context) => FractionallySizedBox(
      heightFactor: .6,
      child: SafeArea(
        top: false,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          itemCount: audience.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Semantics(
                header: true,
                child: Padding(
                  padding: const EdgeInsets.all(Space.sm),
                  child: Text(
                    stage ? context.l.stage : context.l.listeners,
                    style: context.text.titleLarge,
                  ),
                ),
              );
            }
            final name = audience[index - 1];
            return ListTile(
              leading: ExcludeSemantics(
                child: PersonAvatar(
                  name,
                  radius: 18,
                  imageUrl: demoAvatarFor(name),
                ),
              ),
              title: Text(name),
              subtitle: name == widget.room.host
                  ? Text(context.l.host)
                  : name == widget.room.viewer && widget.room.canManage
                  ? Text(context.l.moderatorRole)
                  : null,
            );
          },
        ),
      ),
    ),
  );
}

class _SpeakerTile extends StatelessWidget {
  const _SpeakerTile({
    required this.name,
    required this.host,
    required this.moderator,
    required this.muted,
    required this.speaking,
  });

  final String name;
  final bool host, moderator, speaking;
  final bool? muted;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Stack(
        clipBehavior: Clip.none,
        children: [
          Semantics(
            label: speaking ? context.l.speaking : null,
            child: RoomSpeakingRing(
              speaking: speaking,
              child: PersonAvatar(
                name,
                radius: 22,
                imageUrl: demoAvatarFor(name),
              ),
            ),
          ),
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
      Text(
        name,
        style: context.text.labelLarge,
        textAlign: TextAlign.center,
        maxLines: SadaLayout.stacksForLargeText(context) ? 2 : 1,
        overflow: TextOverflow.ellipsis,
      ),
      if (host || moderator)
        Text(
          host ? context.l.host : context.l.moderatorRole,
          style: context.text.labelSmall?.copyWith(
            color: context.colors.primary,
          ),
          textAlign: TextAlign.center,
        ),
    ],
  );
}
