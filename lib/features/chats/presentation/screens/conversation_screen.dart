import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDialogAction;
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_avatars.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/profile_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_greeting_welcome.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:flutter/services.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/message_bubble.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/message_composer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/active_room_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/chat_provider.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

bool _connectMessages(ChatMessage first, ChatMessage other) =>
    first.mine == other.mine &&
    !first.deleted &&
    !other.deleted &&
    first.roomShare == null &&
    other.roomShare == null &&
    first.createdAt != null &&
    other.createdAt != null &&
    first.createdAt!.millisecondsSinceEpoch ~/ 60000 ==
        other.createdAt!.millisecondsSinceEpoch ~/ 60000;

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({
    super.key,
    required this.id,
    this.initialDraft,
    this.greeting,
  });
  final String id;
  final String? initialDraft;
  final DmGreetingEntry? greeting;
  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final draft = TextEditingController();
  final _starterFocus = FocusNode(debugLabel: 'Demo greeting composer');
  late final bool _demoGreeting;

  final scroll = ScrollController();
  ChatMessage? replying;
  ChatMessage? editing;
  ChatMessage? correcting;
  bool showScrollToBottom = false;

  @override
  void initState() {
    super.initState();
    _demoGreeting =
        widget.greeting?.peerId == widget.id &&
        ref.read(chatProvider).messages[widget.id]?.isNotEmpty != true;
    final saved = ref.read(chatDraftProvider)[widget.id];
    final savedText = saved?.text ?? '';
    final prefill = widget.initialDraft?.trim() ?? '';
    draft.text = savedText.isNotEmpty ? savedText : prefill;
    if (draft.text.isNotEmpty) {
      draft.selection = TextSelection.collapsed(offset: draft.text.length);
    }
    replying = saved?.reply;
    draft.addListener(saveDraft);
    scroll.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(chatProvider.notifier).open(widget.id);
    });
  }

  void _handleScroll() {
    if (!scroll.hasClients) return;
    final far = scroll.offset > 180;
    if (far != showScrollToBottom) {
      setState(() => showScrollToBottom = far);
    }
  }

  void saveDraft() {
    if (editing != null || correcting != null) return;
    ref
        .read(chatDraftProvider.notifier)
        .save(widget.id, draft.text, reply: replying);
  }

  void setReply(ChatMessage? message) {
    setState(() {
      _restoreComposeDraft();
      replying = message;
    });
    saveDraft();
  }

  void startEdit(ChatMessage message) {
    saveDraft();
    setState(() {
      replying = null;
      correcting = null;
      editing = message;
      draft.text = message.text;
      draft.selection = TextSelection.collapsed(offset: draft.text.length);
    });
  }

  void startCorrect(ChatMessage message) {
    saveDraft();
    setState(() {
      replying = null;
      editing = null;
      correcting = message;
      draft.text = message.text;
      draft.selection = TextSelection.collapsed(offset: draft.text.length);
    });
  }

  // The text controller is also used for edit/correction mode. Restore the
  // ordinary compose draft while that mode still suppresses draft writes.
  void _restoreComposeDraft() {
    if (editing == null && correcting == null) return;
    final saved = ref.read(chatDraftProvider)[widget.id];
    final text = saved?.text ?? '';
    draft.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    replying = saved?.reply;
    editing = null;
    correcting = null;
  }

  void cancelMode() {
    setState(_restoreComposeDraft);
    saveDraft();
  }

  Future<void> _clearHistory() async {
    final approved = await confirmAction(
      context,
      context.l.dmClearHistoryConfirm,
      action: context.l.dmClearHistory,
      isDestructive: true,
    );
    if (!approved || !mounted) return;
    setState(() {
      _restoreComposeDraft();
      replying = null;
    });
    saveDraft();
    ref.read(chatProvider.notifier).clearChat(widget.id);
  }

  @override
  void dispose() {
    draft.removeListener(saveDraft);
    draft.dispose();
    _starterFocus.dispose();
    scroll.removeListener(_handleScroll);
    scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!scroll.hasClients) return;
    if (SadaMotion.shouldReduceMotion(context)) {
      scroll.jumpTo(scroll.position.minScrollExtent);
    } else {
      scroll.animateTo(
        scroll.position.minScrollExtent,
        duration: SadaMotion.duration(context, SadaMotion.standard),
        curve: SadaMotion.spatialCurve,
      );
    }
  }

  Future<void> _openOriginal(String replyId) async {
    final messages = ref.read(chatProvider).messages[widget.id] ?? [];
    final original = messages
        .where((message) => message.id == replyId)
        .firstOrNull;
    final content = original == null
        ? context.l.dmOriginalUnavailable
        : original.deleted
        ? context.l.dmDeleted
        : original.text;
    // The production app opens a separate authorized message window. The
    // preview likewise reveals the actual local original, including offscreen
    // messages, without fetching or disturbing the current draft/history.
    await showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) {
        final platform = Theme.of(dialogContext).platform;
        final apple =
            platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
        void close() => Navigator.of(dialogContext).pop();
        return AlertDialog.adaptive(
          title: Text(dialogContext.l.originalMessage),
          content: Text(content),
          scrollable: true,
          actions: [
            if (apple)
              CupertinoDialogAction(
                onPressed: close,
                child: Text(dialogContext.l.close),
              )
            else
              TextButton(onPressed: close, child: Text(dialogContext.l.close)),
          ],
        );
      },
    );
  }

  void send() {
    final text = draft.text.trim();
    if (text.isEmpty) return;
    final notifier = ref.read(chatProvider.notifier);

    if (editing case final target?) {
      if (notifier.edit(widget.id, target, text)) {
        cancelMode();
      }
      return;
    }
    if (correcting case final target?) {
      notifier.suggestCorrection(widget.id, target, text);
      cancelMode();
      return;
    }
    if (!notifier.send(
      widget.id,
      draft.text,
      reply: replying,
      demoRequest: _demoGreeting,
    )) {
      return;
    }
    setState(() => replying = null);
    draft.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollToBottom();
    });
  }

  void _useDemoStarter(String text) {
    if (!_demoGreeting ||
        ref.read(chatProvider).messages[widget.id]?.isNotEmpty == true ||
        draft.text.trim().isNotEmpty ||
        ref.read(blocksProvider).contains(widget.id)) {
      return;
    }
    draft.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
    _starterFocus.requestFocus();
  }

  Future<void> _showAttachSheet() async {
    HapticFeedback.selectionClick();
    const quickEmojis = ['😊', '👋', '🙌', '🔥', '👏', '❤️', '🎙️', '✨'];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.md,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: Space.xs,
                  children: [
                    for (final emoji in quickEmojis)
                      IconButton.filledTonal(
                        onPressed: () {
                          final pos = draft.selection.baseOffset;
                          final text = draft.text;
                          if (pos >= 0 && pos <= text.length) {
                            draft.text =
                                text.substring(0, pos) +
                                emoji +
                                text.substring(pos);
                            draft.selection = TextSelection.collapsed(
                              offset: pos + emoji.length,
                            );
                          } else {
                            draft.text = '$text$emoji';
                          }
                          Navigator.pop(sheetContext);
                        },
                        icon: Text(emoji, style: context.text.titleLarge),
                      ),
                  ],
                ),
              ),
              Text(
                context.l.dmRoomInvite,
                style: context.text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final room in demoRooms)
                ListTile(
                  shape: SadaShapes.large,
                  tileColor: context.colors.surfaceContainer,
                  leading: const Icon(Icons.spatial_audio_off),
                  title: Text(room.title),
                  subtitle: Text(
                    '${languageLabel(context, room.language)} · ${room.host}',
                  ),
                  trailing: const Icon(Icons.send_outlined),
                  onTap: () {
                    ref
                        .read(chatProvider.notifier)
                        .sendRoomShare(
                          widget.id,
                          ChatRoomShare(
                            roomId: room.id,
                            title: room.title,
                            language: room.language,
                            host: room.host,
                            participantCount: room.count,
                          ),
                        );
                    Navigator.pop(sheetContext);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _scrollToBottom();
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _joinSharedRoom(ChatRoomShare share) {
    final room = demoRooms.where((r) => r.id == share.roomId).firstOrNull;
    if (room == null) return;
    ref.read(roomSessionProvider.notifier).join(room);
    context.push('/room/${room.id}');
  }

  String _dayLabel(BuildContext context, DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    if (DateUtils.isSameDay(local, now)) return context.l.today;
    final yesterday = now.subtract(const Duration(days: 1));
    if (DateUtils.isSameDay(local, yesterday)) return 'Yesterday';
    return MaterialLocalizations.of(context).formatMediumDate(local);
  }

  @override
  Widget build(BuildContext context) {
    final p = demoPeople.where((p) => p.id == widget.id).firstOrNull;
    final s = ref.watch(chatProvider);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyContent(icon: Icons.chat, text: context.l.empty),
      );
    }
    final ms = s.messages[p.id] ?? [];
    final blocked = ref.watch(blocksProvider).contains(p.id);
    final canCompose =
        !blocked && !s.requests.contains(p.id) && !s.declined.contains(p.id);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final savedDemoRequest = s.demoOutgoingRequests.contains(p.id);
    final firstDemoRequest = _demoGreeting && !savedDemoRequest && ms.isEmpty;
    final viewerLearning = firstDemoRequest
        ? ref.watch(profileProvider.select((profile) => profile.learning.keys))
        : const <String>[];
    final publicLanguages = widget.greeting?.spokenLanguages
        .map(baseLanguageCode)
        .toSet();
    final practiceLanguage = viewerLearning
        .map(baseLanguageCode)
        .where(
          (code) => code.isNotEmpty && publicLanguages?.contains(code) == true,
        )
        .firstOrNull;
    final isMuted = s.muted.contains(p.id);
    final isRequest = s.requests.contains(p.id);
    final isArchived = s.archived.contains(p.id);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        titleSpacing: 0,
        backgroundColor: Color.alphaBlend(
          context.colors.surfaceContainerLow.withValues(alpha: 0.92),
          context.colors.surface,
        ),
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: context.colors.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        title: Row(
          children: [
            PersonAvatar(p.name, radius: 19, imageUrl: demoAvatarFor(p.name)),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.22,
                    ),
                  ),
                  if (isMuted)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(
                          Icons.notifications_off,
                          size: 13,
                          color: context.colors.onSurfaceVariant,
                        ),
                        Text(
                          'Muted',
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                            fontSize: 12.5,
                            height: 1.25,
                          ),
                        ),
                      ],
                    )
                  else if (isRequest)
                    Text(
                      'Message request',
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.25,
                      ),
                    )
                  else if (isArchived)
                    Text(
                      context.l.dmArchived,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.25,
                      ),
                    )
                  else
                    Text(
                      '@${p.id}',
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.25,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SadaContextMenu(
            icon: Icons.more_vert,
            items: [
              SadaMenuAction(
                icon: Icons.push_pin_outlined,
                label: s.pinned.contains(p.id)
                    ? context.l.dmUnpin
                    : context.l.dmPin,
                onPressed: () =>
                    ref.read(chatProvider.notifier).togglePin(p.id),
              ),
              SadaMenuAction(
                icon: s.muted.contains(p.id)
                    ? Icons.notifications_none
                    : Icons.notifications_off_outlined,
                label: s.muted.contains(p.id)
                    ? context.l.unmute
                    : context.l.mute,
                onPressed: () =>
                    ref.read(chatProvider.notifier).toggleMute(p.id),
              ),
              if (canCompose)
                SadaMenuAction(
                  icon: Icons.headphones_outlined,
                  label: context.l.dmRoomInvite,
                  onPressed: _showAttachSheet,
                ),
              if (ms.isNotEmpty)
                SadaMenuAction(
                  icon: Icons.delete_sweep_outlined,
                  label: context.l.dmClearHistory,
                  onPressed: _clearHistory,
                  destructive: true,
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!keyboard) const DemoNote(),
            Expanded(
              child: Stack(
                children: [
                  if (firstDemoRequest &&
                      canCompose &&
                      !keyboard &&
                      draft.text.trim().isEmpty)
                    DmGreetingWelcome(
                      name: p.name,
                      languageStarter: practiceLanguage == null
                          ? null
                          : context.l.dmGreetingLanguageStarter(
                              languageLabel(context, practiceLanguage),
                            ),
                      generalStarter: context.l.dmGreetingGeneralStarter,
                      onUseStarter: _useDemoStarter,
                    )
                  else if (ms.isEmpty)
                    if (firstDemoRequest)
                      const SizedBox.expand()
                    else
                      Center(child: Text(context.l.startChat))
                  else
                    ListView.builder(
                      controller: scroll,
                      reverse: true,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.all(Space.md),
                      itemCount: ms.length,
                      itemBuilder: (context, index) {
                        final position = ms.length - index - 1;
                        final message = ms[position];
                        final prev = position > 0 ? ms[position - 1] : null;
                        final showDateHeader =
                            message.createdAt != null &&
                            (prev?.createdAt == null ||
                                !DateUtils.isSameDay(
                                  prev!.createdAt!.toLocal(),
                                  message.createdAt!.toLocal(),
                                ));
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showDateHeader)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: Space.md,
                                ),
                                child: Text(
                                  _dayLabel(context, message.createdAt!),
                                  style: context.text.labelMedium?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.25,
                                  ),
                                ),
                              ),
                            MessageBubble(
                              key: ObjectKey(message),
                              m: message,
                              connectedBefore:
                                  !showDateHeader &&
                                  prev != null &&
                                  _connectMessages(message, prev),
                              connectedAfter:
                                  position + 1 < ms.length &&
                                  _connectMessages(message, ms[position + 1]),
                              onReply: canCompose
                                  ? () => setReply(message)
                                  : null,
                              onReact: canCompose
                                  ? (emoji) => ref
                                        .read(chatProvider.notifier)
                                        .react(p.id, message, emoji)
                                  : null,
                              onCorrect: canCompose
                                  ? () => startCorrect(message)
                                  : null,
                              onEdit: canCompose
                                  ? () => startEdit(message)
                                  : null,
                              onDelete: canCompose
                                  ? () => ref
                                        .read(chatProvider.notifier)
                                        .deleteMessage(p.id, message)
                                  : null,
                              onDeleteForMe: canCompose
                                  ? () => ref
                                        .read(chatProvider.notifier)
                                        .deleteMessage(p.id, message)
                                  : null,
                              onReport: canCompose
                                  ? () => ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              context.l.dmReportSent,
                                            ),
                                          ),
                                        )
                                  : null,
                              onJoinRoom: _joinSharedRoom,
                              onReplyTap: message.replyId == null
                                  ? null
                                  : () => _openOriginal(message.replyId!),
                              onAcceptCorrection: canCompose
                                  ? () => ref
                                        .read(chatProvider.notifier)
                                        .resolveCorrection(
                                          p.id,
                                          message,
                                          'accepted',
                                        )
                                  : null,
                              onDismissCorrection: canCompose
                                  ? () => ref
                                        .read(chatProvider.notifier)
                                        .resolveCorrection(
                                          p.id,
                                          message,
                                          'dismissed',
                                        )
                                  : null,
                            ),
                          ],
                        );
                      },
                    ),
                  if (showScrollToBottom)
                    PositionedDirectional(
                      end: Space.md,
                      bottom: Space.md,
                      child: FloatingActionButton.small(
                        tooltip: context.l.dmLaterMessages,
                        onPressed: _scrollToBottom,
                        child: const Icon(Icons.keyboard_arrow_down),
                      ),
                    ),
                ],
              ),
            ),
            if (blocked || s.declined.contains(p.id))
              Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Text(
                  blocked ? context.l.blockedChat : context.l.requestDeclined,
                ),
              )
            else if (s.requests.contains(p.id))
              Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  spacing: Space.sm,
                  children: [
                    Text(context.l.requestText),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              ref.read(chatProvider.notifier).decline(p.id);
                              context.canPop()
                                  ? context.pop()
                                  : context.go('/chats');
                            },
                            child: Text(context.l.decline),
                          ),
                        ),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: FilledButton(
                            onPressed: () =>
                                ref.read(chatProvider.notifier).accept(p.id),
                            child: Text(context.l.accept),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else if (firstDemoRequest || savedDemoRequest) ...[
              Material(
                color: context.colors.surface,
                child: Padding(
                  padding: const EdgeInsets.all(Space.sm),
                  child: ChatComposerInput(
                    controller: draft,
                    focusNode: _starterFocus,
                    hint: context.l.write,
                    maxLength: chatTextLimit,
                    requestStatus: DmOutgoingRequestStatus(
                      sent: savedDemoRequest,
                      demo: true,
                    ),
                    sendLabel: firstDemoRequest
                        ? context.l.demoSendRequest
                        : null,
                    onChanged: (_) => setState(() {}),
                    onSend: draft.text.trim().isEmpty ? null : send,
                  ),
                ),
              ),
            ] else
              MessageComposer(
                draft: draft,
                replying: replying,
                editing: editing,
                correcting: correcting,
                onCancelReply: () => setReply(null),
                onCancelMode: cancelMode,
                onAttach: _showAttachSheet,
                onSend: send,
              ),
            const ActiveRoomBar(includeBottomInset: false, compact: true),
          ],
        ),
      ),
    );
  }
}
