import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/chat_repository.dart';

class ChatState extends Equatable {
  final List<Map<String, dynamic>> chats;
  final String? activeChatId;
  final List<Map<String, dynamic>> messages;
  final bool loading;
  final bool sending;
  final String error;
  final String mode;

  const ChatState({
    this.chats = const [],
    this.activeChatId,
    this.messages = const [],
    this.loading = false,
    this.sending = false,
    this.error = '',
    this.mode = 'default',
  });

  ChatState copyWith({
    List<Map<String, dynamic>>? chats, String? activeChatId,
    List<Map<String, dynamic>>? messages, bool? loading, bool? sending,
    String? error, String? mode,
  }) => ChatState(
    chats: chats ?? this.chats,
    activeChatId: activeChatId ?? this.activeChatId,
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    sending: sending ?? this.sending,
    error: error ?? this.error,
    mode: mode ?? this.mode,
  );

  @override
  List<Object?> get props => [chats, activeChatId, messages, loading, sending, error, mode];
}

class ChatCubit extends Cubit<ChatState> {
  final ChatRepository repository;
  ChatCubit(this.repository) : super(const ChatState());

  Future<void> loadChats() async {
    emit(state.copyWith(loading: true, error: ''));
    try {
      emit(state.copyWith(chats: await repository.getChats(), loading: false));
    } catch (_) {
      emit(state.copyWith(loading: false, error: 'Не удалось загрузить историю. Проверьте Backend.'));
    }
  }

  Future<void> newChat() async {
    try {
      final chat = await repository.createChat();
      emit(state.copyWith(activeChatId: chat['id'] as String, messages: [], error: ''));
      await loadChats();
    } catch (_) {
      emit(state.copyWith(error: 'Не удалось создать чат.'));
    }
  }

  Future<void> openChat(String id) async {
    emit(state.copyWith(loading: true, error: ''));
    try {
      final messages = await repository.getMessages(id);
      emit(state.copyWith(activeChatId: id, messages: messages, loading: false));
    } catch (_) {
      emit(state.copyWith(loading: false, error: 'Не удалось открыть чат.'));
    }
  }

  void setMode(String value) => emit(state.copyWith(mode: value));

  Future<void> send(String text) async {
    final prompt = text.trim();
    if (prompt.isEmpty || state.sending) return;
    var chatId = state.activeChatId;
    if (chatId == null) {
      final chat = await repository.createChat();
      chatId = chat['id'] as String;
    }
    final current = [...state.messages, {'role': 'user', 'content': prompt}, {'role': 'assistant', 'content': ''}];
    emit(state.copyWith(activeChatId: chatId, messages: current, sending: true, error: ''));
    try {
      var answer = '';
      await for (final part in repository.sendMessage(chatId, prompt, state.mode)) {
        answer += part;
        final updated = [...state.messages];
        updated[updated.length - 1] = {'role': 'assistant', 'content': answer};
        emit(state.copyWith(messages: updated, sending: true));
      }
      await openChat(chatId);
      emit(state.copyWith(sending: false));
      await loadChats();
    } catch (e) {
      emit(state.copyWith(sending: false, error: e.toString().replaceFirst('Exception: ', '')));
    }
  }
}
