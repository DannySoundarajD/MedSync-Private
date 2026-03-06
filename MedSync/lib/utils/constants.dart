class AppConstants {
  // ── LM Studio Configuration ────────────────────────────────────────────
  // Base URL for LM Studio API endpoint
  static const String lmStudioBaseUrl = 'http://10.234.157.78:1234';

  // LM Studio API Endpoints
  static const String lmStudioGetModels = '$lmStudioBaseUrl/api/v1/models'; // GET
  static const String lmStudioChatCompletions = '$lmStudioBaseUrl/api/v1/chat'; // POST
  static const String lmStudioLoadModel = '$lmStudioBaseUrl/api/v1/models/load'; // POST
  static const String lmStudioDownloadModel = '$lmStudioBaseUrl/api/v1/models/download'; // POST
  static const String lmStudioDownloadStatus = '$lmStudioBaseUrl/api/v1/models/download/status'; // GET :job_id
  
  // OpenAI-compatible chat completions endpoint (standard LM Studio format)
  static const String lmStudioV1ChatCompletions = '$lmStudioBaseUrl/v1/chat/completions';
  
  // Default model for AI chat
  static const String defaultAiModel = 'google/gemma-3-4b';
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
