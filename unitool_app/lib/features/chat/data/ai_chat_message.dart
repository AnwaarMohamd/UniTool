import 'package:equatable/equatable.dart';

enum MessageRole {
  user,
  assistant,
  system;

  String get displayName {
    switch (this) {
      case MessageRole.user:
        return 'user';
      case MessageRole.assistant:
        return 'assistant';
      case MessageRole.system:
        return 'system';
    }
  }
}

enum MessageAction {
  none,
  navigateToDiscover,
  navigateToShareHub,
  suggestRequestTitle,
  suggestRequestDescription,
  suggestCategory,
  suggestRequestType,
  createRequest,
  searchTools;

  String get displayName {
    switch (this) {
      case MessageAction.none:
        return 'none';
      case MessageAction.navigateToDiscover:
        return 'navigate_to_discover';
      case MessageAction.navigateToShareHub:
        return 'navigate_to_share_hub';
      case MessageAction.suggestRequestTitle:
        return 'suggest_request_title';
      case MessageAction.suggestRequestDescription:
        return 'suggest_request_description';
      case MessageAction.suggestCategory:
        return 'suggest_category';
      case MessageAction.suggestRequestType:
        return 'suggest_request_type';
      case MessageAction.createRequest:
        return 'create_request';
      case MessageAction.searchTools:
        return 'search_tools';
    }
  }
}

class AiChatMessage extends Equatable {
  final String id;
  final String text;
  final MessageRole role;
  final DateTime timestamp;
  final List<String>? suggestions;
  final MessageAction? action;
  final Map<String, dynamic>? actionData;
  final bool isStreaming;

  const AiChatMessage({
    required this.id,
    required this.text,
    required this.role,
    required this.timestamp,
    this.suggestions,
    this.action,
    this.actionData,
    this.isStreaming = false,
  });

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;

  AiChatMessage copyWith({
    String? id,
    String? text,
    MessageRole? role,
    DateTime? timestamp,
    List<String>? suggestions,
    MessageAction? action,
    Map<String, dynamic>? actionData,
    bool? isStreaming,
  }) {
    return AiChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      role: role ?? this.role,
      timestamp: timestamp ?? this.timestamp,
      suggestions: suggestions ?? this.suggestions,
      action: action ?? this.action,
      actionData: actionData ?? this.actionData,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }

  @override
  List<Object?> get props => [
        id,
        text,
        role,
        timestamp,
        suggestions ?? [],
        action ?? MessageAction.none,
        actionData ?? {},
        isStreaming,
      ];
}