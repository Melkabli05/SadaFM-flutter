import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_thread_title.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_greeting_welcome.dart';

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/chat_composer_input.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart'
    show chatTextLimit;
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/chats/models/dm_models.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_audio_provider.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_voice_note.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/rooms/models/room_gif.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_availability_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_gif_picker.dart';
import 'package:sadafm_mobile/features/chats/presentation/providers/dm_providers.dart';
import 'package:sadafm_mobile/features/chats/presentation/widgets/dm_message_bubble.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';

bool _connectMessages(DmMessage first, DmMessage other) =>
    first.kind == 'TEXT' &&
    other.kind == 'TEXT' &&
    first.senderId == other.senderId &&
    !first.deleted &&
    !other.deleted &&
    !first.edited &&
    !other.edited &&
    first.createdAt.millisecondsSinceEpoch ~/ 60000 ==
        other.createdAt.millisecondsSinceEpoch ~/ 60000;

class LiveDmThreadScreen extends ConsumerStatefulWidget {
  const LiveDmThreadScreen(this.id, {super.key, this.greeting});
  final String id;
  final DmGreetingEntry? greeting;
  @override
  ConsumerState<LiveDmThreadScreen> createState() => _ThreadState();
}

class _ThreadState extends ConsumerState<LiveDmThreadScreen> {
  late final TextEditingController _text;
  final _composerFocus = FocusNode(debugLabel: 'Direct message composer');
  final _scroll = ScrollController();
  String? _priorityInvitation;

