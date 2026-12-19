import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_launcher.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  final draft = TextEditingController();
  @override
  void initState() {
    super.initState();
    final session = ref.read(roomSessionProvider);
    if (session.room?.id == widget.id) draft.text = session.draft;
  }

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  void send() {
    if (ref.read(roomSessionProvider.notifier).comment(draft.text)) {
      draft.clear();
    }
  }

  Future<void> chooseActivity() async {
    final selected = await showActivityLauncher(
      context,
      language: ref.read(roomSessionProvider).room?.language,
    );
    if (mounted &&
        selected != null &&
        ref.read(roomSessionProvider).room?.id == widget.id) {
      ref.read(roomSessionProvider.notifier).preview(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(roomSessionProvider);
    final room = session.room;
    final activity = session.activity;
    final activityLabel = switch (activity) {
      DemoActivity.quiz => context.l.quiz,
      DemoActivity.wordClue => context.l.wordClue,
      DemoActivity.hotSeat => context.l.hotSeat,
      DemoActivity.twoTruths => context.l.twoTruths,
      DemoActivity.storyChain => context.l.storyChain,
      DemoActivity.poll => context.l.poll,
      null => '',
    };
    if (room == null || room.id != widget.id) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyContent(
          icon: Icons.headphones,
          text: context.l.roomUnavailable,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: context.l.minimize,
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/rooms'),
        ),
        title: Text(room.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (!room.owned && room.host != 'Jilali' && session.onStage)
            IconButton(
              tooltip: context.l.leaveStage,
              onPressed: ref.read(roomSessionProvider.notifier).leaveStage,
              icon: const Icon(Icons.arrow_downward),
            ),
          IconButton(
            tooltip: context.l.leave,
            icon: const Icon(Icons.logout),
            onPressed: () async {
              if (await confirmAction(
                    context,
                    context.l.leaveConfirm,
                    action: context.l.leave,
                  ) &&
                  context.mounted) {
                ref.read(roomSessionProvider.notifier).leave();
                context.go('/rooms');
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageBody(
                children: [
                  const DemoNote(),
                  if (room.nativeLanguage case final spoken?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${languageLabel(context, room.language)} · ${languageLabel(context, spoken)}',
                        style: context.text.bodyMedium,
                      ),
                    ),
                  if (room.topic case final topic?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(topic),
                    ),
                  ParticipantStage(room: room, session: session),
                  if (activity != null)
                    Card.filled(
                      child: ListTile(
                        leading: const Icon(Icons.games_outlined),
                        title: Text(activityLabel),
                        subtitle: Text(context.l.activityDemo),
                        trailing: room.owned || room.host == 'Jilali'
                            ? IconButton(
                                tooltip: context.l.endPreview,
                                onPressed: ref
                                    .read(roomSessionProvider.notifier)
                                    .endPreview,
                                icon: const Icon(Icons.close),
                              )
                            : null,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(context.l.roomComments, style: context.text.titleLarge),
                  if (session.comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(context.l.noComments),
                    ),
                  for (final c in session.comments)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const PersonAvatar('J', radius: 16),
                      title: Text(c),
                    ),
                ],
              ),
            ),
            Material(
              color: context.colors.surface,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: draft,
                            onChanged: ref
                                .read(roomSessionProvider.notifier)
                                .saveDraft,
                            minLines: 1,
                            maxLines: 3,
                            maxLength: 500,
                            decoration: InputDecoration(
                              hintText: context.l.write,
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: draft,
                          builder: (c, v, _) => IconButton.filled(
                            tooltip: c.l.send,
                            onPressed: v.text.trim().isEmpty ? null : send,
                            icon: const Icon(Icons.send),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: session.muted
                                  ? context.colors.primaryContainer
                                  : context.colors.primary,
                              foregroundColor: session.muted
                                  ? context.colors.onPrimaryContainer
                                  : context.colors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  session.muted ? 16 : 32,
                                ),
                              ),
                              minimumSize: const Size(48, 56),
                            ),
                            onPressed: session.onStage
                                ? ref
                                      .read(roomSessionProvider.notifier)
                                      .toggleMic
                                : ref
                                      .read(roomSessionProvider.notifier)
                                      .raiseHand,
                            icon: Icon(
                              !session.onStage
                                  ? Icons.pan_tool_outlined
                                  : session.muted
                                  ? Icons.mic_off
                                  : Icons.mic,
                            ),
                            label: Text(
                              !session.onStage
                                  ? (session.handRaised
                                        ? context.l.cancelHand
                                        : context.l.raiseHand)
                                  : session.muted
                                  ? context.l.micOff
                                  : context.l.micOn,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (room.owned || room.host == 'Jilali')
                          Expanded(
                            child: FilledButton.tonalIcon(
                              style: context.tonalActionStyle,
                              onPressed: chooseActivity,
                              icon: const Icon(Icons.games_outlined),
                              label: Text(context.l.activities),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
