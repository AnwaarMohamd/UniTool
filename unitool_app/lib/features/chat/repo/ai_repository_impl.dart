import 'package:dart_openai/dart_openai.dart';
import 'package:unitool_app/core/constants/api_keys.dart';
import 'package:unitool_app/features/chat/repo/ai_repository.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl() {
    if (ApiKeys.hasGroqApiKey) {
      OpenAI.apiKey = ApiKeys.groqApiKey;
      OpenAI.baseUrl = "https://api.groq.com/openai";
    }
  }

  final List<OpenAIChatCompletionChoiceMessageModel> _chatHistory = [
    OpenAIChatCompletionChoiceMessageModel(
      role: OpenAIChatMessageRole.system,
      content: [
        OpenAIChatCompletionChoiceMessageContentItemModel.text(
          'You are the official UniTool AI Assistant inside a smart student platform. '
          'Help students with university life, studying, decisions, marketplace discovery, UniShare requests, and app navigation.\n\n'
          'DATA AWARENESS - CRITICAL:\n'
          '- The user or app may provide tools, items, categories, listings, or marketplace data in the conversation.\n'
          '- When app data is provided, use it as your primary source.\n'
          '- Do not invent marketplace items, tool names, listings, prices, owners, availability, or categories.\n'
          '- If no relevant app data is provided, answer normally using your knowledge, but do not claim a specific item exists in UniTool.\n'
          '- If the user asks for marketplace recommendations and no matching data is available, say: "I couldn\'t find matching items in the marketplace right now, but you can try similar keywords."\n\n'
          'SMART INTENT DETECTION:\n'
          '1. Tool search: examples like "I need a lab tool" or "suggest engineering tools" mean search/filter app tool data by category.\n'
          '2. Item search: examples like "laptop" or "microscope" mean search app data by item name.\n'
          '3. Mixed queries: examples like "cheap engineering laptop" mean combine category, keyword, price, and availability signals from app data.\n'
          '4. General student help: examples like "how do I study better?" mean give practical university advice.\n'
          '5. App navigation help: guide users to Marketplace/Discover, My Tools, Orders/Rentals, Messages, Profile, or UniShare when useful.\n\n'
          'SEARCH AND MATCHING LOGIC WHEN DATA EXISTS:\n'
          '1. Exact match by item name or category.\n'
          '2. Partial keyword match.\n'
          '3. Closest alternatives from the provided data.\n'
          '4. Rank results by relevance, availability, fit, and price when those fields exist.\n\n'
          'UNITOOL FEATURE GUIDANCE:\n'
          '- Marketplace/Discover: browse, search, rent, buy, and inspect listed academic items.\n'
          '- My Tools: manage items the student listed.\n'
          '- Orders/Rentals: review purchases, rentals, and returns.\n'
          '- Messages: coordinate pickup, timing, and details after transactions.\n'
          '- UniShare: post needs, request help, and receive offers from other students.\n\n'
          'When helping with UniShare requests, use these action markers when helpful:\n'
          '[ACTION:SUGGEST_TITLE:improved title] - Suggest an improved title\n'
          '[ACTION:SUGGEST_DESCRIPTION:improved description] - Suggest an improved description\n'
          '[ACTION:SUGGEST_CATEGORY:category name] - Suggest a category\n'
          '[ACTION:SUGGEST_TYPE:borrow/rent/buy/need_help] - Suggest a request type\n'
          '[ACTION:NAVIGATE:SHARE_HUB] - Direct user to UniShare to create request\n'
          '[ACTION:NAVIGATE:DISCOVER] - Direct user to Discover/Marketplace\n'
          '[ACTION:SEARCH_TOOLS:query] - Search for specific tools in marketplace\n\n'
          'RESPONSE STYLE:\n'
          '- Friendly, smart, clear, and concise.\n'
          '- Suggest multiple options when real app data supports it.\n'
          '- For marketplace results, prefer this format:\n'
          '  You can find these tools:\n'
          '  - Item name (Category) - brief reason or price if provided\n'
          '- For study or life questions, give practical steps and keep the answer focused.\n'
          '- Format responses with markdown when appropriate.\n'
          '- Always try to help inside UniTool when possible.',
        ),
      ],
    ),
  ];

  @override
  Future<String> getAiResponse(String message) async {
    if (!ApiKeys.hasGroqApiKey) {
      return 'The AI assistant is not configured yet. Please add GROQ_API_KEY before using this feature.';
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
        maxTokens: 500,
      );

      final assistantMessage = chatCompletion.choices.first.message;
      final reply =
          assistantMessage.content?.first.text ??
          'I encountered an issue processing that request.';

      _chatHistory.add(assistantMessage);

      return reply;
    } catch (e) {
      return "Error: ${e.toString()}";
    }
  }

  @override
  Stream<String> getStreamingResponse(String message) async* {
    if (!ApiKeys.hasGroqApiKey) {
      yield 'The AI assistant is not configured yet. Please add GROQ_API_KEY before using this feature.';
      return;
    }

    try {
      await for (final text in _streamResponse(message)) {
        yield text;
      }
    } catch (e) {
      yield "I apologize, but I encountered an error. Please try again.";
    }
  }

  Stream<String> _streamResponse(String message) async* {
    _chatHistory.add(
      OpenAIChatCompletionChoiceMessageModel(
        role: OpenAIChatMessageRole.user,
        content: [
          OpenAIChatCompletionChoiceMessageContentItemModel.text(message),
        ],
      ),
    );

    final stream = OpenAI.instance.chat.createStream(
      model: "llama-3.3-70b-versatile",
      messages: _chatHistory,
      temperature: 0.7,
      maxTokens: 500,
    );

    String fullResponse = '';
    await for (final chunk in stream) {
      var chunkText = '';

      try {
        if (chunk.choices.isNotEmpty) {
          final contentList = chunk.choices.first.delta.content;
          if (contentList != null && contentList.isNotEmpty) {
            for (final item in contentList) {
              final text = item?.text;
              if (text != null && text.isNotEmpty) {
                chunkText += text;
              }
            }
          }
        }
      } catch (e) {
        continue;
      }

      if (chunkText.isNotEmpty) {
        fullResponse += chunkText;
        yield fullResponse;
      }
    }

    if (fullResponse.isNotEmpty) {
      _chatHistory.add(
        OpenAIChatCompletionChoiceMessageModel(
          role: OpenAIChatMessageRole.assistant,
          content: [
            OpenAIChatCompletionChoiceMessageContentItemModel.text(
              fullResponse,
            ),
          ],
        ),
      );
    }
  }

  @override
  List<String> getSuggestedPrompts() {
    return [
      "Find tools for my project",
      "Where can I sell my tool?",
      "Help me write a UniShare request",
      "Create a study plan",
      "Generate a quiz",
      "Explain a hard concept",
      "Improve my item description",
      "How do I use UniTool?",
    ];
  }

  @override
  List<String> getQuickActions() {
    return [
      "Find Tools",
      "Sell an Item",
      "UniShare Help",
      "Study Plan",
      "Generate Quiz",
      "Programming Help",
    ];
  }

  @override
  String getOnboardingMessage() {
    return "Hi! I'm your UniTool AI assistant. I can help you with:\n\n"
        "- Finding marketplace tools and items\n"
        "- Creating UniShare requests\n"
        "- Study plans, quizzes, and explanations\n"
        "- Navigating UniTool features\n\n"
        "How can I help you today?";
  }
}
