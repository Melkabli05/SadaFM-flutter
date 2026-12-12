import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/data/engagement_api.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_editor.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

class LiveActivityPanel extends StatefulWidget {
  const LiveActivityPanel(this.voice, this.room, this.me, {super.key});
  final LiveVoice voice;
  final JoinedRoom room;
  final String me;
  @override
  State<LiveActivityPanel> createState() => _PanelState();
}

class _PanelState extends State<LiveActivityPanel> {
  final text = TextEditingController();
  @override
  void didUpdateWidget(LiveActivityPanel old) {
    super.didUpdateWidget(old);
    if (old.room.activity?['id'] != widget.room.activity?['id']) text.clear();
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> stopWordChain(
    BuildContext context,
    LiveVoice voice,
    EngagementApi api,
    String activityId,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l.stopWordChain),
        content: Text(dialogContext.l.stopWordChainPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.l.stopWordChain),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    await voice.perform((id) => api.stopWordChain(id, activityId));
  }

  @override
  Widget build(BuildContext c) {
    final voice = widget.voice, room = widget.room, me = widget.me;
    final api = EngagementApi(voice.api.http),
        a = room.activity,
        poll = room.poll;
    final enabled = voice.fresh && !voice.busy;
    final modes = [
      if (a == null && room.canManage)
        ...RoomActivity.values.where((v) => v != RoomActivity.poll)
      else if (a == null && room.role == 'SPEAKER')
        RoomActivity.truths,
      if (room.canManage && poll?['status'] != 'OPEN') RoomActivity.poll,
    ];
    final type = a?['type'], turn = a?['speakerUserId'] == me;
    final wordChain = a?['wordChain'] as Map<String, dynamic>?;
    final hasAnswer =
        a?['oddIndex'] != null ||
        a?['answerIndex'] != null ||
        a?['answerText'] != null;
    final options = (a?['options'] ?? a?['statements']) as List?;
    final storyTurn =
        type == 'FINISH_SENTENCE' &&
        turn &&
        room.role != 'LISTENER' &&
        a?['storyLineSubmitted'] != true;
    final canGuess =
        type == 'WORD_CHALLENGE' && a?['authorId'] != me && !hasAnswer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a != null)
          Material(
            color: c.colors.tertiaryContainer,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    RoomActivity.values
                            .where((v) => v.code == type)
                            .firstOrNull
                            ?.label(c) ??
                        c.l.roomActivity,
                    style: c.text.titleLarge,
                  ),
                  if (a['prompt'] is String) Text(a['prompt'] as String),
                  if (a['wordMask'] is String)
                    Text(a['wordMask'] as String, style: c.text.headlineSmall),
                  if (wordChain != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${wordChain['categoryLabel']} · ${c.l.wordChainProgress(wordChain['currentNumber'] as int, wordChain['totalCount'] as int, wordChain['remainingCount'] as int)}',
                      ),
                    ),
                  if (options != null)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < options.length; i++)
                          ChoiceChip(
                            label: Text(options[i] as String),
                            selected: hasAnswer
                                ? (a['answerIndex'] ?? a['oddIndex']) == i
                                : room.snapshot['engagement']?['myGuess'] == i,
                            onSelected:
                                enabled &&
                                    !hasAnswer &&
                                    (type != 'TWO_TRUTHS' ||
                                        a['authorId'] != me)
                                ? (_) => voice.perform(
                                    (id) => api.guess(id, a['id'] as String, i),
                                  )
                                : null,
                          ),
                      ],
                    ),
                  if (a['answerText'] is String)
                    Text(a['answerText'] as String),
                  for (final line in a['storyLines'] as List? ?? [])
                    Text('${line['author']} · ${line['text']}'),
                  if (storyTurn || canGuess)
                    TextField(
                      controller: text,
                      onChanged: (_) => setState(() {}),
                      maxLength: storyTurn ? 300 : 120,
                      decoration: InputDecoration(
                        labelText: storyTurn ? c.l.storyLine : c.l.yourGuess,
                        suffixIcon: IconButton(
                          tooltip: c.l.send,
                          icon: const Icon(Icons.send),
                          onPressed: !enabled || text.text.trim().isEmpty
                              ? null
                              : () async {
                                  final value = text.text.trim();
                                  final ok = await voice.perform(
                                    (id) => storyTurn
                                        ? api.storyLine(id, value)
                                        : api.wordGuess(id, value),
                                  );
                                  if (ok &&
                                      mounted &&
                                      text.text.trim() == value) {
                                    setState(text.clear);
                                  }
                                },
                        ),
                      ),
                    ),
                  if ((type == 'HOT_SEAT' || type == 'FINISH_SENTENCE') &&
                      (room.canManage || turn))
                    TextButton(
                      onPressed: enabled
                          ? () => voice.perform(
                              (id) => api.nextTurn(id, a['id'] as String),
                            )
                          : null,
                      child: Text(c.l.nextTurn),
                    ),
                  if (type == 'WORD_CHALLENGE' &&
                      room.canManage &&
                      a['canRevealWordHint'] == true)
                    TextButton(
                      onPressed: enabled
                          ? () => voice.perform(
                              (id) => api.hint(id, a['id'] as String),
                            )
                          : null,
                      child: Text(c.l.wordHint),
                    ),
                  if (wordChain != null &&
                      room.canManage &&
                      (wordChain['remainingCount'] as int) > 0)
                    Wrap(
                      spacing: 8,
                      children: [
                        if (hasAnswer)
                          TextButton(
                            onPressed: enabled
                                ? () => voice.perform(
                                    (id) => api.advanceWordChain(
                                      id,
                                      a['id'] as String,
                                    ),
                                  )
                                : null,
                            child: Text(c.l.nextWordInChain),
                          ),
                        TextButton(
                          onPressed: enabled
                              ? () => stopWordChain(
                                  c,
                                  voice,
                                  api,
                                  a['id'] as String,
                                )
                              : null,
                          child: Text(c.l.stopWordChain),
                        ),
                      ],
                    ),
                  if (type != 'QUIZ_ROUND' &&
                      (type == 'TWO_TRUTHS' || type == 'WORD_CHALLENGE') &&
                      !hasAnswer &&
                      (room.canManage || a['authorId'] == me))
                    TextButton(
                      onPressed: enabled
                          ? () => voice.perform(
                              (id) => api.reveal(id, a['id'] as String),
                            )
                          : null,
                      child: Text(c.l.revealAnswer),
                    ),
                  if (room.canManage)
                    TextButton(
                      onPressed: enabled
                          ? () => voice.perform(api.clearActivity)
                          : null,
                      child: Text(c.l.endActivity),
                    ),
                ],
              ),
            ),
          ),
        if (poll?['status'] == 'OPEN' && room.canManage)
          TextButton(
            onPressed: enabled
                ? () => voice.perform(
                    (id) => api.closeCurrentPoll(id, poll!['id'] as String),
                  )
                : null,
            child: Text(c.l.closePoll),
          ),
        if (modes.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              icon: const Icon(Icons.interests_outlined),
              label: Text(c.l.startActivity),
              onPressed: enabled
                  ? () => showModalBottomSheet<void>(
                      context: c,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => ActivityEditor(voice, modes),
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
