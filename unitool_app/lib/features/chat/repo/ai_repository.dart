import 'package:unitool_app/features/chat/data/ai_chat_message.dart';

abstract class AiRepository {
  Future<String> getAiResponse(String message);
  Stream<String> getStreamingResponse(String message);
  List<String> getSuggestedPrompts();
  List<String> getQuickActions();
  String getOnboardingMessage();
}
