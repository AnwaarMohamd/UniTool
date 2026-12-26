class ApiKeys {
  static const String groqApiKey = String.fromEnvironment('GROQ_API_KEY');

  static bool get hasGroqApiKey => groqApiKey.trim().isNotEmpty;
}
