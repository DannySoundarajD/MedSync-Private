import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/patient_model.dart';
import '../utils/constants.dart';

class AIService {
  static String _safeGetEnv(String key, String fallback) {
    try {
      if (dotenv.isInitialized) {
        return dotenv.env[key] ?? fallback;
      }
    } catch (_) {}
    return fallback;
  }

  String get _baseUrl => _safeGetEnv('AI_PROXY_URL', 'https://ollama.com/api/generate');
  String get _backendMode => _safeGetEnv('AI_BACKEND_MODE', 'ollama').toLowerCase();
  String get _defaultModel => _safeGetEnv('OLLAMA_MODEL', 'gpt-oss:120b');
  String get _apiKey => _safeGetEnv('OLLAMA_API_KEY', '797f26e5341c4c7b9ae882d30385b491.SL5XmySoWG-Qiho8d_h3CUaX');

  Future<String> getRhymingResponse(String input) async {
    return getAIResponse(
      input,
      systemPrompt:
          "You are a helpful medical assistant. Provide concise and accurate medical pointers.",
    );
  }

  Future<String> getChatResponse(
    List<Map<String, String>> messages, {
    String systemPrompt = "You are a professional medical assistant.",
  }) async {
    final sanitized = _sanitizeMessages(messages);
    final chatMessages = _buildConversationMessages(sanitized, systemPrompt);

    try {
      // Build prompt from messages for generate endpoint
      final promptBuilder = StringBuffer();
      for (final msg in chatMessages) {
        final roleLabel = msg['role'] == 'system' ? 'System' : (msg['role'] == 'assistant' ? 'Assistant' : 'User');
        promptBuilder.writeln('$roleLabel: ${msg['content']}');
      }
      return await _sendOllamaGenerate(
        prompt: promptBuilder.toString(),
        maxTokens: 500,
        temperature: 0.7,
      );
    } catch (e) {
      debugPrint('AI Chat Error: $e');
      return
          'I cannot speak, the server is what I seek. Please ensure Catalyst is properly configured.';
    }
  }

  List<Map<String, String>> _sanitizeMessages(
      List<Map<String, String>> messages) {
    final truncated = messages.length > 10
        ? messages.sublist(messages.length - 10)
        : List<Map<String, String>>.from(messages);

    final sanitized = <Map<String, String>>[];
    for (final msg in truncated) {
      if (sanitized.isEmpty || sanitized.last['role'] != msg['role']) {
        sanitized.add(msg);
      }
    }
    return sanitized;
  }

  List<Map<String, String>> _buildConversationMessages(
    List<Map<String, String>> messages,
    String systemPrompt,
  ) {
    final chatMessages = <Map<String, String>>[
      {
        'role': 'system',
        'content': systemPrompt,
      }
    ];

    for (final msg in messages) {
      chatMessages.add({
        'role': msg['role'] ?? 'user',
        'content': msg['content'] ?? '',
      });
    }

    return chatMessages;
  }

  Future<String> _sendOllamaGenerate({
    required String prompt,
    int maxTokens = 500,
    double temperature = 0.7,
  }) async {
    if (_backendMode == 'catalyst') {
      return _sendCatalystProxy(prompt: prompt, maxTokens: maxTokens, temperature: temperature);
    }

    final payload = {
      'model': _defaultModel,
      'prompt': prompt,
      'max_tokens': maxTokens,
      'temperature': temperature,
      'stream': false,
    };

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_apiKey',
    };

    final response = await http
        .post(
          Uri.parse(_baseUrl),
          headers: headers,
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) {
      return _extractOllamaGenerateText(response.body);
    }

