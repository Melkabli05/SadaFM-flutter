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
    final threeDaysAgo = now.subtract(const Duration(days: 3, hours: 4));
    final yesterday = now.subtract(const Duration(days: 1, hours: 2));
    final englishRoom = demoRooms.first;
    final frenchRoom = demoRooms.firstWhere(
      (r) => r.language == 'fr',
      orElse: () => demoRooms.first,
    );
    return ChatState(
      messages: {
        'chadia': [
          ChatMessage(
            'Bonjour Mohammed ! Nice meeting you in the evening room.',
            id: 'c0a',
            mine: false,
            createdAt: threeDaysAgo,
            reaction: '👋',
          ),
          ChatMessage(
            'Bonjour Chadia ! Thanks for inviting me on stage.',
            id: 'c0b',
            mine: true,
            createdAt: threeDaysAgo.add(const Duration(minutes: 3)),
            seen: true,
          ),
          ChatMessage(
            'You explained your favorite movie really well!',
            id: 'c0c',
            mine: false,
            createdAt: threeDaysAgo.add(const Duration(minutes: 7)),
            correctionOriginal: 'Since five years I am learning French.',
            correction: 'I have been learning French for five years.',
            correctionTip: 'Use "for" with a duration and present perfect.',
            correctionStatus: 'accepted',
          ),
          ChatMessage(
            'Oh that makes so much sense, merci !',
            id: 'c0d',
            mine: true,
            reply: 'I have been learning French for five years.',
            replyId: 'c0c',
            createdAt: threeDaysAgo.add(const Duration(minutes: 9)),
            seen: true,
            reaction: '🙌',
          ),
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
            'Slowly but surely — consistency beats perfection every time.',
            id: 'c2b',
            mine: false,
            reply: 'Me too! I am trying to be more fluent when I speak.',
            replyId: 'c2',
            createdAt: yesterday.add(const Duration(minutes: 6)),
            edited: true,
          ),
          ChatMessage(
            'Did you finish that French podcast I sent?',
            id: 'c2c',
            mine: false,
            createdAt: yesterday.add(const Duration(minutes: 15)),
          ),
          ChatMessage(
            'Yes! Halfway through episode 3 on my commute today.',
            id: 'c2d',
            mine: true,
            createdAt: yesterday.add(const Duration(minutes: 19)),
            seen: true,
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
            'Salaam! Loved your book recommendations earlier.',
            id: 'n0',
            mine: false,
            createdAt: yesterday.subtract(const Duration(hours: 1)),
            reaction: '📚',
          ),
          ChatMessage(
            'Wa alaikum assalam! Glad you liked them.',
            id: 'n0b',
            mine: true,
            createdAt: yesterday.subtract(const Duration(minutes: 54)),
            seen: true,
          ),
          ChatMessage(
            'Want to swap 15 minutes of Arabic and French this week?',
            id: 'n0c',
            mine: false,
            createdAt: yesterday.subtract(const Duration(minutes: 40)),
          ),
          ChatMessage(
            'Definitely! Maybe Tuesday or Thursday evening.',
            id: 'n0d',
            mine: true,
            reply: 'Want to swap 15 minutes of Arabic and French this week?',
            replyId: 'n0c',
            createdAt: yesterday.subtract(const Duration(minutes: 33)),
            seen: true,
            edited: true,
          ),
          ChatMessage(
            'Quick note on that French phrase you used earlier:',
            id: 'n0e',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 5)),
            correctionOriginal: 'Je suis très excité de visiter Lyon.',
            correction: 'J’ai très hâte de visiter Lyon.',
            correctionTip:
                '"Avoir hâte de" sounds more natural for travel excitement.',
          ),
          ChatMessage(
            'We are hosting a relaxed French chat tonight if you are free:',
            id: 'n0f',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 4)),
            roomShare: ChatRoomShare(
              roomId: frenchRoom.id,
              title: frenchRoom.title,
              language: frenchRoom.language,
              host: frenchRoom.host,
              participantCount: frenchRoom.count,
            ),
          ),
          ChatMessage(
            'That was a great conversation.',
            id: 'n1',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 3)),
          ),
        ],
        'adam': [
          ChatMessage(
            'Hey! I saw we are both learning French and love cinema.',
            id: 'a0',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 7)),
          ),
          ChatMessage(
            'Hello! Would you like to practise?',
            id: 'a1',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 6)),
          ),
          ChatMessage(
            'No rush at all — happy to start with voice notes or text!',
            id: 'a2',
            mine: false,
            createdAt: now.subtract(const Duration(hours: 5, minutes: 45)),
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
