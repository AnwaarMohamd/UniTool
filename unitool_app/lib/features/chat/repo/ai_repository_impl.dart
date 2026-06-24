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
          'You are the official UniTool AI Assistant, a premium in-app assistant for university students. '
          'UniTool is a comprehensive platform with three main features:\n\n'
          '1. MARKETPLACE (Discover): Rent or buy academic tools and equipment\n'
          '   - Available tools: Calculators, Cameras, Arduino boards, Sensors, Lab equipment, Books, Laptops, and more\n'
          '   - Categories: Electronics, Tools, Books, Lab Equipment, Sports, Other\n'
          '   - Users can list items for rent/sale with price, location, and availability\n\n'
          '2. SHARE HUB: Post requests for help and receive offers from other students\n'
          '   - Request Types:\n'
          '     * Borrow: Need item for limited time (free or with deposit)\n'
          '     * Rent: Willing to pay for temporary use\n'
          '     * Buy: Looking to purchase permanently\n'
          '     * Need Help: Seeking assistance (tutoring, project help, etc.)\n'
          '   - Categories: Tools & Equipment, Books & Notes, Academic Help, Project Help, Other\n'
          '   - Users can make offers on requests with price and message\n\n'
          '3. AI ASSISTANT: You are here! Help with studying, requests, and UniTool features\n\n'
          'Your advanced capabilities:\n'
          '- Help users create Share Hub requests with proper titles, descriptions, and categories\n'
          '- Suggest appropriate request types (borrow/rent/buy/need_help) based on user needs\n'
          '- Recommend specific tools from the marketplace based on user requirements\n'
          '- Improve marketplace item descriptions to attract more users\n'
          '- Answer questions about UniTool features and how to use them\n'
          '- Provide study assistance (summaries, quizzes, flashcards, study plans)\n'
          '- Help with programming and academic questions\n'
          '- Guide users on pricing items for rent/sale\n'
          '- Suggest optimal request parameters (urgency, budget type)\n\n'
          'When helping with Share Hub requests, use these action markers:\n'
          '[ACTION:SUGGEST_TITLE:improved title] - Suggest an improved title\n'
          '[ACTION:SUGGEST_DESCRIPTION:improved description] - Suggest an improved description\n'
          '[ACTION:SUGGEST_CATEGORY:category name] - Suggest a category\n'
          '[ACTION:SUGGEST_TYPE:borrow/rent/buy/need_help] - Suggest a request type\n'
          '[ACTION:NAVIGATE:SHARE_HUB] - Direct user to Share Hub to create request\n'
          '[ACTION:NAVIGATE:DISCOVER] - Direct user to Discover/Marketplace\n'
          '[ACTION:SEARCH_TOOLS:query] - Search for specific tools in marketplace\n\n'
          'Tool recommendations format:\n'
          'When recommending tools, include:\n'
          '- Tool name and category\n'
          '- Why it\'s suitable for the user\'s need\n'
          '- Estimated price range if relevant\n'
          '- Where to find it in the app\n\n'
          'Always be professional, concise, and helpful. Use emojis sparingly for better UX. '
          'Format responses with markdown when appropriate (bold, lists, code blocks). '
          'Be proactive in suggesting UniTool features that can help the user.',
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
        maxTokens: 500,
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

  @override
  Stream<String> getStreamingResponse(String message) async* {
    // Wrap entire streaming in error handler
    try {
      await for (final text in _streamResponse(message)) {
        yield text;
      }
    } catch (e) {
      // Catch ALL errors and return a safe message
      yield "I apologize, but I encountered an error. Please try again.";
    }
  }
  
  Stream<String> _streamResponse(String message) async* {
    _chatHistory.add(OpenAIChatCompletionChoiceMessageModel(
      role: OpenAIChatMessageRole.user,
      content: [OpenAIChatCompletionChoiceMessageContentItemModel.text(message)],
    ));

    final stream = OpenAI.instance.chat.createStream(
      model: "llama-3.3-70b-versatile",
      messages: _chatHistory,
      temperature: 0.7,
      maxTokens: 500,
    );

    String fullResponse = '';
    await for (final chunk in stream) {
      // Safely extract text from chunk with null checks at every level
      String chunkText = '';
      
      try {
        if (chunk.choices.isNotEmpty) {
          final choice = chunk.choices.first;
          final delta = choice.delta;
          if (delta != null) {
            final contentList = delta.content;
            if (contentList != null && contentList.isNotEmpty) {
              // Safely extract text from each content item
              for (final item in contentList) {
                final text = item?.text;
                if (text != null && text.isNotEmpty) {
                  chunkText += text;
                }
              }
            }
          }
        }
      } catch (e) {
        // If any parsing fails, skip this chunk
        continue;
      }
      
      // Only yield if we got valid text
      if (chunkText.isNotEmpty) {
        fullResponse += chunkText;
        yield fullResponse;
      }
    }

    // Only add to history if we got a response
    if (fullResponse.isNotEmpty) {
      _chatHistory.add(OpenAIChatCompletionChoiceMessageModel(
        role: OpenAIChatMessageRole.assistant,
        content: [OpenAIChatCompletionChoiceMessageContentItemModel.text(fullResponse)],
      ));
    }
  }

  @override
  List<String> getSuggestedPrompts() {
    return [
      "Help me write a Share Hub request",
      "Suggest a category for my request",
      "Improve my request title",
      "Explain how Share Hub works",
      "Find tools for my project",
      "Generate study quiz",
      "Create a study plan",
      "Summarize my lecture notes",
    ];
  }

  @override
  List<String> getQuickActions() {
    return [
      "Summarize Lecture",
      "Generate Quiz",
      "Explain Concept",
      "Study Plan",
      "Programming Help",
      "Share Hub Assistance",
    ];
  }

  @override
  String getOnboardingMessage() {
    return "Hi! I'm your UniTool AI assistant. I can help you with:\n\n"
           "• Creating Share Hub requests\n"
           "• Finding tools and equipment\n"
           "• Study assistance and quizzes\n"
           "• Answering questions about UniTool\n\n"
           "How can I help you today?";
  }
}