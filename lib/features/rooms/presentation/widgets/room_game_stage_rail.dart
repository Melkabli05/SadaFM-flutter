import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_layout.dart';

class RoomGameStagePerson {
  const RoomGameStagePerson({
    required this.id,
    required this.name,
    required this.host,
    required this.moderator,
    required this.speaking,
    required this.muted,
    this.imageUrl,
    this.imageOrigin,
    this.turn = false,
    this.seconds,
  });
  final String id, name;
  final String? imageUrl;
  final Uri? imageOrigin;
  final bool host, moderator, speaking, turn;
  final bool? muted;
  final int? seconds;

  String description(BuildContext c) => [
    name,
    if (host) c.l.host else if (moderator) c.l.moderatorRole,
    if (muted == true) c.l.micOff else if (speaking) c.l.speaking,
    if (turn) c.l.activityTurn,
    if (seconds != null) c.l.microMicSecondsLeft(seconds!),
  ].join(', ');
}

/// A single, fixed row of actual speakers during a game. Small portraits
/// are not separate tiny hit targets: the entire row opens the full roster.
class RoomGameStageRail extends StatelessWidget {
  const RoomGameStageRail({
    required this.people,
    required this.capacity,
    required this.audienceCount,
    required this.onStage,
    required this.onAudience,
    this.preview = false,
    super.key,
  });
  final List<RoomGameStagePerson> people;
  final int capacity, audienceCount;
  final VoidCallback onStage, onAudience;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    String decimal(int n) => MaterialLocalizations.of(context).formatDecimal(n);
    final title =
        '${context.l.stage} · ${decimal(people.length)}/${decimal(capacity)}';
    return Column(
      key: const ValueKey('room-game-stage-rail'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: context.text.roomSectionTitle)),
            if (preview)
              Flexible(
                child: Text(
                  context.l.demoPreview,
                  style: context.text.labelSmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (audienceCount > 0)
              TextButton.icon(
                key: const ValueKey('room-game-audience-count'),
                onPressed: onAudience,
                icon: const Icon(Icons.headphones_outlined, size: 18),
                label: Text(
                  decimal(audienceCount),
                  semanticsLabel:
                      '${context.l.listeners}: ${decimal(audienceCount)}',
                ),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                ),
              ),
          ],
        ),
        if (people.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              // Phones show eight stable seats; a larger pane can show all 12.
              // Reserve a separate overflow marker when additional seats exist.
              final width = constraints.maxWidth;
              final visibleCount = gameStagePreviewCount(width, people.length);
              final hidden = people.length - visibleCount;
              final hiddenActive = people
                  .skip(visibleCount)
                  .where((person) => person.speaking && person.muted != true)
                  .firstOrNull;
              final slots = visibleCount + (hidden > 0 ? 1 : 0);
              final slot = (width / slots).clamp(0.0, 64.0);
              final radius = ((slot - 6) / 2).clamp(0.0, 18.0);
              final names =
                  slot >= 42 && !SadaLayout.stacksForLargeText(context);
              return Semantics(
                key: const ValueKey('room-game-stage-roster'),
                button: true,
                label: [
                  context.l.roomSeeAllSpeakers,
                  title,
                  ...people.map((person) => person.description(context)),
                ].join(', '),
                onTap: onStage,
                child: InkWell(
                  onTap: onStage,
                  excludeFromSemantics: true,
                  borderRadius: BorderRadius.circular(SadaRadii.medium),
                  child: ExcludeSemantics(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        key: const ValueKey('room-game-stage-single-row'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final person in people.take(visibleCount))
                            SizedBox(
                              key: ValueKey('room-game-speaker-${person.id}'),
                              width: slot,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      RoomSpeakingRing(
                                        key: ValueKey(
                                          'room-speaking-ring-${person.id}',
                                        ),
                                        speaking:
                                            person.speaking &&
                                            person.muted != true,
                                        child: PersonAvatar(
                                          person.name,
                                          radius: radius,
                                          imageUrl: person.imageUrl,
                                          imageOrigin: person.imageOrigin,
                                        ),
                                      ),
                                      if (person.host || person.moderator)
                                        PositionedDirectional(
                                          start: -1,
                                          top: -1,
                                          child: _StageBadge(
                                            icon: person.host
                                                ? Icons.home
                                                : Icons.verified_user_outlined,
                                            tone: SadaAccent.ocean,
                                          ),
                                        ),
                                      if (person.turn)
                                        PositionedDirectional(
                                          end: -1,
                                          top: -1,
                                          child: _StageBadge(
                                            key: const ValueKey(
                                              'room-activity-turn-mark',
                                            ),
                                            icon: Icons.interests_outlined,
                                            tone: SadaAccent.lavender,
                                          ),
                                        ),
                                      if (person.muted == true ||
                                          person.speaking)
                                        PositionedDirectional(
                                          end: -1,
                                          bottom: -1,
                                          child: _StageBadge(
                                            icon: person.muted == true
                                                ? Icons.mic_off_outlined
                                                : Icons.graphic_eq,
                                            tone: SadaAccent.ocean,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (names)
                                    Text(
                                      person.name,
                                      style: context.text.labelSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                ],
                              ),
                            ),
                          if (hidden > 0)
                            SizedBox(
                              width: slot,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hiddenActive != null)
                                    Tooltip(
                                      message:
                                          '${hiddenActive.name} · ${context.l.speaking}',
                                      child: Icon(
                                        Icons.graphic_eq_rounded,
                                        key: const ValueKey(
                                          'room-game-hidden-speaking',
                                        ),
                                        size: 16,
                                        color: context.colors.primary,
                                      ),
                                    ),
                                  Text(
                                    '+${decimal(hidden)}',
                                    textAlign: TextAlign.center,
                                    style: context.text.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _StageBadge extends StatelessWidget {
  const _StageBadge({required this.icon, required this.tone, super.key});
  final IconData icon;
  final SadaAccent tone;

  @override
  Widget build(BuildContext context) {
    final colors = tone.colors(context.colors);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.container,
        shape: BoxShape.circle,
        border: Border.all(color: context.colors.surface, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Icon(icon, color: colors.onContainer, size: 10),
      ),
    );
  }
}