  DmDraft get _draft =>
      ref.read(dmDraftsProvider)[widget.id] ?? const DmDraft();
  void _store(DmDraft draft) =>
      ref.read(dmDraftsProvider.notifier).set(widget.id, draft);
  void _clear() {
    ref.read(dmDraftsProvider.notifier).clear(widget.id);
    _text.clear();
  }

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(
      text: _draft.kind == 'GIF' ? '' : _draft.text,
    );
    _scroll.addListener(_readVisible);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _text.dispose();
    _composerFocus.dispose();
    super.dispose();
  }

  void _useStarter(DmThread thread, String text) {
    if (thread.loading ||
        thread.busy ||
        thread.conversation?.canCompose != true ||
        thread.conversation?.peerId != widget.greeting?.peerId ||
        _draft.hasContent ||
        _draft.needsRetry ||
        _draft.replyTo != null ||
        _draft.kind != 'TEXT') {
      return;
    }
    _store(DmDraft(text: text));
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _composerFocus.requestFocus();
  }

  void _readVisible() {
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        (WidgetsBinding.instance.lifecycleState != null &&
            WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed) ||
        (_scroll.hasClients && _scroll.offset > 80)) {
      return;
    }
    final thread = ref.read(dmThreadProvider(widget.id));
    final me = ref.read(memberProfileProvider).asData?.value?.id;
    if (me == null) return;
    final latest = thread.messages.where((m) => m.senderId != me).firstOrNull;
    if (latest != null && thread.conversation != null) {
      unawaited(
        thread.markRead(
          latest.id,
          shareIfEligible:
              _scroll.hasClients &&
              _scroll.position.hasContentDimensions &&
              _scroll.position.extentBefore <= 1,
        ),
      );
    }
  }

  Future<void> _send(DmThread thread) async {
    if (thread.busy ||
        thread.conversation?.canCompose != true ||
        !_draft.hasContent) {
      return;
    }
    final draft = _draft.freeze();
    _store(draft);
    final sent = await thread.send(
      draft,
      onUploaded: (prepared) {
        if (mounted && _draft.clientMsgId == prepared.clientMsgId) {
          _store(prepared);
        }
      },
    );
    if (!mounted) return;
    if (sent) {
      _clear();
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
  }

  Future<void> _discard() async {
    final confirmed = await confirmAction(
      context,
      context.l.dmDiscard,
      description: context.l.dmDiscardHint,
      action: context.l.remove,
    );
    if (confirmed && mounted) _clear();
  }

  Future<void> _messageAction(
    DmThread thread,
    DmMessage message,
    DmMessageAction action,
  ) async {
    if (thread.busy) return;
    switch (action) {
      case DmMessageAction.reply:
        if (_draft.needsRetry || _draft.kind != 'TEXT') return;
        _store(
          DmDraft(
            text: _draft.text,
            replyTo: message.id,
            replyPreview: message.body ?? context.l.message,
          ),
        );
      case DmMessageAction.correct:
        if (_draft.hasContent || _draft.needsRetry) return;
        final corrected = await _textDialog(
          context.l.dmCorrection,
          initial: message.body ?? '',
          max: 300,
        );
        if (corrected == null || !mounted) return;
        _store(
          DmDraft(
            text: corrected,
            kind: 'CORRECTION',
            replyTo: message.id,
            replyPreview: message.body,
          ),
        );
        _text.text = corrected;
      case DmMessageAction.copy:
        await Clipboard.setData(ClipboardData(text: message.body ?? ''));
      case DmMessageAction.edit:
        final edited = await _textDialog(
          context.l.dmEdit,
          initial: message.body ?? '',
          max: 1000,
        );
        if (edited != null && mounted) await thread.edit(message, edited);
      case DmMessageAction.removeSelf:
      case DmMessageAction.removeEveryone:
        final everyone = action == DmMessageAction.removeEveryone;
        final confirmed = await confirmAction(
          context,
          everyone ? context.l.dmDeleteEveryone : context.l.dmDeleteForMe,
          action: context.l.remove,
          isDestructive: true,
        );
        if (confirmed && mounted) await thread.remove(message, everyone);
      case DmMessageAction.report:
        final reason = await _textDialog(context.l.dmReport, max: 64);
        if (reason != null &&
            mounted &&
            await thread.report(message, reason) &&
            mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(context.l.dmReportSent)));
        }
    }
  }

  Future<String?> _textDialog(
    String title, {
    String initial = '',
    required int max,
  }) async {
    final controller = TextEditingController(text: initial);
    try {
      return await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            maxLength: max,
            maxLines: 3,
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l.cancel),
            ),
            FilledButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isNotEmpty) Navigator.pop(context, text);
              },
              child: Text(context.l.save),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final thread = ref.watch(dmThreadProvider(widget.id));
    final draft = ref.watch(dmDraftsProvider)[widget.id] ?? const DmDraft();
    final member = ref.watch(memberProfileProvider).asData?.value;
    final me = member?.id ?? '';
    final voice = ref.watch(liveVoiceProvider);
    final configuration = ref.watch(configurationProvider);
    final gifKey = configuration.klipyApiKey;
    final imageOrigin = Uri.tryParse(configuration.userOrigin);
    final language = member?.nativeLanguage ?? 'en';
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final composerLines = keyboardVisible
        ? SadaLayout.stacksForLargeText(context, at: 16)
              ? 1
              : 2
        : 4;
    return ListenableBuilder(
      listenable: thread,
      builder: (context, _) {
        final chat = thread.conversation;
        // lastMessageAt is set even before a request has a message. Use
        // server history/summary, not conversation creation or a local draft.
        final hasHistory =
            thread.messages.isNotEmpty ||
            thread.nextCursor != null ||
            chat?.lastMessageKind != null ||
            chat?.preview != null;
        final outgoingRequest = chat?.pending == true && !chat!.incomingRequest;
        final firstRequest = outgoingRequest && !hasHistory;
        final greeting = widget.greeting;
        final peer = thread.peer;
        final isGreetingEntry =
            greeting != null &&
            chat?.canCompose == true &&
            chat!.peerId == greeting.peerId &&
            peer?.id == greeting.peerId &&
            !hasHistory;
        final showWelcome =
            !thread.loading &&
            !thread.busy &&
            isGreetingEntry &&
            !draft.hasContent &&
            !draft.needsRetry &&
            draft.replyTo == null &&
            MediaQuery.viewInsetsOf(context).bottom == 0;
        final spoken = showWelcome
            ? greeting.spokenLanguages.map(baseLanguageCode).toSet()
            : const <String>{};
        final practiceLanguage = member?.learning
            .map(baseLanguageCode)
            .where((code) => code.isNotEmpty && spoken.contains(code))
            .firstOrNull;
        final inviteScope = ModalRoute.of(context)?.isCurrent == false
            ? null
            : roomAvailabilityScope(
                thread.messages
                    .where((message) => !message.deleted)
                    .map((message) => message.invitation?.roomId)
                    .whereType<String>(),
                priority: _priorityInvitation,
              );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _readVisible();
          final pending = _draft.clientMsgId;
          // A matching server history record can acknowledge a lost HTTP response.
          if (pending != null &&
              thread.messages.any(
                (message) =>
                    message.senderId == me && message.clientMsgId == pending,
              )) {
            _clear();
          }
        });
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: ChatThreadTitle.toolbarHeight(context),
            titleSpacing: 0,
            title: ChatThreadTitle(
              name: thread.peer?.name ?? context.l.chats,
              avatar: thread.peer?.avatar,
              imageOrigin: imageOrigin,
              handle: thread.peer?.username,
              status: chat?.muted == true
                  ? context.l.muted
                  : chat?.pending == true
                  ? context.l.messageRequests
                  : chat?.archived == true
                  ? context.l.dmArchived
                  : null,
            ),
            actions: [
              if (chat?.active == true &&
                  !draft.hasContent &&
                  !draft.needsRetry)
                ListenableBuilder(
                  listenable: voice,
                  builder: (context, _) {
                    final roomId = voice.roomId;
                    if (roomId == null || !voice.connected || !voice.fresh) {
                      return const SizedBox.shrink();
                    }
                    return IconButton.filledTonal(
                      key: const ValueKey('dm-invite-room'),
                      tooltip: context.l.dmRoomInvite,
                      icon: const Icon(Icons.person_add_alt_1_outlined),
                      style: IconButton.styleFrom(
                        backgroundColor: context.colors.secondaryContainer,
                        foregroundColor: context.colors.onSecondaryContainer,
                      ),
                      onPressed: thread.busy
                          ? null
                          : () async {
                              final confirmed = await confirmAction(
                                context,
                                context.l.dmRoomInvite,
                                description: voice.joined?.room.title,
                                action: context.l.send,
                              );
                              if (confirmed &&
                                  mounted &&
                                  !_draft.hasContent &&
                                  !_draft.needsRetry &&
                                  !thread.busy &&
                                  thread.conversation?.active == true &&
                                  voice.roomId == roomId &&
                                  voice.connected &&
                                  voice.fresh) {
                                _store(
                                  DmDraft(
                                    inviteRoomId: roomId,
                                    kind: 'ROOM_INVITE',
                                  ),
                                );
                                await _send(thread);
                              }
                            },
                    );
                  },
                ),
              if (chat != null)
                SadaContextMenu(
                  icon: Icons.adaptive.more,
                  enabled: !thread.busy,
                  items: [
                    SadaMenuAction(
                      icon: Icons.person_outline,
                      label: context.l.profile,
                      onPressed: () => context.push(
                        '/people/${Uri.encodeComponent(chat.peerId)}',
                      ),
                    ),
                    SadaMenuAction(
                      icon: chat.muted
                          ? Icons.notifications_none
                          : Icons.notifications_off_outlined,
                      label: chat.muted
                          ? context.l.unmute
                          : context.l.dmMuteDay,
                      onPressed: () => thread.mute(
                        chat.muted
                            ? null
                            : DateTime.now().add(const Duration(days: 1)),
                      ),
                    ),
                    SadaMenuAction(
                      icon: chat.archived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      label: chat.archived
                          ? context.l.dmUnarchive
                          : context.l.dmArchive,
                      onPressed: () => thread.archive(!chat.archived),
                    ),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    if (thread.loading) const LinearProgressIndicator(),
                    if (thread.error case final error?)
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(Space.sm),
                                child: Text(requestMessage(context, error)),
                              ),
                            ),
                            TextButton(
                              onPressed: () => unawaited(thread.sync()),
                              child: Text(context.l.tryAgain),
                            ),
                          ],
                        ),
                      ),
                    if (chat == null && !thread.loading && thread.error == null)
                      Expanded(
                        child: Center(child: Text(context.l.dmUnavailable)),
                      )
                    else
                      Expanded(
                        child: showWelcome
                            ? DmGreetingWelcome(
                                name: peer!.name,
                                languageStarter: practiceLanguage == null
                                    ? null
                                    : context.l.dmGreetingLanguageStarter(
                                        languageLabel(
                                          context,
                                          practiceLanguage,
                                        ),
                                      ),
                                generalStarter:
                                    context.l.dmGreetingGeneralStarter,
                                onUseStarter: (text) =>
                                    _useStarter(thread, text),
                              )
                            : thread.messages.isEmpty && !thread.loading
                            ? (isGreetingEntry
                                  ? const SizedBox.expand()
                                  : Center(child: Text(context.l.startChat)))
                            : ListView.builder(
                                controller: _scroll,
                                reverse: true,
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: const EdgeInsets.all(Space.md),
                                itemCount:
                                    thread.messages.length +
                                    (thread.nextCursor == null ? 0 : 1),
                                itemBuilder: (context, index) {
                                  if (index == thread.messages.length) {
                                    return Center(
                                      child: TextButton(
                                        onPressed: thread.loadingOlder
                                            ? null
                                            : thread.older,
                                        child: Text(context.l.showMore),
                                      ),
                                    );
                                  }
                                  final message = thread.messages[index];
                                  final ownReaction = me.isEmpty
                                      ? null
                                      : message.reactions
                                            .where(
                                              (entry) => entry.userId == me,
                                            )
                                            .firstOrNull
                                            ?.emoji;
                                  return DmMessageBubble(
                                    key: ValueKey(message.id),
                                    message: message,
                                    invitationScope: inviteScope,
                                    onPrioritizeInvitation: (id) => setState(
                                      () => _priorityInvitation = id,
                                    ),
                                    own: message.senderId == me,
                                    seen:
                                        thread.peerSeenMessageId == message.id,
                                    connectedBefore:
                                        index + 1 < thread.messages.length &&
                                        _connectMessages(
                                          message,
                                          thread.messages[index + 1],
                                        ),
                                    connectedAfter:
                                        index > 0 &&
                                        _connectMessages(
                                          message,
                                          thread.messages[index - 1],
                                        ),
                                    active: chat?.active == true,
                                    allowSwipeReply:
                                        !thread.busy &&
                                        !draft.needsRetry &&
                                        draft.kind == 'TEXT',
                                    onReplyTap: message.reply == null
                                        ? null
                                        : () => context.push(
                                            '/chat/${Uri.encodeComponent(widget.id)}/message/${Uri.encodeComponent(message.reply!.messageId)}',
                                          ),
                                    selectedReaction: ownReaction,
                                    onReaction:
                                        chat?.active == true && me.isNotEmpty
                                        ? (emoji) {
                                            if (!thread.busy) {
                                              unawaited(
                                                thread.reaction(
                                                  message,
                                                  emoji == ownReaction
                                                      ? null
                                                      : emoji,
                                                ),
                                              );
                                            }
                                          }
                                        : null,
                                    onAction: (action) =>
                                        _messageAction(thread, message, action),
                                  );
                                },
                              ),
                      ),
                    if (thread.typing && chat?.active == true)
                      Padding(
                        padding: const EdgeInsets.all(Space.xs),
                        child: Text(context.l.dmTyping),
                      ),
                    if (chat?.pending == true && chat!.incomingRequest)
                      Padding(
                        padding: const EdgeInsets.all(Space.md),
                        child: Column(
                          children: [
                            Text(context.l.requestText),
                            Wrap(
                              spacing: Space.sm,
                              children: [
                                OutlinedButton(
                                  onPressed: thread.busy
                                      ? null
                                      : () => thread.decision(false),
                                  child: Text(context.l.decline),
                                ),
                                FilledButton(
                                  onPressed: thread.busy
                                      ? null
                                      : () => thread.decision(true),
                                  child: Text(context.l.accept),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    if (chat?.canCompose == true)
                      Material(
                        color: outgoingRequest
                            ? context.colors.surface
                            : context.colors.surfaceContainerLow,
                        child: Padding(
                          padding: const EdgeInsets.all(Space.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (draft.replyTo != null)
                                ChatReplyBanner(
                                  title: draft.kind == 'CORRECTION'
                                      ? context.l.dmCorrection
                                      : context.l.reply,
                                  correction: draft.kind == 'CORRECTION',
                                  preview:
                                      draft.replyPreview ?? context.l.message,
                                  onCancel: draft.needsRetry
                                      ? null
                                      : () => _store(DmDraft(text: draft.text)),
                                ),
                              if (draft.needsRetry && !thread.busy)
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(context.l.dmRetryUnconfirmed),
                                    ),
                                    TextButton(
                                      onPressed: _discard,
                                      child: Text(context.l.remove),
                                    ),
                                  ],
                                ),
                              ChatComposerInput(
                                attachment:
                                    chat?.active == true &&
                                        draft.kind == 'TEXT' &&
                                        !draft.hasContent &&
                                        !draft.needsRetry &&
                                        gifKey.trim().isNotEmpty &&
                                        me.isNotEmpty
                                    ? IconButton(
                                        tooltip: context.l.gif,
                                        icon: const Icon(
                                          Icons.gif_box_outlined,
                                        ),
                                        onPressed:
                                            thread.busy ||
                                                draft.hasContent ||
                                                draft.needsRetry
                                            ? null
                                            : () async {
                                                final gif =
                                                    await showModalBottomSheet<
                                                      RoomGif
                                                    >(
                                                      context: context,
                                                      useSafeArea: true,
                                                      isScrollControlled: true,
                                                      showDragHandle: true,
                                                      sheetAnimationStyle:
                                                          SadaMotion.controlSheet(
                                                            context,
                                                          ),
                                                      builder: (_) =>
                                                          RoomGifPicker(
                                                            apiKey: gifKey,
                                                            customerId: me,
                                                            language: language,
                                                          ),
                                                    );
                                                if (gif != null &&
                                                    mounted &&
                                                    !_draft.hasContent) {
                                                  _store(
                                                    DmDraft(
                                                      text: gif.url,
                                                      kind: 'GIF',
                                                      replyTo: _draft.replyTo,
                                                    ),
                                                  );
                                                  await _send(thread);
                                                }
                                              },
                                      )
                                    : null,
                                idleAction:
                                    chat?.active == true &&
                                        draft.kind == 'TEXT' &&
                                        !draft.hasContent &&
                                        !draft.needsRetry &&
                                        ref.watch(dmAudioSupportedProvider)
                                    ? ListenableBuilder(
                                        listenable: voice,
                                        builder: (context, _) => IconButton.filled(
                                          tooltip:
                                              voice.roomId != null || voice.busy
                                              ? context.l.dmVoiceRoomActive
                                              : context.l.dmVoiceNote,
                                          icon: const Icon(Icons.mic_none),
                                          onPressed:
                                              thread.busy ||
                                                  draft.hasContent ||
                                                  draft.needsRetry ||
                                                  voice.roomId != null ||
                                                  voice.busy
                                              ? null
                                              : () async {
                                                  final note =
                                                      await showModalBottomSheet<
                                                        DmVoiceNote
                                                      >(
                                                        context: context,
                                                        useSafeArea: true,
                                                        isScrollControlled:
                                                            true,
                                                        showDragHandle: true,
                                                        sheetAnimationStyle:
                                                            SadaMotion.controlSheet(
                                                              context,
                                                            ),
                                                        builder: (_) =>
                                                            const DmVoiceCaptureSheet(),
                                                      );
                                                  if (note == null ||
                                                      !mounted ||
                                                      _draft.hasContent ||
                                                      voice.roomId != null ||
                                                      voice.busy) {
                                                    return;
                                                  }
                                                  _store(
                                                    DmDraft(
                                                      kind: 'VOICE_NOTE',
                                                      voiceNote: note,
                                                      replyTo: _draft.replyTo,
                                                      replyPreview:
                                                          _draft.replyPreview,
                                                    ),
                                                  );
                                                  await _send(thread);
                                                },
                                        ),
                                      )
                                    : null,
                                controller: _text,
                                focusNode: _composerFocus,
                                requestStatus: outgoingRequest
                                    ? DmOutgoingRequestStatus(
                                        sent: !firstRequest,
                                      )
                                    : null,
                                sendLabel: firstRequest
                                    ? context.l.dmGreetingSendRequest
                                    : null,
                                enabled: !thread.busy && !draft.needsRetry,
                                maxLines: composerLines,
                                accent: draft.kind == 'CORRECTION'
                                    ? SadaAccent.lavender
                                    : SadaAccent.ocean,
                                maxLength: draft.kind == 'CORRECTION'
                                    ? 300
                                    : chatTextLimit,
                                hint: draft.kind == 'VOICE_NOTE'
                                    ? context.l.dmVoiceNote
                                    : draft.kind == 'GIF'
                                    ? context.l.gif
                                    : draft.inviteRoomId != null
                                    ? context.l.dmRoomInvite
                                    : context.l.write,
                                onChanged: (value) {
                                  _store(
                                    DmDraft(
                                      text: value,
                                      replyTo: draft.replyTo,
                                      replyPreview: draft.replyPreview,
                                      kind: draft.kind,
                                    ),
                                  );
                                  if (value.trim().isNotEmpty) {
                                    thread.sendTyping();
                                  }
                                },
                                retry: draft.needsRetry && !thread.busy,
                                onSend: thread.busy || !draft.hasContent
                                    ? null
                                    : () => _send(thread),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (chat != null && !chat.pending)
                      Padding(
                        padding: const EdgeInsets.all(Space.md),
                        child: Text(context.l.dmUnavailable),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
