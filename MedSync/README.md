# MedSync 🏥
### Next-Gen AI-Powered Medical Triage & Consultation

**MedSync** is a state-of-the-art Flutter application designed to bridge the gap between patients and healthcare professionals using advanced AI. By leveraging local LLMs (Gemma-3-4b via LM Studio) and Firebase, MedSync provides a secure, fast, and reliable platform for medical triage and symptom analysis.

---

## 🚀 Key Features

- **🧠 AI Triage Assistant**: Interactive multi-turn conversation to analyze symptoms and recommend specialized doctors.
- **💬 General AI Chat**: A professional medical assistant for general health queries, powered by high-performance local models.
- **👨‍⚕️ Doctor Selection**: Seamlessly transition from AI triage to booking consultations with specialists.
- **🔒 Secure Profiles**: Patient data and consultation history managed via Firebase.
- **⚡ Performance Optimized**: Fine-tuned for local AI hosting with minimal latency.

---

## 🛠️ Recent AI Optimizations

To ensure MedSync runs smoothly on all hardware configurations (including local LM Studio setups), we have implemented several performance-critical updates:

*   **History Truncation**: The AI now maintains context using only the last **10 messages** (5 user, 5 AI), significantly reducing token overhead and preventing context window bloat.
*   **Token Limits**: Responses are capped at **512 tokens** to prevent "rambling" and ensure quick, concise medical advice.
*   **Extended Timeouts**: Server communication timeout increased to **60 seconds** to accommodate slower inference speeds on older hardware.
*   **Precision Sampling**: Set `temperature: 0.7` and `top_p: 0.95` for a balance between descriptive responses and factual accuracy.
*   **Network Reliability**: Optimized for local network connectivity (`10.76.200.78:1234`).

---

## 📦 Getting Started

### Prerequisites:
- **Flutter SDK**: `^3.0.0`
- **LM Studio**: Running `google/gemma-3-4b` (or equivalent) on the local server endpoint.
- **Firebase**: Project configured with Authentication and Firestore.

### Installation:
1. Clone the repository:
   ```bash
   git clone https://github.com/your-username/MedSync.git
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Configure Environment:
   Update `.env` with your LM Studio IP and Firebase settings.
4. Run the app:
   ```bash
   flutter run
   ```

---

## 🛡️ Medical Disclaimer
MedSync is an AI-powered triage tool and **not a substitute for professional medical advice, diagnosis, or treatment**. Always seek the advice of your physician or other qualified health provider with any questions you may have regarding a medical condition. In case of emergency, contact local emergency services immediately.

---
*Created with ❤️ for the future of healthcare.*
