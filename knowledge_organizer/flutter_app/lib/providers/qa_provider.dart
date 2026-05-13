import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/qa_message.dart';
import '../services/api_service.dart';

class QaState {
  final List<QaMessage> messages;
  final bool isStreaming;
  final String? error;

  const QaState({
    this.messages = const [],
    this.isStreaming = false,
    this.error,
  });

  QaState copyWith({
    List<QaMessage>? messages,
    bool? isStreaming,
    String? error,
  }) {
    return QaState(
      messages: messages ?? this.messages,
      isStreaming: isStreaming ?? this.isStreaming,
      error: error ?? this.error,
    );
  }
}

class QaNotifier extends StateNotifier<QaState> {
  final ApiService _api;

  QaNotifier(this._api) : super(const QaState());

  void _addMessage(QaMessage msg) {
    state = state.copyWith(messages: [...state.messages, msg]);
  }

  void _updateLastMessage(String content) {
    final msgs = [...state.messages];
    if (msgs.isNotEmpty) {
      msgs[msgs.length - 1] =
          msgs.last.copyWith(content: content, isStreaming: true);
      state = state.copyWith(messages: msgs);
    }
  }

  void _finishLastMessage() {
    final msgs = [...state.messages];
    if (msgs.isNotEmpty) {
      msgs[msgs.length - 1] = msgs.last.copyWith(isStreaming: false);
      state = state.copyWith(messages: msgs);
    }
  }

  Future<void> ask(String question) async {
    final userMsg = QaMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: question,
      timestamp: DateTime.now(),
    );
    _addMessage(userMsg);

    final assistantMsg = QaMessage(
      id: '${DateTime.now().millisecondsSinceEpoch}_ai',
      role: 'assistant',
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
    );
    _addMessage(assistantMsg);
    state = state.copyWith(isStreaming: true, error: null);

    try {
      final stream = await _api.askQuestion(question);
      await for (final data in stream) {
        final json = jsonDecode(data) as Map<String, dynamic>;
        if (json['type'] == 'token') {
          _updateLastMessage(
              state.messages.last.content + (json['content'] as String));
        } else if (json['type'] == 'done') {
          _finishLastMessage();
        }
      }
      state = state.copyWith(isStreaming: false);
    } catch (e) {
      _finishLastMessage();
      state = state.copyWith(isStreaming: false, error: e.toString());
    }
  }

  void clearMessages() {
    state = const QaState();
  }
}

final qaProvider = StateNotifierProvider<QaNotifier, QaState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return QaNotifier(api);
});
