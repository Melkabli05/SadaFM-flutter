import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class LiveConversation extends StatefulWidget {
  const LiveConversation({
    required this.voice,
    required this.room,
    required this.myId,
    super.key,
  });
  final LiveVoice voice;
  final JoinedRoom room;
  final String myId;
  @override
  State<LiveConversation> createState() => _ConversationState();
}

class _ConversationState extends State<LiveConversation> {
  late final text = TextEditingController(text: widget.voice.draft);
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final draft = text.text;
    if (draft.trim().isEmpty || draft.trim().length > 500) return;
    final voice = widget.voice;
    final ok = await voice.perform((id) => voice.api.comment(id, draft.trim()));
    if (ok && voice.draft == draft) {
      voice.draft = '';
      if (mounted) setState(text.clear);
    }
  }

  @override
  Widget build(BuildContext c) {
    final room = widget.room, voice = widget.voice;
    final enabled = voice.fresh && !voice.busy;
    final names = {
      for (final p in [...room.speakers, ...room.audience]) p.id: p.name,
    };
    final reactions = {
      for (final item in room.snapshot['chat']['reactions'] as List)
        item['commentId'] as String: item,
    };
    final poll = room.poll;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (poll != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(poll['question'] as String, style: c.text.titleLarge),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final choice in ['A', 'B'])
                      ChoiceChip(
                        selected:
                            room.snapshot['engagement']['myPollVote'] == choice,
                        label: Text(
                          '${poll['option$choice']} · ${poll['count$choice']}',
                        ),
                        onSelected: enabled && poll['status'] == 'OPEN'
                            ? (v) => voice.perform(
                                (id) => voice.api.vote(
                                  id,
                                  poll['id'] as String,
                                  choice,
                                ),
                              )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        Text(c.l.roomComments, style: c.text.titleLarge),
        if (room.messages.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(c.l.noComments),
          ),
        for (final m in room.messages)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              m.author == widget.myId
                  ? c.l.you
                  : names[m.author] ?? c.l.participant,
              style: c.text.labelLarge,
            ),
            subtitle: Text(m.type == 'GIF' ? 'GIF' : m.content),
            trailing: IconButton(
              tooltip: c.l.reaction,
              onPressed: enabled && !room.chatMuted
                  ? () => voice.perform(
                      (id) => voice.api.react(
                        id,
                        m.id,
                        reactions[m.id]?['mine'] == 'HEART' ? null : 'HEART',
                      ),
                    )
                  : null,
              icon: Icon(
                reactions[m.id]?['mine'] == 'HEART'
                    ? Icons.favorite
                    : Icons.favorite_border,
              ),
            ),
          ),
        if (!room.chatMuted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: TextField(
              controller: text,
              maxLength: 500,
              minLines: 1,
              maxLines: 4,
              onChanged: (v) => setState(() => voice.draft = v),
              decoration: InputDecoration(
                labelText: c.l.write,
                suffixIcon: IconButton(
                  tooltip: c.l.send,
                  onPressed: enabled && text.text.trim().isNotEmpty
                      ? send
                      : null,
                  icon: const Icon(Icons.send),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
