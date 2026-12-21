import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/models/chat_state.dart';
import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';

typedef PreviewChatDraft = ({String text, ChatMessage? reply});

final chatDraftProvider =
    NotifierProvider<ChatDraftController, Map<String, PreviewChatDraft>>(
      ChatDraftController.new,
    );

class ChatDraftController extends Notifier<Map<String, PreviewChatDraft>> {
  @override
  Map<String, PreviewChatDraft> build() => const {};

  void save(String id, String value, {ChatMessage? reply}) {
    if (value.isEmpty && reply == null) {
      if (state.containsKey(id)) state = {...state}..remove(id);
      return;
    }
    final draft = (text: value, reply: reply);
    if (state[id] != draft) state = {...state, id: draft};
  }
}

final chatProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

class ChatController extends Notifier<ChatState> {
  int _nextId = 100;

  @override
  ChatState build() {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1, hours: 2));
    final englishRoom = demoRooms.first;
    return ChatState(
      messages: {
        'chadia': [
          ChatMessage(
            'Hey Mohammed! Really enjoyed the discussion yesterday.',
            id: 'c1',
            mine: false,
            createdAt: yesterday,
          ),
          ChatMessage(
            'Me too! I am trying to be more fluent when I speak.',
            id: 'c2',
            mine: true,
            createdAt: yesterday.add(const Duration(minutes: 4)),
            seen: true,
            reaction: '❤️',
          ),
          ChatMessage(
            'You sounded super natural! Small tip on that adjective:',
            id: 'c3',
            mine: false,
            createdAt: now.subtract(const Duration(minutes: 28)),
            correctionOriginal: 'I am very interesting in cinema.',
            correction: 'I am very interested in cinema.',
            correctionTip: 'Use -ed for how you feel, -ing for what causes it.',
          ),
          ChatMessage(
            'Join our live room if you want to practise!',
            id: 'c4',
            mine: false,
            createdAt: now.subtract(const Duration(minutes: 14)),
            roomShare: ChatRoomShare(
              roomId: englishRoom.id,
              title: englishRoom.title,
              language: englishRoom.language,
              host: englishRoom.host,
              participantCount: englishRoom.count,
            ),
          ),
          ChatMessage(
            'Salut ! On pratique demain ?',
            id: 'c5',
            mine: false,
            createdAt: now.subtract(const Duration(minutes: 5)),
          ),
        ],
        'negan': [
          ChatMessage(
            'That was a great conversation.',
            id: 'n1',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 3)),
          ),
        ],
        'adam': [
          ChatMessage(
            'Hello! Would you like to practise?',
            id: 'a1',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 6)),
          ),
        ],
      },
      unread: {'chadia', 'negan'},
      requests: {'adam'},
      pinned: {'chadia'},
    );
  }

  String _genId() => 'm${++_nextId}';

  bool canSend(String id) =>
      demoPeople.any((p) => p.id == id) &&
      !ref.read(blocksProvider).contains(id) &&
      !state.requests.contains(id) &&
      !state.declined.contains(id);

  void open(String id) =>
      state = state.copyWith(unread: {...state.unread}..remove(id));

  bool send(
    String id,
    String text, {
    ChatMessage? reply,
    bool demoRequest = false,
  }) {
    final value = text.trim();
    if (value.isEmpty ||
        value.characters.length > chatTextLimit ||
        !canSend(id)) {
      return false;
    }
    state = state.copyWith(
      archived: {...state.archived}..remove(id),
      demoOutgoingRequests:
          demoRequest && state.messages[id]?.isNotEmpty != true
          ? {...state.demoOutgoingRequests, id}
          : state.demoOutgoingRequests,
      messages: {
        ...state.messages,
        id: [
          ...?state.messages[id],
          ChatMessage(
            value,
            id: _genId(),
            mine: true,
            reply: reply?.text,
            replyId: reply?.id,
            createdAt: DateTime.now(),
            seen: false,
          ),
        ],
      },
    );
    return true;
  }

  bool sendRoomShare(String id, ChatRoomShare share) {
    if (!canSend(id)) return false;
    state = state.copyWith(
      archived: {...state.archived}..remove(id),
      messages: {
        ...state.messages,
        id: [
          ...?state.messages[id],
          ChatMessage(
            share.title,
            id: _genId(),
            mine: true,
            createdAt: DateTime.now(),
            roomShare: share,
          ),
        ],
      },
    );
    return true;
  }

  void react(String chatId, ChatMessage target, String emoji) {
    final list = state.messages[chatId];
    if (list == null) return;
    final updated = [
      for (final m in list)
        if (identical(m, target) || (m.id != null && m.id == target.id))
          m.reaction == emoji
              ? m.copyWith(clearReaction: true)
              : m.copyWith(reaction: emoji)
        else
          m,
    ];
    state = state.copyWith(messages: {...state.messages, chatId: updated});
  }

  bool edit(String chatId, ChatMessage target, String newText) {
    final value = newText.trim();
    if (value.isEmpty ||
        value.characters.length > chatTextLimit ||
        !target.mine ||
        target.deleted) {
      return false;
    }
    final list = state.messages[chatId];
    if (list == null) return false;
    final updated = [
      for (final m in list)
        if (identical(m, target) || (m.id != null && m.id == target.id))
          m.copyWith(text: value, edited: true)
        else
          m,
    ];
    state = state.copyWith(messages: {...state.messages, chatId: updated});
    return true;
  }

  void suggestCorrection(
    String chatId,
    ChatMessage target,
    String correction, {
    String? tip,
  }) {
    final value = correction.trim();
    if (value.isEmpty || target.deleted) return;
    final list = state.messages[chatId];
    if (list == null) return;
    final updated = [
      for (final m in list)
        if (identical(m, target) || (m.id != null && m.id == target.id))
          m.copyWith(
            correctionOriginal: target.text,
            correction: value,
            correctionTip: tip,
            correctionStatus: 'pending',
          )
        else
          m,
    ];
    state = state.copyWith(messages: {...state.messages, chatId: updated});
  }

  void resolveCorrection(String chatId, ChatMessage target, String status) {
    final list = state.messages[chatId];
    if (list == null) return;
    final updated = [
      for (final m in list)
        if (identical(m, target) || (m.id != null && m.id == target.id))
          m.copyWith(correctionStatus: status)
        else
          m,
    ];
    state = state.copyWith(messages: {...state.messages, chatId: updated});
  }

  void deleteMessage(String chatId, ChatMessage target) {
    final list = state.messages[chatId];
    if (list == null) return;
    final updated = [
      for (final m in list)
        if (identical(m, target) || (m.id != null && m.id == target.id))
          m.copyWith(
            text: '',
            deleted: true,
            clearReaction: true,
            clearCorrection: true,
          )
        else
          m,
    ];
    state = state.copyWith(messages: {...state.messages, chatId: updated});
  }

  void clearChat(String chatId) {
    if (!state.messages.containsKey(chatId)) return;
    state = state.copyWith(
      messages: {...state.messages, chatId: const []},
      demoOutgoingRequests: {...state.demoOutgoingRequests}..remove(chatId),
      unread: {...state.unread}..remove(chatId),
    );
  }

  void accept(String id) {
    if (state.requests.contains(id) && !ref.read(blocksProvider).contains(id)) {
      state = state.copyWith(requests: {...state.requests}..remove(id));
    }
  }

  void decline(String id) {
    if (state.requests.contains(id)) {
      state = state.copyWith(
        messages: Map.of(state.messages)..remove(id),
        unread: {...state.unread}..remove(id),
        requests: {...state.requests}..remove(id),
        pinned: {...state.pinned}..remove(id),
        archived: {...state.archived}..remove(id),
        declined: {...state.declined, id},
      );
    }
  }

  void toggleMute(String id) => state = state.copyWith(
    muted: state.muted.contains(id)
        ? ({...state.muted}..remove(id))
        : {...state.muted, id},
  );

  void togglePin(String id) => state = state.copyWith(
    pinned: state.pinned.contains(id)
        ? ({...state.pinned}..remove(id))
        : {...state.pinned, id},
  );

  void toggleArchive(String id) => state = state.copyWith(
    archived: state.archived.contains(id)
        ? ({...state.archived}..remove(id))
        : {...state.archived, id},
    pinned: state.archived.contains(id)
        ? state.pinned
        : ({...state.pinned}..remove(id)),
  );
}
