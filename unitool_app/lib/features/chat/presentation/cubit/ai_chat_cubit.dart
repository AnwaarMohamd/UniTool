import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unitool_app/features/chat/data/ai_chat_message.dart';
import 'package:unitool_app/features/chat/repo/ai_repository.dart';
import 'package:unitool_app/core/services/chat_database.dart';

class AiChatState extends Equatable {
  final List<AiChatMessage> messages;
  final bool isLoading;

  const AiChatState({this.messages = const [], this.isLoading = false});

  AiChatState copyWith({List<AiChatMessage>? messages, bool? isLoading}) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object> get props => [messages, isLoading];
}

class AiChatCubit extends Cubit<AiChatState> {
  final AiRepository _repository;

  AiChatCubit(this._repository) : super(const AiChatState());

  Future<void> loadMessages() async {
    final messages = await ChatDatabase.instance.getAllMessages();
    emit(state.copyWith(messages: messages));
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = AiChatMessage(text: text, isUser: true, timestamp: DateTime.now());
    final updatedWithUser = [...state.messages, userMsg];
    emit(state.copyWith(messages: updatedWithUser, isLoading: true));
    
    await ChatDatabase.instance.saveMessage(userMsg);

    // Simulated typing indicator delay: Ensure smooth UX
    await Future.delayed(const Duration(milliseconds: 800));

    final response = await _repository.getAiResponse(text);
    
    final aiMsg = AiChatMessage(text: response, isUser: false, timestamp: DateTime.now());
    await ChatDatabase.instance.saveMessage(aiMsg);

    emit(state.copyWith(
      messages: [...updatedWithUser, aiMsg],
      isLoading: false,
    ));
  }

  Future<void> clearChatHistory() async {
    await ChatDatabase.instance.clearHistory();
    emit(state.copyWith(messages: []));
  }
}