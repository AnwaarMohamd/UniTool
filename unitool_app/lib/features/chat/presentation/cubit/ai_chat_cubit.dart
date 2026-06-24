import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import 'package:unitool_app/features/chat/data/ai_chat_message.dart';
import 'package:unitool_app/features/chat/repo/ai_repository.dart';
import 'package:unitool_app/core/services/chat_database.dart';

class AiChatState extends Equatable {
  final List<AiChatMessage> messages;
  final bool isLoading;
  final bool isStreaming;
  final String? streamingText;
  final List<String> suggestions;
  final List<String> quickActions;
  final bool showOnboarding;
  final String? errorMessage;

  const AiChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isStreaming = false,
    this.streamingText,
    this.suggestions = const [],
    this.quickActions = const [],
    this.showOnboarding = true,
    this.errorMessage,
  });

  AiChatState copyWith({
    List<AiChatMessage>? messages,
    bool? isLoading,
    bool? isStreaming,
    String? streamingText,
    List<String>? suggestions,
    List<String>? quickActions,
    bool? showOnboarding,
    String? errorMessage,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isStreaming: isStreaming ?? this.isStreaming,
      streamingText: streamingText ?? this.streamingText,
      suggestions: suggestions ?? this.suggestions,
      quickActions: quickActions ?? this.quickActions,
      showOnboarding: showOnboarding ?? this.showOnboarding,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [messages, isLoading, isStreaming, streamingText ?? '', suggestions, quickActions, showOnboarding, errorMessage];
}

class AiChatCubit extends Cubit<AiChatState> {
  final AiRepository _repository;

  AiChatCubit(this._repository) : super(const AiChatState()) {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final messages = await ChatDatabase.instance.getAllMessages();
      final suggestions = _repository.getSuggestedPrompts();
      final quickActions = _repository.getQuickActions();
      final onboardingMessage = _repository.getOnboardingMessage();
      
      final showOnboarding = messages.isEmpty;
      
      emit(state.copyWith(
        messages: messages,
        suggestions: suggestions,
        quickActions: quickActions,
        showOnboarding: showOnboarding,
      ));

      if (showOnboarding && onboardingMessage.isNotEmpty) {
        final welcomeMsg = AiChatMessage(
          id: const Uuid().v4(),
          text: onboardingMessage,
          role: MessageRole.assistant,
          timestamp: DateTime.now(),
          suggestions: suggestions.take(4).toList(),
        );
        emit(state.copyWith(
          messages: [welcomeMsg],
          showOnboarding: false,
        ));
        await ChatDatabase.instance.saveMessage(welcomeMsg);
      }
    } catch (e) {
      debugPrint('Initialization error: $e');
      emit(state.copyWith(
        showOnboarding: true,
        errorMessage: 'Failed to initialize chat',
      ));
    }
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    try {
      final userMsg = AiChatMessage(
        id: const Uuid().v4(),
        text: text,
        role: MessageRole.user,
        timestamp: DateTime.now(),
      );
      final updatedWithUser = [...state.messages, userMsg];
      emit(state.copyWith(messages: updatedWithUser, isLoading: true, isStreaming: false, errorMessage: null));
      
      await ChatDatabase.instance.saveMessage(userMsg);

      emit(state.copyWith(isStreaming: true, streamingText: ''));
      
      String fullResponse = '';
      await for (final chunk in _repository.getStreamingResponse(text)) {
        fullResponse = chunk;
        emit(state.copyWith(streamingText: fullResponse));
      }

      if (fullResponse.isEmpty) {
        throw Exception('Empty response from AI');
      }

      final (responseText, action, actionData) = _parseResponse(fullResponse);

      final aiMsg = AiChatMessage(
        id: const Uuid().v4(),
        text: responseText,
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
        action: action,
        actionData: actionData,
      );
      
      await ChatDatabase.instance.saveMessage(aiMsg);

      emit(state.copyWith(
        messages: [...updatedWithUser, aiMsg],
        isLoading: false,
        isStreaming: false,
        streamingText: null,
        errorMessage: null,
      ));

      if (action != MessageAction.none) {
        _handleAction(action, actionData);
      }
    } catch (e, stackTrace) {
      debugPrint('Error in sendMessage: $e');
      debugPrint('Stack trace: $stackTrace');
      
      final errorMsg = AiChatMessage(
        id: const Uuid().v4(),
        text: "I apologize, but I encountered an error. Please try again.",
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
      );
      
      try {
        await ChatDatabase.instance.saveMessage(errorMsg);
      } catch (dbError) {
        debugPrint('Failed to save error message: $dbError');
      }
      
      emit(state.copyWith(
        messages: [...state.messages, errorMsg],
        isLoading: false,
        isStreaming: false,
        streamingText: null,
        errorMessage: e.toString(),
      ));
    }
  }

  (String, MessageAction, Map<String, dynamic>?) _parseResponse(String response) {
    var cleanText = response ?? '';
    
    if (cleanText.isEmpty) {
      return ('', MessageAction.none, null);
    }
    
    final actionPatterns = {
      '[ACTION:NAVIGATE:DISCOVER]': MessageAction.navigateToDiscover,
      '[ACTION:NAVIGATE:SHARE_HUB]': MessageAction.navigateToShareHub,
      '[ACTION:SEARCH_TOOLS:': MessageAction.searchTools,
      '[ACTION:SUGGEST_TITLE:': MessageAction.suggestRequestTitle,
      '[ACTION:SUGGEST_DESCRIPTION:': MessageAction.suggestRequestDescription,
      '[ACTION:SUGGEST_CATEGORY:': MessageAction.suggestCategory,
      '[ACTION:SUGGEST_TYPE:': MessageAction.suggestRequestType,
    };

    MessageAction detectedAction = MessageAction.none;
    Map<String, dynamic>? actionData;

    for (final entry in actionPatterns.entries) {
      if (cleanText.contains(entry.key)) {
        detectedAction = entry.value;
        final markerStart = cleanText.indexOf(entry.key) + entry.key.length;
        final markerEnd = cleanText.indexOf(']', markerStart);
        if (markerEnd != -1 && markerEnd > markerStart) {
          try {
            final data = cleanText.substring(markerStart, markerEnd).trim();
            cleanText = cleanText.substring(markerEnd + 1).trim();
            if (data.isNotEmpty) {
              actionData = {'value': data};
            }
          } catch (e) {
            cleanText = cleanText.replaceFirst(entry.key, '').trim();
          }
        } else {
          final markerStartIndex = cleanText.indexOf(entry.key);
          if (markerStartIndex != -1) {
            cleanText = cleanText.substring(markerStartIndex + entry.key.length).trim();
          }
        }
        break;
      }
    }

    return (cleanText, detectedAction, actionData);
  }

  void _handleAction(MessageAction action, Map<String, dynamic>? actionData) {
    emit(state.copyWith(
      messages: state.messages.map((m) {
        if (m.action == action && m.timestamp == state.messages.last.timestamp) {
          return m.copyWith(actionData: actionData);
        }
        return m;
      }).toList(),
    ));
  }

  MessageAction _parseAction(String text) {
    return _parseResponse(text).$2;
  }

  Future<void> clearChatHistory() async {
    try {
      await ChatDatabase.instance.clearHistory();
      final suggestions = _repository.getSuggestedPrompts();
      final onboardingMessage = _repository.getOnboardingMessage();
      
      final welcomeMsg = AiChatMessage(
        id: const Uuid().v4(),
        text: onboardingMessage,
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
        suggestions: suggestions.take(4).toList(),
      );
      
      emit(state.copyWith(
        messages: [welcomeMsg],
        showOnboarding: true,
        errorMessage: null,
      ));
      await ChatDatabase.instance.saveMessage(welcomeMsg);
    } catch (e) {
      debugPrint('Error clearing chat: $e');
      emit(state.copyWith(errorMessage: 'Failed to clear chat'));
    }
  }

  void useSuggestion(String suggestion) {
    sendMessage(suggestion);
  }

  void useQuickAction(String action) {
    sendMessage(action);
  }
}