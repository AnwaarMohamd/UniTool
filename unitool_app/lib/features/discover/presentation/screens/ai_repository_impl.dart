import 'package:dart_openai/dart_openai.dart';
import 'package:unitool_app/core/constants/api_keys.dart';
import 'package:unitool_app/features/chat/repo/ai_repository.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl() {
    if (ApiKeys.hasGroqApiKey) {
      OpenAI.apiKey = ApiKeys.groqApiKey;
      OpenAI.baseUrl = "https://api.groq.com/openai/v1";
    }
  }

  final List<OpenAIChatCompletionChoiceMessageModel> _chatHistory = [
    OpenAIChatCompletionChoiceMessageModel(
      role: OpenAIChatMessageRole.system,
      content: [
        OpenAIChatCompletionChoiceMessageContentItemModel.text(
          'You are the official UniTool AI Assistant. '
          'Help students with university life, studying, marketplace discovery, UniShare requests, and app navigation.\n\n'
          'When app data is provided, use it as your primary source. Do not invent marketplace items, prices, categories, owners, or availability. '
          'When no app data is provided, answer normally using your knowledge, but do not claim a specific item exists in UniTool. '
          'For marketplace searches, match exact names/categories first, then partial keywords, then closest alternatives. '
          'If no matching marketplace data is available, say: "I couldn\'t find matching items in the marketplace right now, but you can try similar keywords."\n\n'
          'Guide users to Discover/Marketplace for browsing, My Tools for selling/managing listings, Orders/Rentals for transactions, Messages for coordination, and UniShare for requests and offers. '
          'Keep answers friendly, smart, clear, and concise.',
        ),
      ],
    ),
  ];

  @override
  Future<String> getAiResponse(String message) async {
    if (!ApiKeys.hasGroqApiKey) {
      return "The AI assistant is not configured yet. Please add GROQ_API_KEY before using this feature.";
    }

    try {
      _chatHistory.add(
        OpenAIChatCompletionChoiceMessageModel(
          role: OpenAIChatMessageRole.user,
          content: [
            OpenAIChatCompletionChoiceMessageContentItemModel.text(message),
          ],
        ),
      );

      final chatCompletion = await OpenAI.instance.chat.create(
        model: "llama-3.3-70b-versatile",
        messages: _chatHistory,
        temperature: 0.7,
      );

      final assistantMessage = chatCompletion.choices.first.message;
      final reply =
          assistantMessage.content?.first.text ??
          'I encountered an issue processing that request.';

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
      "Where can I sell my tool?",
      "Help me write a UniShare request",
      "Create a study plan",
      "How do I use UniTool?",
    ];
  }

  @override
  List<String> getQuickActions() {
    return ["Find Tools", "Sell an Item", "UniShare Help", "Study Plan"];
  }

  @override
  String getOnboardingMessage() {
    return "Hi! I'm your UniTool AI assistant. I can help with marketplace tools, UniShare requests, studying, and app navigation.";
  }
}
