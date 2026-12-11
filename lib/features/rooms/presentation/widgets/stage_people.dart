import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class StagePeople extends StatelessWidget {
  const StagePeople(this.voice, this.room, this.me, {super.key});
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  @override
  Widget build(BuildContext context) {
    final queued = room.queue;
    final available = voice.fresh && !voice.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (room.canManage && queued.isNotEmpty)
          ExpansionTile(
            initiallyExpanded: true,
            title: Text(context.l.raisedHands),
            children: [
              for (final member in queued)
                ListTile(
                  leading: PersonAvatar(member.name ?? context.l.participant),
                  title: Text(member.name ?? context.l.participant),
                  subtitle: Wrap(
                    children: [
                      TextButton(
                        onPressed: available
                            ? () => voice.perform(
                                (id) => voice.api.approve(id, member.id),
                              )
                            : null,
                        child: Text(context.l.bringToStage),
                      ),
                      TextButton(
                        onPressed: available
                            ? () => voice.perform(
                                (id) => voice.api.lowerHand(id, member.id),
                              )
                            : null,
                        child: Text(context.l.decline),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (room.audience.isNotEmpty)
          ExpansionTile(
            title: Text(context.l.listeners),
            children: [
              for (final member in room.audience)
                ListTile(
                  leading: PersonAvatar(member.name ?? context.l.participant),
                  title: Text(member.name ?? context.l.participant),
                  trailing:
                      room.canManage &&
                          member.id != me &&
                          !room.invited(member.id) &&
                          !room.raised(member.id)
                      ? IconButton(
                          tooltip: context.l.inviteToStage,
                          icon: const Icon(Icons.record_voice_over_outlined),
                          onPressed: available
                              ? () => voice.perform(
                                  (id) => voice.api.invite(id, member.id),
                                )
                              : null,
                        )
                      : null,
                ),
            ],
          ),
      ],
    );
  }
}
