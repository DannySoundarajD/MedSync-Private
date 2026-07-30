import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/patient_model.dart';

class GeminiService {
  late final GenerativeModel _model;

  static String _safeGetEnv(String key, String fallback) {
    try {
      if (dotenv.isInitialized) {
        return dotenv.env[key] ?? fallback;
      }
    } catch (_) {}
    return fallback;
  }

  String get _apiKey => _safeGetEnv('GEMINI_API_KEY', '');

  GeminiService() {
    final key = _apiKey;
    if (key.isEmpty || key.contains('YOUR_API_KEY')) {
      debugPrint('CRITICAL: Gemini API Key is missing or invalid in .env');
    }
    _model = GenerativeModel(model: 'gemini-1.5-flash-latest', apiKey: key.isEmpty ? 'dummy_key' : key);
  }

  Future<SymptomAnalysisResult> analyzeSymptoms({
    required String symptoms,
    required int age,
    String history = '',
  }) async {
    final prompt =
        '''
    Analyze the following patient symptoms and details to provide a priority level and medical guidance.
    Return ONLY a JSON object with the following structure:
    {
      "priority": "Red" | "Yellow" | "Green",
      "meaning": "Brief explanation of the priority",
      "recommendation": "What the patient should do immediately",
      "suggestion": "Home care" | "Clinic" | "Hospital",
      "specialization": "Suggested doctor specialization (e.g., Cardiologist, Dermatologist, General Physician, etc.)"
    }

    Patient Details:
    - Symptoms: $symptoms
    - Age: $age
    - History: $history

    Guidelines:
    - Red (Emergency): Severe chest pain, breathing issues, heavy bleeding, high fever with confusion, etc.
    - Yellow (Medium): Moderate pain, persistent fever, minor injuries.
    - Green (Normal): Cold, mild fever, routine checkups.
    ''';

    try {
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      final text = response.text;
      if (text == null) throw Exception('Empty response from Gemini');

      // Extract JSON from response if it's wrapped in markers
      final jsonString = _extractJson(text);
      final Map<String, dynamic> data = jsonDecode(jsonString);

      return SymptomAnalysisResult.fromJson(data);
    } catch (e) {
      debugPrint('Error in Gemini analysis: $e');
      // Fallback for demo/offline/error purposes
      return _getFallbackResult(symptoms);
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
    // Simple heuristic-based fallback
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
    } else if (lowSymptoms.contains('fever') || lowSymptoms.contains('pain')) {
      return SymptomAnalysisResult(
        priority: PriorityLevel.yellow,
        meaning: 'Moderate symptoms',
        recommendation:
            'Monitor symptoms and consult a doctor if they persist.',
        suggestion: 'Clinic',
        specialization: 'General Physician',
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