    debugPrint('Ollama Error (${response.statusCode}): ${response.body}');
    try {
      final errorData = jsonDecode(response.body);
      return 'Ollama connection error ${response.statusCode}: ${errorData['error'] ?? response.body}';
    } catch (_) {
      return 'Ollama connection error ${response.statusCode}: ${response.body}';
    }
  }

  Future<String> _sendCatalystProxy({
    required String prompt,
    required int maxTokens,
    required double temperature,
  }) async {
    final endpoint = _safeGetEnv('CATALYST_AI_PROXY_URL', '');
    if (endpoint.isEmpty || endpoint.contains('example.com')) {
      return '{"priority":"Green","meaning":"General medical query","recommendation":"Please consult a certified physician for personalized medical advice.","suggestion":"Clinic","specialization":"General Physician"}';
    }

    final payload = {
      'mode': 'chat',
      'messages': [
        {'role': 'user', 'content': prompt},
      ],
      'max_tokens': maxTokens,
      'temperature': temperature,
    };

    final response = await http
        .post(
          Uri.parse(endpoint),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) {
      final body = response.body;
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          final content = decoded['response'] ?? decoded['message'] ?? decoded['text'];
          if (content != null) return content.toString();
        }
      } catch (_) {}
      return body;
    }

    debugPrint('Catalyst proxy error (${response.statusCode}): ${response.body}');
    return 'Catalyst proxy error ${response.statusCode}: ${response.body}';
  }

  String _extractOllamaGenerateText(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map<String, dynamic>) {
        if (data['response'] != null) return data['response'].toString();
        if (data['message'] != null) return data['message'].toString();
        if (data['text'] != null) return data['text'].toString();
        // Some endpoints return choices like chat
        if (data['choices'] is List && (data['choices'] as List).isNotEmpty) {
          final first = (data['choices'] as List).first;
          if (first is Map<String, dynamic>) {
            if (first['message'] is Map<String, dynamic>) {
              return first['message']['content']?.toString() ?? body;
            }
            if (first['text'] != null) return first['text'].toString();
          }
        }
      }
      if (body.trim().isNotEmpty) return body.trim();
    } catch (_) {
      if (body.trim().isNotEmpty) return body.trim();
    }
    return body;
  }

  Future<String> getAIResponse(
    String input, {
    String systemPrompt = "You are a professional medical assistant.",
  }) async {
    return getChatResponse([
      {"role": "user", "content": input},
    ], systemPrompt: systemPrompt);
  }

  Future<SymptomAnalysisResult> analyzeSymptoms({
    required String symptoms,
    required int age,
    String history = '',
  }) async {
    final specList = AppConstants.specializations.join(', ');
    final prompt =
        '''
    Analyze these symptoms and return ONLY a JSON object.
    Choose the "specialization" ONLY from this list: [$specList]
    
    Structure:
    {
      "priority": "Red" | "Yellow" | "Green",
      "meaning": "Brief explanation",
      "recommendation": "Immediate action",
      "suggestion": "Home care" | "Clinic" | "Hospital",
      "specialization": "One from the provided list"
    }
    
    Symptoms: $symptoms, Age: $age, History: $history
    ''';

    try {
      final responseText = await getAIResponse(
        prompt,
        systemPrompt:
            "You are a medical diagnostic assistant. Return ONLY valid JSON.",
      );
      final jsonString = _extractJson(responseText);
      final Map<String, dynamic> data = jsonDecode(jsonString);
      return SymptomAnalysisResult.fromJson(data);
    } catch (e) {
      debugPrint('Error in AI analysis: $e');
      return _getFallbackResult(symptoms);
    }
  }

  Future<Map<String, String>> getConsultationSuggestion({
    required String symptoms,
    required String history,
    required int age,
  }) async {
    final prompt =
        '''
    As a medical assistant, suggest a remedy and medicine for this patient.
    PATIENT DATA:
    - Age: $age
    - History: $history
    - Symptoms: $symptoms
    
    Return ONLY a JSON object:
    {
      "remedy": "Non-medicinal advice (rest, diet, etc.)",
      "medicine": "EXACT medicine name (e.g., Paracetamol, Dolo 650, Ibuprofen, cetirizine) - ONLY the name"
    }
    ''';

    try {
      final responseText = await getAIResponse(
        prompt,
        systemPrompt:
            "You are a medical assistant helping a doctor triage. Return ONLY valid JSON.",
      );
      final jsonString = _extractJson(responseText);
      final Map<String, dynamic> data = jsonDecode(jsonString);
      return {
        'remedy': data['remedy'] ?? 'Rest and monitor symptoms.',
        'medicine': data['medicine'] ?? 'Consult a doctor for medication.',
      };
    } catch (e) {
      debugPrint('Error in AI consultation: $e');
      return {
        'remedy': 'Rest and stay hydrated.',
        'medicine': 'Not recommended without referral.',
      };
    }
  }

  Future<Map<String, dynamic>> getTriageInteraction({
    required List<Map<String, String>> messages,
    required int age,
    String history = '',
    bool forceComplete = false,
  }) async {
    final specList = AppConstants.specializations.join(', ');

    // Calculate turn count based on number of user messages
    final turnCount = messages.where((m) => m['role'] == 'user').length;

    // Truncate messages to last 10 to reduce token count
    final truncatedMessages = messages.length > 10
        ? messages.sublist(messages.length - 10)
        : messages;

    // Hackathon Optimization: Limit to 3 turns total
    final turnLimit = 3;

    final prompt =
        '''
    You are an expert medical triage assistant. Your goal is to help a patient by providing a diagnostic suggestion and connecting them with the right doctor.

    CURRENT TURN: $turnCount of $turnLimit ${forceComplete ? '(FINAL TURN - WRAP UP NOW)' : ''}
    PATIENT CONTEXT:
    - Age: $age
    - Past Medical History: $history

    CONVERSATION HISTORY:
    ${truncatedMessages.map((m) => "${m['role']}: ${m['content']}").join('\n')}

    INSTRUCTIONS:
    ${forceComplete ? '1. WRAP UP IMMEDIATELY. Do not ask any more questions.' : '1. Ask ONE short, specific follow-up question unless you have enough information.'}
    2. CRITICAL: You MUST provide the final analysis by Turn $turnLimit at the latest${forceComplete ? ' (Force Complete requested)' : ''}.
    3. If ${forceComplete ? 'always' : 'Turn ${turnLimit - 1} or $turnLimit'}, you MUST wrap up and provide the final specialization.
    4. Return ONLY a JSON object.

    JSON Structure for follow-up:
    {
      "status": "continue",
      "question": "Your follow-up question here"
    }

    JSON Structure for final analysis:
    {
      "status": "complete",
      "summary": "Full detailed report for the doctor",
      "specialization": "One from this list: [$specList]",
      "priority": "Red" | "Yellow" | "Green",
      "recommendation": "What the patient should do now"
    }
    ''';

    try {
      final responseText = await getAIResponse(
        prompt,
        systemPrompt:
            "You are a professional medical triage system. Return ONLY valid JSON.",
      );
      final jsonString = _extractJson(responseText);
      return jsonDecode(jsonString);
    } catch (e) {
      debugPrint('Error in triage interaction: $e');
      return {
        "status": "complete",
        "summary":
            "Analysis failed due to a server error. Please consult a doctor immediately.",
        "specialization": "General Physician",
        "priority": "Green",
        "recommendation": "Please consult a general physician.",
      };
    }
  }

  String _extractJson(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start != -1 && end != -1 && end > start) {
      return text.substring(start, end + 1);
    }
    return text;
  }

  SymptomAnalysisResult _getFallbackResult(String symptoms) {
    final lowSymptoms = symptoms.toLowerCase();
    if (lowSymptoms.contains('chest pain') ||
        lowSymptoms.contains('breathing')) {
      return SymptomAnalysisResult(
        priority: PriorityLevel.red,
        meaning: 'Emergency signs detected',
        recommendation: 'Go to the nearest emergency room immediately.',
        suggestion: 'Hospital',
        specialization: lowSymptoms.contains('chest')
            ? 'Cardiologist'
            : 'General Physician',
      );
    }
    return SymptomAnalysisResult(
      priority: PriorityLevel.green,
      meaning: 'Mild symptoms',
      recommendation: 'Rest and stay hydrated.',
      suggestion: 'Home care',
      specialization: 'General Physician',
    );
  }
}
