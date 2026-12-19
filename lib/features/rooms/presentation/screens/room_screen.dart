import 'package:sadafm_mobile/design_system/expressive_toolbar.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_participation_button.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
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
  final commentsScroll = ScrollController();
  @override
  void initState() {
    super.initState();
    final session = ref.read(roomSessionProvider);
    if (session.room?.id == widget.id) draft.text = session.draft;
  }

  @override
  void dispose() {
    draft.dispose();
    commentsScroll.dispose();
    super.dispose();
  }

  void send() {
    if (ref.read(roomSessionProvider.notifier).comment(draft.text)) {
      draft.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !commentsScroll.hasClients) return;
        final duration = SadaMotion.duration(context, SadaMotion.fast);
        final end = commentsScroll.position.maxScrollExtent;
        if (duration == Duration.zero) {
          commentsScroll.jumpTo(end);
        } else {
          commentsScroll.animateTo(
            end,
            duration: duration,
            curve: SadaMotion.effectsCurve,
          );
        }
      });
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

  Future<void> _leave() async {
    final confirmed = await confirmAction(
      context,
      context.l.leaveConfirm,
      action: context.l.leave,
      isDestructive: true,
    );
    if (!confirmed ||
        !mounted ||
        ref.read(roomSessionProvider).room?.id != widget.id) {
      return;
    }
    ref.read(roomSessionProvider.notifier).leave();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/rooms');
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
    final controller = ref.read(roomSessionProvider.notifier);
    final self = ref.watch(profileProvider).name;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final canHost = room.owned || room.host == 'Jilali';
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: RoomHeaderTitle.toolbarHeight(context),
        titleSpacing: Space.xs,
        leading: IconButton(
          tooltip: context.l.minimize,
          icon: const Icon(Icons.chevron_left),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/rooms'),
        ),
        title: RoomHeaderTitle(
          title: room.title,
          language: room.language,
          count: room.count,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageBody(
                topPadding: Space.sm,
                scrollController: commentsScroll,
                children: [
                  if (!keyboard) ...[
                    const DemoNote(),
                    Wrap(
                      spacing: Space.sm,
                      runSpacing: Space.xs,
                      children: [
                        if (room.nativeLanguage case final spoken?)
                          Text(
                            languageLabel(context, spoken),
                            style: context.text.labelMedium,
                          ),
                        if (room.topic case final topic?)
                          Text(topic, style: context.text.bodySmall),
                      ],
                    ),
                    const SizedBox(height: Space.sm),
                    ParticipantStage(room: room, session: session),
                    if (activity != null)
                      Card.filled(
                        margin: const EdgeInsets.only(top: Space.sm),
                        child: ListTile(
                          leading: const SadaAccentIcon(
                            icon: Icons.games_outlined,
                            accent: SadaAccent.lavender,
                          ),
                          title: Text(activityLabel),
                          subtitle: Text(context.l.activityDemo),
                          trailing: canHost
                              ? IconButton(
                                  tooltip: context.l.endPreview,
                                  onPressed: controller.endPreview,
                                  icon: const Icon(Icons.close),
                                )
                              : null,
                        ),
                      ),
                    const SizedBox(height: Space.md),
                  ],
                  Semantics(
                    header: true,
                    child: Text(
                      context.l.roomComments,
                      style: context.text.titleMedium,
                    ),
                  ),
                  if (session.comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.sm),
                      child: Text(
                        context.l.noComments,
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  for (final (index, comment) in session.comments.indexed)
                    Semantics(
                      liveRegion: index == session.comments.length - 1,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: PersonAvatar(self, radius: 16),
                        title: Text(self, style: context.text.labelLarge),
                        subtitle: Text(comment, style: context.text.bodyMedium),
                      ),
                    ),
                ],
              ),
            ),
            Material(
              color: context.colors.surfaceContainerLow,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: SadaBreakpoints.contentMaxWidth,
                  ),
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      Space.md,
                      Space.xs,
                      Space.md,
                      keyboard ? Space.xs : Space.sm,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RoomCommentInput(
                          fieldKey: ValueKey('preview-room-comment-${room.id}'),
                          controller: draft,
                          onChanged: controller.saveDraft,
                          onSend: send,
                        ),
                        SizedBox(height: keyboard ? Space.xs : Space.sm),
                        SadaExpressiveToolbar(
                          compact: keyboard,
                          key: const ValueKey('preview-room-toolbar'),
                          fillWidth: false,
                          primary: RoomParticipationButton(
                            label: session.onStage
                                ? (session.muted
                                      ? context.l.unmute
                                      : context.l.mute)
                                : (session.handRaised
                                      ? context.l.cancelHand
                                      : context.l.raiseHand),
                            icon: session.onStage
                                ? (session.muted
                                      ? Icons.mic_off_outlined
                                      : Icons.mic)
                                : (session.handRaised
                                      ? Icons.back_hand
                                      : Icons.back_hand_outlined),
                            toggled: session.onStage
                                ? !session.muted
                                : session.handRaised,
                            onPressed: session.onStage
                                ? controller.toggleMic
                                : controller.raiseHand,
                          ),
                          actions: [
                            if (!keyboard && canHost)
                              IconButton(
                                tooltip: context.l.activities,
                                icon: Icon(
                                  Icons.sports_esports_outlined,
                                  color: SadaAccent.lavender
                                      .colors(context.colors)
                                      .ink,
                                ),
                                onPressed: chooseActivity,
                              ),
                            if (!canHost && session.onStage)
                              IconButton(
                                tooltip: context.l.leaveStage,
                                icon: const Icon(Icons.arrow_downward),
                                onPressed: controller.leaveStage,
                              ),
                          ],
                          trailingAction: IconButton.filledTonal(
                            tooltip: context.l.leave,
                            icon: const Icon(Icons.call_end_outlined),
                            style: IconButton.styleFrom(
                              shape: SadaShapes.large,
                              backgroundColor:
                                  context.colors.surfaceContainerHigh,
                              foregroundColor: context.colors.onSurface,
                            ),
                            onPressed: _leave,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
