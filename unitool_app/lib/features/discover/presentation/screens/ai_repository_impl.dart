import 'package:dart_openai/dart_openai.dart';
import 'package:unitool_app/features/chat/repo/ai_repository.dart';
import 'package:unitool_app/core/constants/api_keys.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl() {
    OpenAI.apiKey = ApiKeys.groqApiKey;
    OpenAI.baseUrl = "https://api.groq.com/openai/v1";
  }

  final List<OpenAIChatCompletionChoiceMessageModel> _chatHistory = [
    OpenAIChatCompletionChoiceMessageModel(
      role: OpenAIChatMessageRole.system,
      content: [
        OpenAIChatCompletionChoiceMessageContentItemModel.text(
          'You are the official UniTool AI Assistant. '
          'UniTool is a marketplace for university students to rent or buy academic tools. '
          'Always be professional, concise, and helpful. '
          'Direct users to the "Discover" tab for browsing and "My Tools" for managing listings.',
        ),
      ],
    ),
  ];

  @override
  Future<String> getAiResponse(String message) async {
    try {
      _chatHistory.add(OpenAIChatCompletionChoiceMessageModel(
        role: OpenAIChatMessageRole.user,
        content: [OpenAIChatCompletionChoiceMessageContentItemModel.text(message)],
      ));

      final chatCompletion = await OpenAI.instance.chat.create(
        model: "llama-3.3-70b-versatile",
        messages: _chatHistory,
        temperature: 0.7,
      );

      final assistantMessage = chatCompletion.choices.first.message;
      final reply = assistantMessage.content?.first.text ?? 
                   'I encountered an issue processing that request.';
      
      // Add AI response to history for context
      _chatHistory.add(assistantMessage);
      
      return reply;
    } catch (e) {
      return "Connection error: Please check your API key or internet connection.";
    }
  }

  @override
  Stream<String> getStreamingResponse(String message) async* {
    yield "Streaming not implemented in this version";
  }

  @override
  List<String> getSuggestedPrompts() {
    return [
      "Find tools for my project",
      "How do I rent a tool?",
      "Show me available calculators",
    ];
  }

  @override
  List<String> getQuickActions() {
    return ["Browse Tools", "My Rentals", "Help"];
  }

  @override
  String getOnboardingMessage() {
    return "Hi! I'm here to help you find and rent academic tools. What are you looking for?";
  }
}
