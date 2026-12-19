import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/people/data/demo_people.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/connections_provider.dart';
import 'package:sadafm_mobile/features/chats/models/message.dart';
import 'package:sadafm_mobile/features/chats/models/chat_state.dart';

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
  @override
  ChatState build() => const ChatState(
    messages: {
      'chadia': [ChatMessage('Salut ! On pratique demain ?', mine: false)],
      'negan': [ChatMessage('That was a great conversation.', mine: false)],
      'adam': [ChatMessage('Hello! Would you like to practise?', mine: false)],
    },
    unread: {'chadia', 'negan'},
    requests: {'adam'},
  );
  bool canSend(String id) =>
      demoPeople.any((p) => p.id == id) &&
      !ref.read(blocksProvider).contains(id) &&
      !state.requests.contains(id) &&
      !state.declined.contains(id);
  void open(String id) =>
      state = state.copyWith(unread: {...state.unread}..remove(id));
  bool send(String id, String text, {ChatMessage? reply}) {
    final value = text.trim();
    if (value.isEmpty ||
        value.characters.length > chatTextLimit ||
        !canSend(id)) {
      return false;
    }
    state = state.copyWith(
      messages: {
        ...state.messages,
        id: [
          ...?state.messages[id],
          ChatMessage(
            value,
            mine: true,
            reply: reply?.text,
            createdAt: DateTime.now(),
          ),
        ],
      },
    );
    return true;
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
        declined: {...state.declined, id},
      );
    }
  }

  void toggleMute(String id) => state = state.copyWith(
    muted: state.muted.contains(id)
        ? ({...state.muted}..remove(id))
        : {...state.muted, id},
  );
}
