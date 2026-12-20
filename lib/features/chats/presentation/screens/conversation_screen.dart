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

bool _connectMessages(ChatMessage first, ChatMessage other) =>
    first.mine == other.mine &&
    first.createdAt != null &&
    other.createdAt != null &&
    first.createdAt!.millisecondsSinceEpoch ~/ 60000 ==
        other.createdAt!.millisecondsSinceEpoch ~/ 60000;

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final draft = TextEditingController();
  final scroll = ScrollController();
  ChatMessage? replying;
  @override
  void initState() {
    super.initState();
    final saved = ref.read(chatDraftProvider)[widget.id];
    draft.text = saved?.text ?? '';
    replying = saved?.reply;
    draft.addListener(saveDraft);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(chatProvider.notifier).open(widget.id);
    });
  }

  void saveDraft() => ref
      .read(chatDraftProvider.notifier)
      .save(widget.id, draft.text, reply: replying);

  void setReply(ChatMessage? message) {
    setState(() => replying = message);
    saveDraft();
  }

  @override
  void dispose() {
    draft.removeListener(saveDraft);
    draft.dispose();
    scroll.dispose();
    super.dispose();
  }

  void send() {
    if (draft.text.trim().isEmpty) return;
    if (!ref
        .read(chatProvider.notifier)
        .send(widget.id, draft.text, reply: replying)) {
      return;
    }
    setState(() => replying = null);
    draft.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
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
    });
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
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            PersonAvatar(p.name, radius: 19),
            const SizedBox(width: Space.sm),
            Expanded(child: Text(p.name, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          PopupMenuButton<bool>(
            tooltip: context.l.moreActions,
            onSelected: (_) => ref.read(chatProvider.notifier).toggleMute(p.id),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: true,
                child: Text(
                  s.muted.contains(p.id) ? context.l.unmute : context.l.mute,
                ),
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
              child: ms.isEmpty
                  ? Center(child: Text(context.l.startChat))
                  : ListView.builder(
                      controller: scroll,
                      reverse: true,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.all(Space.md),
                      itemCount: ms.length,
                      itemBuilder: (context, index) {
                        final position = ms.length - index - 1;
                        final message = ms[position];
                        return MessageBubble(
                          key: ObjectKey(message),
                          m: message,
                          connectedBefore:
                              position > 0 &&
                              _connectMessages(message, ms[position - 1]),
                          connectedAfter:
                              position + 1 < ms.length &&
                              _connectMessages(message, ms[position + 1]),
                          onReply:
                              !blocked &&
                                  !s.requests.contains(p.id) &&
                                  !s.declined.contains(p.id)
                              ? () => setReply(message)
                              : null,
                        );
                      },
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
            else
              MessageComposer(
                draft: draft,
                replying: replying,
                onCancelReply: () => setReply(null),
                onSend: send,
              ),
            const ActiveRoomBar(includeBottomInset: false, compact: true),
          ],
        ),
      ),
    );
  }
}
