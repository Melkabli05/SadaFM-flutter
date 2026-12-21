import 'package:flutter/services.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/live_room_dock.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/participant_stage.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_launcher.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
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
  bool commentsVisible = true;
  String? lastBurstEmoji;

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

  Future<void> _showPreviewGifPicker() async {
    const items = [
      ('🎉 Welcome!', 'celebration'),
      ('👏 Great point!', 'applause'),
      ('😂 So funny', 'laugh'),
      ('🔥 Love that', 'fire'),
      ('☕ Good vibes', 'coffee'),
      ('💡 Nice tip!', 'idea'),
    ];
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.md,
            0,
            Space.md,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.sm,
            children: [
              Text(context.l.gif, style: context.text.titleMedium),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final (label, _) in items)
                    ActionChip(
                      label: Text(label),
                      onPressed: () => Navigator.pop(sheetContext, label),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted &&
        picked != null &&
        ref.read(roomSessionProvider).room?.id == widget.id) {
      ref.read(roomSessionProvider.notifier).comment(picked);
    }
  }

  Future<void> _showRoomReactions() async {
    const emojis = ['👏', '❤️', '🔥', '😂', '😮', '🙌', '✨', '💡'];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.md,
            0,
            Space.md,
            Space.lg,
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final emoji in emojis)
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
                  ),
                  icon: Text(emoji, style: const TextStyle(fontSize: 24)),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(sheetContext);
                    setState(() => lastBurstEmoji = emoji);
                    Future<void>.delayed(const Duration(milliseconds: 1200), () {
                      if (mounted && lastBurstEmoji == emoji) {
                        setState(() => lastBurstEmoji = null);
                      }
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDiscardDraftIfNeeded() async {
    if (draft.text.trim().isEmpty) return true;
    return confirmAction(
      context,
      'You have an unsent comment. Discard it and leave?',
      action: 'Discard & leave',
      isDestructive: true,
    );
  }

  void _exitRoom() {
    ref.read(roomSessionProvider.notifier).leave();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/rooms');
    }
  }

  Future<void> _handleLeaveTap({
    required bool canHost,
    required bool onStage,
    required VoidCallback onLeaveStage,
  }) async {
    // Hosting: clearly label destructive room termination and confirm it.
    if (canHost) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.md,
              0,
              Space.md,
              Space.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                ListTile(
                  shape: SadaShapes.large,
                  leading: Icon(
                    Icons.call_end_outlined,
                    color: context.colors.error,
                  ),
                  title: Text(
                    'End room for everyone',
                    style: TextStyle(color: context.colors.error),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'end'),
                ),
                ListTile(
                  shape: SadaShapes.large,
                  leading: const Icon(Icons.close),
                  title: Text(context.l.cancel),
                  onTap: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          ),
        ),
      );
      if (choice != 'end' || !mounted) return;
      final confirmed = await confirmAction(
        context,
        'This will disconnect everyone in the room.',
        action: 'End room for everyone',
        isDestructive: true,
      );
      if (!confirmed || !mounted) return;
      if (!await _confirmDiscardDraftIfNeeded() || !mounted) return;
      if (ref.read(roomSessionProvider).room?.id == widget.id) _exitRoom();
      return;
    }

    // On stage (speaker): safer "Leave stage · Keep listening" first.
    if (onStage) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.md,
              0,
              Space.md,
              Space.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                ListTile(
                  shape: SadaShapes.large,
                  tileColor: context.colors.surfaceContainer,
                  leading: const Icon(Icons.arrow_downward),
                  title: const Text('Leave stage · Keep listening'),
                  onTap: () => Navigator.pop(sheetContext, 'stage'),
                ),
                ListTile(
                  shape: SadaShapes.large,
                  leading: const Icon(Icons.call_end_outlined),
                  title: const Text('Leave room'),
                  onTap: () => Navigator.pop(sheetContext, 'room'),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || ref.read(roomSessionProvider).room?.id != widget.id) {
        return;
      }
      if (choice == 'stage') {
        onLeaveStage();
      } else if (choice == 'room') {
        if (!await _confirmDiscardDraftIfNeeded() || !mounted) return;
        _exitRoom();
      }
      return;
    }

    // Listening: ask only if there is an unsent draft; otherwise leave directly.
    if (!await _confirmDiscardDraftIfNeeded() || !mounted) return;
    if (ref.read(roomSessionProvider).room?.id == widget.id) _exitRoom();
  }

  Widget _buildQuietLeaveButton(
    BuildContext context, {
    required bool canHost,
    required bool onStage,
    required VoidCallback onLeaveStage,
  }) => IconButton.filledTonal(
    key: const ValueKey('room-leave-dock-button'),
    tooltip: context.l.leave,
    onPressed: () => _handleLeaveTap(
      canHost: canHost,
      onStage: onStage,
      onLeaveStage: onLeaveStage,
    ),
    icon: const Icon(Icons.call_end_outlined, size: 22),
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      shape: const CircleBorder(),
      backgroundColor: context.colors.surfaceContainerHigh,
      foregroundColor: context.colors.onSurfaceVariant,
    ),
  );

  Widget _buildDiscussionHeader(
    BuildContext context, {
    required bool hasActivity,
  }) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            context.l.roomComments,
            style: context.text.titleMedium,
          ),
        ),
      ),
      if (hasActivity && commentsVisible)
        TextButton(
          onPressed: () => setState(() => commentsVisible = false),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Hide comments'),
        ),
    ],
  );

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
    final size = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final isWide = size.width >= 768;
    final isShortLandscape = size.width >= 576 && size.height <= 500;
    final canHost = room.owned || room.host == 'Jilali';
    final hasActivity = activity != null;
    final showCommentsInline = hasActivity && !commentsVisible;

    final stagePane = ListView(
      padding: const EdgeInsets.all(Space.md),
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
        ],
        ParticipantStage(room: room, session: session),
        if (hasActivity)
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
      ],
    );

    final commentsList = [
      if (room.seedComments.isEmpty && session.comments.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.sm),
          child: Text(
            context.l.noComments,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      for (final comment in room.seedComments)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: PersonAvatar(
            comment.author,
            radius: 16,
            imageUrl: demoAvatarFor(comment.author),
          ),
          title: Text(comment.author, style: context.text.labelLarge),
          subtitle: Text(comment.text, style: context.text.bodyMedium),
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
    ];

    final mobileDock = Material(
      color: context.colors.surface,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SadaBreakpoints.contentMaxWidth,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              Space.sm,
              Space.xs,
              Space.sm,
              keyboard ? Space.xs : Space.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.xs,
              children: [
                if (showCommentsInline)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => setState(() => commentsVisible = true),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text('Show comments'),
                    ),
                  ),
                LiveRoomDock(
                  fieldKey: ValueKey('preview-room-comment-${room.id}'),
                  controller: draft,
                  onChanged: controller.saveDraft,
                  onSend: send,
                  onStage: session.onStage,
                  muted: session.muted,
                  handRaised: session.handRaised,
                  onToggleMic: controller.toggleMic,
                  onToggleHand: controller.raiseHand,
                  showStartAction: true,
                  handOnly: true,
                  canOpenGames: true,
                  activityLive: hasActivity,
                  onOpenGames: chooseActivity,
                  onOpenReactions: _showRoomReactions,
                  onOpenGif: _showPreviewGifPicker,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Wide (tablet/desktop >= 768px): separate control rail + dedicated chat pane.
    if (isWide) {
      final ocean = SadaAccent.ocean.colors(context.colors);
      final isLive = session.onStage && !session.muted;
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
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Space.xs),
              child: _buildQuietLeaveButton(
                context,
                canHost: canHost,
                onStage: session.onStage,
                onLeaveStage: controller.leaveStage,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Expanded(child: stagePane),
                    Material(
                      color: ocean.container,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.md,
                          vertical: Space.sm,
                        ),
                        child: Row(
                          spacing: Space.sm,
                          children: [
                            FilledButton.icon(
                              onPressed: session.onStage
                                  ? controller.toggleMic
                                  : controller.raiseHand,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                backgroundColor: isLive
                                    ? ocean.ink
                                    : context.colors.surfaceContainerLowest,
                                foregroundColor: isLive
                                    ? context.colors.onPrimary
                                    : context.colors.onSurface,
                              ),
                              icon: Icon(
                                session.onStage
                                    ? (session.muted
                                          ? Icons.mic_off_outlined
                                          : Icons.mic)
                                    : (session.handRaised
                                          ? Icons.back_hand
                                          : Icons.back_hand_outlined),
                              ),
                              label: Text(
                                session.onStage
                                    ? (session.muted
                                          ? context.l.unmute
                                          : context.l.mute)
                                    : (session.handRaised
                                          ? context.l.cancelHand
                                          : context.l.raiseHand),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: chooseActivity,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              icon: const Icon(
                                Icons.sports_esports_outlined,
                              ),
                              label: Text(context.l.activities),
                            ),
                            OutlinedButton.icon(
                              onPressed: _showRoomReactions,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              icon: const Icon(
                                Icons.sentiment_satisfied_alt_outlined,
                              ),
                              label: Text(context.l.reactToRoom),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.md,
                        vertical: Space.xs,
                      ),
                      child: _buildDiscussionHeader(
                        context,
                        hasActivity: hasActivity,
                      ),
                    ),
                    Expanded(
                      child: commentsVisible || !hasActivity
                          ? ListView(
                              controller: commentsScroll,
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.md,
                              ),
                              children: commentsList,
                            )
                          : const SizedBox.shrink(),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(Space.sm),
                      child: RoomCommentInput(
                        fieldKey: ValueKey('preview-room-comment-${room.id}'),
                        controller: draft,
                        onChanged: controller.saveDraft,
                        onSend: send,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Short landscape (>= 576px wide & <= 500px high): stage & chat side by side.
    if (isShortLandscape) {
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
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Space.xs),
              child: _buildQuietLeaveButton(
                context,
                canHost: canHost,
                onStage: session.onStage,
                onLeaveStage: controller.leaveStage,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: stagePane),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.sm,
                            ),
                            child: _buildDiscussionHeader(
                              context,
                              hasActivity: hasActivity,
                            ),
                          ),
                          Expanded(
                            child: commentsVisible || !hasActivity
                                ? ListView(
                                    controller: commentsScroll,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: Space.sm,
                                    ),
                                    children: commentsList,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              mobileDock,
            ],
          ),
        ),
      );
    }

    // Mobile portrait (< 768px): full-width Ocean-toned capsule dock + Leave in room header.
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
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: Space.xs),
            child: _buildQuietLeaveButton(
              context,
              canHost: canHost,
              onStage: session.onStage,
              onLeaveStage: controller.leaveStage,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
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
                        if (hasActivity)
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
                      _buildDiscussionHeader(
                        context,
                        hasActivity: hasActivity,
                      ),
                      if (commentsVisible || !hasActivity) ...commentsList,
                    ],
                  ),
                ),
                mobileDock,
              ],
            ),
            if (lastBurstEmoji case final emoji?)
              Positioned(
                right: Space.lg,
                bottom: 88,
                child: IgnorePointer(
                  child: Text(emoji, style: const TextStyle(fontSize: 40)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
