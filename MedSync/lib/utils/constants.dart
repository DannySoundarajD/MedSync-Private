class AppConstants {
  // Ollama Serve (Gemma4 cloud) endpoint
  static const String ollamaBaseUrl = 'https://ollama-api.example.com/v1';
  static const String ollamaChatEndpoint = 'https://ollama-api.example.com/api/chat';
  static const String ollamaDefaultModel = 'gemma4:cloud';

  // Default model for AI chat
  static const String defaultAiModel = ollamaDefaultModel;
  // ────────────────────────────────────────────────────────────────────────

  static const List<String> specializations = [
    'General Physician',
    'Cardiologist',
    'Dermatologist',
    'Orthopedic',
    'Pediatrician',
    'Gynecologist',
    'Neurologist',
    'Psychiatrist',
    'Dentist',
    'Ophthalmologist',
    'ENT Specialist',
    'Urologist',
    'Oncologist',
  ];
}
