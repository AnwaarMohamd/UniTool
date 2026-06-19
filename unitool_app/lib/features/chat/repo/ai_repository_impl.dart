import 'package:dart_openai/dart_openai.dart';
import 'package:unitool_app/features/chat/repo/ai_repository.dart';
import 'package:unitool_app/core/constants/api_keys.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl() {
    OpenAI.apiKey = ApiKeys.groqApiKey;
    OpenAI.baseUrl = "https://api.groq.com/openai";
  }

  final List<OpenAIChatCompletionChoiceMessageModel> _chatHistory = [
    OpenAIChatCompletionChoiceMessageModel(
      role: OpenAIChatMessageRole.system,
      content: [
        OpenAIChatCompletionChoiceMessageContentItemModel.text(
          'You are the official UniTool AI Assistant. '
          'UniTool is a marketplace for university students to rent or buy academic tools. '
          'Always be professional, concise, and helpful. '
          'Direct users to the "Discover" tab for browsing and "My Tools" for managing listings. '
          'If the user wants to see tools, end your message with [ACTION:DISCOVER] to show them a direct link.',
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
      return "Error: ${e.toString()}";
    }
  }
}