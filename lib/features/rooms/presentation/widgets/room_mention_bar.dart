import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_mention_controller.dart';

class RoomMentionButton extends StatelessWidget {
  const RoomMentionButton({
    required this.controller,
    required this.focusNode,
    super.key,
  });

  final RoomMentionController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('room-mention-button'),
    tooltip: context.l.roomMentionParticipant,
    onPressed: () {
      controller.startMention();
      focusNode.requestFocus();
    },
    constraints: const BoxConstraints.tightFor(
      width: Space.xxxxl,
      height: Space.xxxxl,
    ),
    icon: const Icon(Icons.alternate_email_rounded, size: 20),
  );
}

/// The known room roster, never a global people search.
class RoomMentionBar extends StatefulWidget {
  const RoomMentionBar({
    required this.controller,
    required this.focusNode,
    required this.participants,
    required this.myId,
    this.imageOrigin,
    this.onBrowseListeners,
    super.key,
  });

  final RoomMentionController controller;
  final FocusNode focusNode;
  final List<RoomSpeaker> participants;
  final String myId;
  final Uri? imageOrigin;
  final VoidCallback? onBrowseListeners;

  @override
  State<RoomMentionBar> createState() => _RoomMentionBarState();
}

class _RoomMentionBarState extends State<RoomMentionBar> {
  final _choicesFocus = FocusNode(
    debugLabel: 'Room mention choices',
    skipTraversal: true,
    canRequestFocus: false,
  );

  @override
  void dispose() {
    _choicesFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.controller,
      widget.focusNode,
      _choicesFocus,
    ]),
    builder: (context, _) {
      final active = (widget.focusNode.hasFocus || _choicesFocus.hasFocus)
          ? widget.controller.activeMention
          : null;
      if (active == null) return const SizedBox.shrink();
      if (widget.controller.mentions.length >= roomMentionLimit) {
        return Semantics(
          liveRegion: true,
          child: Text(
            context.l.roomMentionLimit,
            style: context.text.bodySmall,
          ),
        );
      }
      final query = active.query.toLowerCase();
      final seen = {widget.myId};
      final matches = <RoomSpeaker>[];
      for (final person in widget.participants) {
        final token = roomMentionName(person);
        if (token.isEmpty || !seen.add(person.id)) continue;
        if (token.toLowerCase().contains(query) ||
            (person.name?.toLowerCase().contains(query) ?? false)) {
          matches.add(person);
        }
      }
      final canBrowse = widget.onBrowseListeners != null;
      if (matches.isEmpty && !canBrowse) {
        return Semantics(
          liveRegion: true,
          child: Text(
            context.l.roomMentionNoMatches,
            style: context.text.bodySmall,
          ),
        );
      }
      return Focus(
        focusNode: _choicesFocus,
        child: TextFieldTapRegion(
          child: Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: Semantics(
              container: true,
              label: context.l.roomMentionParticipant,
              child: SingleChildScrollView(
                key: const ValueKey('room-mention-suggestions'),
                scrollDirection: Axis.horizontal,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                child: Row(
                  spacing: Space.xs,
                  children: [
                    for (final person in matches)
                      TextButton(
                        key: ValueKey('room-mention-choice-${person.id}'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size.square(Space.xxxxl),
                          backgroundColor: context.colors.primaryContainer,
                          foregroundColor: context.colors.onPrimaryContainer,
                        ).copyWith(shape: SadaShapes.press(context)),
                        onPressed: () {
                          if (widget.controller.selectMention(person)) {
                            widget.focusNode.requestFocus();
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: Space.xs,
                          children: [
                            ExcludeSemantics(
                              child: PersonAvatar(
                                person.name ?? roomMentionName(person),
                                radius: 11,
                                imageUrl: person.avatarUrl,
                                imageOrigin: widget.imageOrigin,
                              ),
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 152),
                              child: Text(
                                person.name ?? roomMentionName(person),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (canBrowse)
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size.square(Space.xxxxl),
                        ),
                        onPressed: widget.onBrowseListeners,
                        child: Text(context.l.roomMentionMoreListeners),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
