import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/patient_model.dart';
import '../utils/constants.dart';

class AIService {
  // Use the LM Studio OpenAI-compatible chat completions endpoint
  late final String _baseUrl = AppConstants.lmStudioV1ChatCompletions;
  late final String _defaultModel = AppConstants.defaultAiModel;

  Future<String> getRhymingResponse(String input) async {
    return getAIResponse(input, systemPrompt: "You are a helpful medical assistant. Provide concise and accurate medical pointers.");
  }

  Future<String> getChatResponse(List<Map<String, String>> messages, {String systemPrompt = "You are a professional medical assistant."}) async {
    // History Truncation: Only send the last 10 messages (5 user, 5 AI)
    var truncated = messages.length > 10 ? messages.sublist(messages.length - 10) : List<Map<String, String>>.from(messages);

    // ── Gemma 3 Compatibility Fix ──────────────────────────────────────────
    // Gemma 3 does NOT support the "system" role. It requires strictly
    // alternating user/assistant messages. We fold the system prompt into
    // the very first user message so the conversation is always valid.
    // ────────────────────────────────────────────────────────────────────────

    // 1. Ensure the history starts with a 'user' message.
    while (truncated.isNotEmpty && truncated.first['role'] != 'user') {
      truncated.removeAt(0);
    }

    // 2. Prepend the system prompt into the first user message.
    if (truncated.isNotEmpty) {
      truncated[0] = {
        'role': 'user',
        'content': '[SYSTEM CONTEXT: $systemPrompt]\n\n${truncated[0]['content']}',
      };
    } else {
      // Edge case: empty history — wrap the system prompt as a user turn
      truncated = [{'role': 'user', 'content': '[SYSTEM CONTEXT: $systemPrompt]'}];
    }

    // 3. Enforce strict alternation: user → assistant → user → ...
    //    Remove any consecutive same-role messages to prevent the jinja error.
    final List<Map<String, String>> sanitized = [];
    for (final msg in truncated) {
      if (sanitized.isEmpty || sanitized.last['role'] != msg['role']) {
        sanitized.add(msg);
      }
    }

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "model": _defaultModel,
          "messages": sanitized,
          "max_tokens": 512,
          "temperature": 0.7,
        }),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['choices'] != null && (data['choices'] as List).isNotEmpty) {
          return data['choices'][0]['message']['content']?.trim() ?? 'The AI is silent.';
        }
        if (data['output'] != null && (data['output'] as List).isNotEmpty) {
          return data['output'][0]['content']?.trim() ?? 'The AI is silent.';
        }
        return 'The AI response format is unrecognized.';
      } else {
        final errorInfo = jsonDecode(response.body);
        debugPrint('AI Error Response: ${response.body}');
        return 'Connection error: ${response.statusCode}. ${errorInfo['error']?['message'] ?? ""}';
      }
    } catch (e) {
      debugPrint('AI Chat Error: $e');
      return 'I cannot speak, the server is what I seek. Please ensure LM Studio is running.';
    }
  }

  Future<String> getAIResponse(String input, {String systemPrompt = "You are a professional medical assistant."}) async {
    return getChatResponse([{"role": "user", "content": input}], systemPrompt: systemPrompt);
  }

  Future<SymptomAnalysisResult> analyzeSymptoms({
    required String symptoms,
    required int age,
    String history = '',
  }) async {
    final specList = AppConstants.specializations.join(', ');
    final prompt = '''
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
      final responseText = await getAIResponse(prompt, systemPrompt: "You are a medical diagnostic assistant. Return ONLY valid JSON.");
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
    final prompt = '''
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
      final responseText = await getAIResponse(prompt, systemPrompt: "You are a medical assistant helping a doctor triage. Return ONLY valid JSON.");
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
    final truncatedMessages = messages.length > 10 ? messages.sublist(messages.length - 10) : messages;

    // Hackathon Optimization: Limit to 3 turns total
    final turnLimit = 3;

    final prompt = '''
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
      final responseText = await getAIResponse(prompt, systemPrompt: "You are a professional medical triage system. Return ONLY valid JSON.");
      final jsonString = _extractJson(responseText);
      return jsonDecode(jsonString);
    } catch (e) {
      debugPrint('Error in triage interaction: $e');
      return {
        "status": "complete",
        "summary": "Analysis failed due to a server error. Please consult a doctor immediately.",
        "specialization": "General Physician",
        "priority": "Green",
        "recommendation": "Please consult a general physician."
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
    if (lowSymptoms.contains('chest pain') || lowSymptoms.contains('breathing')) {
      return SymptomAnalysisResult(
        priority: PriorityLevel.Red,
        meaning: 'Emergency signs detected',
        recommendation: 'Go to the nearest emergency room immediately.',
        suggestion: 'Hospital',
        specialization: lowSymptoms.contains('chest') ? 'Cardiologist' : 'General Physician',
      );
    }
    return SymptomAnalysisResult(
      priority: PriorityLevel.Green,
      meaning: 'Mild symptoms',
      recommendation: 'Rest and stay hydrated.',
      suggestion: 'Home care',
      specialization: 'General Physician',
    );
  }
}
