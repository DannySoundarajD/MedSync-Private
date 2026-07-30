import { GoogleGenerativeAI } from "@google/generative-ai";
import { SymptomAnalysisResult, PriorityLevel } from "../models/PatientModel";
import { aiService } from "./aiService"; // Re-using fallback/extract json

const API_KEY = import.meta.env.VITE_GEMINI_API_KEY || '';
const genAI = new GoogleGenerativeAI(API_KEY);

export const geminiService = {
  async analyzeSymptoms(symptoms: string, age: number, history: string = ''): Promise<SymptomAnalysisResult> {
    if (!API_KEY) {
      console.warn('CRITICAL: Gemini API Key is missing in VITE_GEMINI_API_KEY env variable.');
      return aiService.getFallbackResult(symptoms);
    }

    const model = genAI.getGenerativeModel({ model: "gemini-1.5-flash-latest" });

    const prompt = `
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
    - Symptoms: ${symptoms}
    - Age: ${age}
    - History: ${history}

    Guidelines:
    - Red (Emergency): Severe chest pain, breathing issues, heavy bleeding, high fever with confusion, etc.
    - Yellow (Medium): Moderate pain, persistent fever, minor injuries.
    - Green (Normal): Cold, mild fever, routine checkups.
    `;

    try {
      const result = await model.generateContent(prompt);
      const text = result.response.text();
      
      if (!text) throw new Error('Empty response from Gemini');

      const jsonString = aiService.extractJson(text);
      const data = JSON.parse(jsonString);

      return {
        // Normalize: Gemini returns "Red"/"Yellow"/"Green", enum is lowercase
        priority: (data.priority?.toLowerCase() as PriorityLevel) || PriorityLevel.green,
        meaning: data.meaning || 'Analysis complete',
        recommendation: data.recommendation,
        suggestion: data.suggestion,
        specialist: data.specialization || 'General Physician',
        triageReport: `Symptoms: ${symptoms}\nGemini Analysis: ${data.meaning}`
      };
    } catch (e) {
      console.error('Error in Gemini analysis:', e);
      return aiService.getFallbackResult(symptoms);
    }
  }
};
