import { SymptomAnalysisResult, PriorityLevel } from "../models/PatientModel";

const LM_STUDIO_V1_CHAT_COMPLETIONS = 'http://localhost:1234/v1/chat/completions';
const DEFAULT_AI_MODEL = 'lmstudio-community/Meta-Llama-3-8B-Instruct-GGUF';
const SPECIALIZATIONS = ['General Physician', 'Cardiologist', 'Dermatologist', 'Neurologist', 'Emergency'];

export const aiService = {
  async getChatResponse(
    messages: { role: string; content: string }[],
    systemPrompt = "You are a professional medical assistant."
  ): Promise<string> {
    
    // History Truncation: Only send the last 10 messages (5 user, 5 AI)
    let truncated = messages.length > 10
      ? messages.slice(messages.length - 10)
      : [...messages];

    // Gemma 3 / Generic strict alternation compatibility
    while (truncated.length > 0 && truncated[0].role !== 'user') {
      truncated.shift();
    }

    if (truncated.length > 0) {
      truncated[0] = {
        role: 'user',
        content: `[SYSTEM CONTEXT: ${systemPrompt}]\n\n${truncated[0].content}`
      };
    } else {
      truncated = [{ role: 'user', content: `[SYSTEM CONTEXT: ${systemPrompt}]` }];
    }

    const sanitized: { role: string; content: string }[] = [];
    for (const msg of truncated) {
      if (sanitized.length === 0 || sanitized[sanitized.length - 1].role !== msg.role) {
        sanitized.push(msg);
      }
    }

    try {
      const response = await fetch(LM_STUDIO_V1_CHAT_COMPLETIONS, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model: DEFAULT_AI_MODEL,
          messages: sanitized,
          max_tokens: 512,
          temperature: 0.7,
        })
      });

      if (response.ok) {
        const data = await response.json();
        if (data.choices && data.choices.length > 0) {
          return data.choices[0].message.content?.trim() || 'The AI is silent.';
        }
        return 'The AI response format is unrecognized.';
      } else {
        console.error('AI Error Response:', response.status);
        return `Connection error: ${response.status}.`;
      }
    } catch (e) {
      console.error('AI Chat Error:', e);
      return 'I cannot speak, the server is what I seek. Please ensure LM Studio is running.';
    }
  },

  async getAIResponse(
    input: string,
    systemPrompt = "You are a professional medical assistant."
  ): Promise<string> {
    return this.getChatResponse([{ role: "user", content: input }], systemPrompt);
  },

  extractJson(text: string): string {
    const start = text.indexOf('{');
    const end = text.lastIndexOf('}');
    if (start !== -1 && end !== -1 && end > start) {
      return text.substring(start, end + 1);
    }
    return text;
  },

  getFallbackResult(symptoms: string): SymptomAnalysisResult {
    const lowSymptoms = symptoms.toLowerCase();
    if (lowSymptoms.includes('chest pain') || lowSymptoms.includes('breathing')) {
      return {
        priority: PriorityLevel.red,
        meaning: 'Emergency signs detected',
        recommendation: 'Go to the nearest emergency room immediately.',
        suggestion: 'Hospital',
        specialist: lowSymptoms.includes('chest') ? 'Cardiologist' : 'General Physician'
      };
    }
    return {
      priority: PriorityLevel.green,
      meaning: 'Mild symptoms',
      recommendation: 'Rest and stay hydrated.',
      suggestion: 'Home care',
      specialist: 'General Physician'
    };
  },

  async analyzeSymptoms(symptoms: string, age: number, history: string = ''): Promise<SymptomAnalysisResult> {
    const specList = SPECIALIZATIONS.join(', ');
    const prompt = `
    Analyze these symptoms and return ONLY a JSON object.
    Choose the "specialization" ONLY from this list: [${specList}]
    
    Structure:
    {
      "priority": "Red" | "Yellow" | "Green",
      "meaning": "Brief explanation",
      "recommendation": "Immediate action",
      "suggestion": "Home care" | "Clinic" | "Hospital",
      "specialization": "One from the provided list"
    }
    
    Symptoms: ${symptoms}, Age: ${age}, History: ${history}
    `;

    try {
      const responseText = await this.getAIResponse(
        prompt,
        "You are a medical diagnostic assistant. Return ONLY valid JSON."
      );
      const jsonString = this.extractJson(responseText);
      const data = JSON.parse(jsonString);
      
      return {
        // Normalize: AI returns "Red"/"Yellow"/"Green", enum is lowercase
        priority: (data.priority?.toLowerCase() as PriorityLevel) || PriorityLevel.green,
        meaning: data.meaning || 'Analysis complete',
        recommendation: data.recommendation,
        suggestion: data.suggestion,
        specialist: data.specialization || 'General Physician',
        triageReport: `Symptoms: ${symptoms}\nAnalysis: ${data.meaning}`
      };
    } catch (e) {
      console.error('Error in AI analysis:', e);
      return this.getFallbackResult(symptoms);
    }
  },

  async getConsultationSuggestion(symptoms: string, history: string, age: number): Promise<{remedy: string, medicine: string}> {
    const prompt = `
    As a medical assistant, suggest a remedy and medicine for this patient.
    PATIENT DATA:
    - Age: ${age}
    - History: ${history}
    - Symptoms: ${symptoms}
    
    Return ONLY a JSON object:
    {
      "remedy": "Non-medicinal advice (rest, diet, etc.)",
      "medicine": "EXACT medicine name (e.g., Paracetamol, Dolo 650, Ibuprofen) - ONLY the name"
    }
    `;

    try {
      const responseText = await this.getAIResponse(
        prompt,
        "You are a medical assistant helping a doctor triage. Return ONLY valid JSON."
      );
      const jsonString = this.extractJson(responseText);
      const data = JSON.parse(jsonString);
      return {
        remedy: data.remedy || 'Rest and monitor symptoms.',
        medicine: data.medicine || 'Consult a doctor for medication.',
      };
    } catch (e) {
      console.error('Error in AI consultation:', e);
      return {
        remedy: 'Rest and stay hydrated.',
        medicine: 'Not recommended without referral.',
      };
    }
  }
};
