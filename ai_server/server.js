// server.js (single file, inline config)
const express = require('express');
const { twiml } = require('twilio');
const admin = require('firebase-admin');
const fs = require('fs');
const os = require('os');
const path = require('path');
const FormData = require('form-data'); // multipart for Groq STT

try {
  require('dotenv').config({ path: path.join(__dirname, '.env') });
} catch (err) {
  console.warn('dotenv not installed; falling back to process.env values only');
}

// If you don't have node-fetch installed, run: npm i node-fetch dotenv form-data express twilio firebase-admin
async function getFetch() {
  try {
    const nf = require('node-fetch');
    return nf.default || nf;
  } catch (e) {
    const nf = await import('node-fetch');
    return nf.default;
  }
}

const app = express();
app.use(express.urlencoded({ extended: false })); // Twilio webhooks (x-www-form-urlencoded)
app.use(express.json());
app.use((req, res, next) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type,Authorization');
  if (req.method === 'OPTIONS') {
    return res.sendStatus(204);
  }
  next();
});

// ================= CONFIG (INLINE) =================
// Replace with your rotated credentials
const TWILIO_ACCOUNT_SID = process.env.TWILIO_ACCOUNT_SID || 'AC363ece8326112d3013eafd5547185811';
const TWILIO_AUTH_TOKEN  = process.env.TWILIO_AUTH_TOKEN  || '0e51dc218a55a9669bd18dfeaa960cb1';

const GROQ_API_KEY = process.env.GROQ_API_KEY || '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';
const GROQ_STT_MODEL = 'whisper-large-v3';          // Groq-supported STT model
const GROQ_CHAT_MODEL = 'qwen/qwen3.8-27b';  // Valid Groq model
const ENABLE_ONE_SHOT_LLM = true;                   // set false to skip LLM and use fallback parser
const RETRIES = 3;                                  // network retry attempts
const RETRY_BASE_MS = 500;                          // initial backoff
const OLLAMA_API_KEY = process.env.OLLAIN_API_KEY || '797f26e5341c4c7b9ae882d30385b491.SL5XmySoWG-Qiho8d_h3CUaX';
const OLLAMA_API_HOST = process.env.OLLAMA_API_HOST || 'https://ollama.com/api/generate';
const OLLAMA_DEFAULT_MODEL = process.env.OLLAMA_DEFAULT_MODEL || 'gemma4:cloud';
// ==================================================

// ---------- Firebase setup ----------
// Using firebase_credentials.json as medsync_credentials.json was empty
const credentialsPath = fs.existsSync('./medsync_credentials.json') && fs.statSync('./medsync_credentials.json').size > 5
  ? './medsync_credentials.json'
  : './firebase_credentials.json';

const serviceAccount = require(credentialsPath);
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: `https://${serviceAccount.project_id}-default-rtdb.firebaseio.com`
});
const db = admin.firestore();

// ---------- Ollama Serve Proxy ----------
async function callOllamaServe(payload) {
  if (!OLLAMA_API_KEY) {
    throw new Error('Missing OLLAIN_API_KEY environment variable');
  }

  const f = await getFetch();
  const url = `${OLLAMA_API_HOST}/api/chat`;
  const res = await f(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${OLLAMA_API_KEY}`,
    },
    body: JSON.stringify({ ...payload, model: payload.model || OLLAMA_DEFAULT_MODEL }),
  });

  const text = await res.text();
  let data;
  try {
    data = JSON.parse(text);
  } catch (err) {
    throw new Error(`Ollama response parse failure: ${text}`);
  }

  if (!res.ok) {
    const errorMessage = data?.error || data?.message || text;
    throw new Error(`Ollama ${res.status}: ${errorMessage}`);
  }
  return data;
}

function extractCatalystText(body) {
  if (!body || typeof body !== 'object') return '';
  if (Array.isArray(body.choices) && body.choices.length > 0) {
    const first = body.choices[0];
    if (first && first.message && first.message.content) return first.message.content.toString();
    if (first && first.text) return first.text.toString();
  }
  if (Array.isArray(body.output) && body.output.length > 0) {
    const first = body.output[0];
    return (first && (first.content?.toString() || first.toString())) || '';
  }
  return (body.response?.toString() || body.message?.toString() || body.text?.toString() || '');
}

function buildCatalystPrompt(messages) {
  if (!Array.isArray(messages)) return { prompt: '', systemPrompt: '' };
  let systemPrompt = '';
  const promptLines = [];

  for (const m of messages) {
    if (!m || typeof m !== 'object') continue;
    const role = (m.role || '').toString().toLowerCase();
    const content = (m.content || '').toString().trim();
    if (!content) continue;

    if (role === 'system') {
      if (!systemPrompt) {
        systemPrompt = content;
      }
      continue;
    }

    const label = role === 'assistant' ? 'Assistant' : 'User';
    promptLines.push(`${label}: ${content}`);
  }

  return {
    prompt: promptLines.join('\n'),
    systemPrompt,
  };
}

// ---------- Utils ----------
const sleep = (ms) => new Promise(r => setTimeout(r, ms));

async function translateToEnglish(text) {
  if (!text || text.length < 2) return text;

  const f = await getFetch();
  try {
    const res = await f('https://api.groq.com/openai/v1/chat/completions', {
      method: 'POST',
      headers: { Authorization: `Bearer ${GROQ_API_KEY}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: GROQ_CHAT_MODEL,
        messages: [
          { role: 'system', content: 'You are a translator. Translate the following medical/emergency text to English. Return ONLY the translated text, no prose.' },
          { role: 'user', content: text }
        ],
        temperature: 0.1
      })
    });

    if (res.ok) {
      const data = await res.json();
      return data?.choices?.[0]?.message?.content?.trim() || text;
    }
  } catch (err) {
    console.error('Translation error:', err.message);
  }
  return text; // Fallback to original
}

const toNumOrNull = (v) => {
  const n = Number(v);
  return Number.isFinite(n) ? n : null;
};

const normalizeType = (t, bloodGroup, units) => {
  const x = (t || '').toString().toLowerCase().trim();
  if (x === 'blood_request') return 'blood';
  if (['blood', 'emergency', 'medicine', 'consultation'].includes(x)) return x;
  if ((bloodGroup || '').trim() || Number(units) > 0) return 'blood';
  return 'emergency';
};

const normalizeUrgencyLower = (u) => {
  const x = (u || '').toString().toLowerCase().trim();
  if (x === 'life_threatening' || x === 'critical') return 'high';
  if (['low', 'medium', 'high'].includes(x)) return x;
  return 'medium';
};

const titleCase = (s) => s ? s.charAt(0).toUpperCase() + s.slice(1).toLowerCase() : s;

async function pushToFirebase(data, meta = {}) {
  try {
    const callerNum = meta.caller || 'Unknown';
    const transcript = data.description || 'Voice SOS - No description.';
    const transcriptEn = meta.transcriptEn || transcript;

    // --- Firestore Path (MedSync Appointments) ---
    let patientName = `Voice Caller (${callerNum})`;
    let patientId = `voice_${callerNum.replace(/\D/g, '')}`;

    try {
      const cleanNum = callerNum.replace(/\D/g, '');
      if (cleanNum && cleanNum.length >= 7) {
        const searchSuffix = cleanNum.slice(-10);
        const userSnapshot = await db.collection('users')
          .where('phone', '>=', searchSuffix)
          .limit(10)
          .get();

        if (!userSnapshot.empty) {
          const matchedDoc = userSnapshot.docs.find(doc => doc.data().phone.replace(/\D/g, '').endsWith(searchSuffix));
          if (matchedDoc) {
            const userData = matchedDoc.data();
            patientName = `${userData.name} (via Voice)`;
            patientId = matchedDoc.id || userData.uid;
            console.log(`👤 Linked to Firestore user: ${userData.name}`);
          }
        }
      }
    } catch (err) {
      console.warn('⚠️ Firestore lookup failed:', err.message);
    }

    const twilioGeo = [meta.city, meta.state, meta.zip, meta.country].filter(Boolean).join(', ');
    const combinedLocation = data.locationText && data.locationText !== 'Unknown'
      ? `${data.locationText} (${twilioGeo})`
      : twilioGeo || 'Unknown Location';

    const appointmentId = `voice_${Date.now()}`;
    await db.collection('appointments').doc(appointmentId).set({
      id: appointmentId,
      patientId: patientId,
      patientName: patientName,
      patientAge: Number(data.age || 0),
      patientSymptoms: transcript,
      patientSymptomsEn: transcriptEn,
      patientHistory: data.history || '',
      status: 'awaiting_review',
      type: 'voice_call',
      ai_remedy: data.alertMessage || 'Emergency Triage',
      ai_medicine: transcript,
      doctor_opinion: `Caller Number: ${callerNum}\nLocation: ${combinedLocation}`,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      callSid: meta.callSid || '',
      locationText: combinedLocation,
      patientPhone: callerNum,
      voiceTranscript: transcript,
      voiceTranscriptEn: transcriptEn,
      detectedLanguage: data.language || 'en'
    });

    console.log(`✅ SUCCESS: Pushed to MedSync Firestore (${appointmentId})`);

  } catch (error) {
    console.error('❌ Dual Push failed:', error);
  }
}

async function downloadTwilioRecording(recordingUrl) {
  const f = await getFetch();
  const url = `${recordingUrl}.wav`;
  const outPath = path.join(os.tmpdir(), `temp_audio_${Date.now()}.wav`);
  const authToken = Buffer.from(`${TWILIO_ACCOUNT_SID}:${TWILIO_AUTH_TOKEN}`).toString('base64');
  console.log(`[DEBUG] Attempting download for: ${url}`);
  console.log(`[DEBUG] Using Account SID prefix: ${TWILIO_ACCOUNT_SID.substring(0, 6)}...`);

  const res = await f(url, { headers: { Authorization: `Basic ${authToken}` } });
  if (!res.ok) {
    console.error(`[DEBUG] Twilio Auth Header used: Basic ${authToken.substring(0, 8)}...`);
    throw new Error(`Recording download failed: ${res.status} ${res.statusText}`);
  }

  await new Promise((resolve, reject) => {
    const w = fs.createWriteStream(outPath);
    res.body.pipe(w);
    res.body.on('error', reject);
    w.on('finish', resolve);
  });
  return outPath;
}

async function groqTranscribe(filePath) {
  const f = await getFetch();
  const tryModels = [GROQ_STT_MODEL, 'whisper-large-v3']; // fallback list
  let lastErr;

  for (const model of tryModels) {
    for (let attempt = 1; attempt <= RETRIES; attempt++) {
      try {
        const form = new FormData();
        form.append('file', fs.createReadStream(filePath));
        form.append('model', model);
        // Optional hints:
        // form.append('temperature', '0');
        // form.append('language', 'hi');

        const res = await f('https://api.groq.com/openai/v1/audio/transcriptions', {
          method: 'POST',
          headers: { Authorization: `Bearer ${GROQ_API_KEY}`, ...form.getHeaders() },
          body: form
        });

        if (!res.ok) {
          const txt = await res.text().catch(() => '');
          // if model not found, try next model
          if (res.status === 404 && /model_not_found/i.test(txt)) {
            console.warn(`Model ${model} not found on Groq, trying next...`);
            lastErr = new Error(`Model ${model} not found`);
            break; // break retry loop, go to next model
          }
          // transient errors: retry
          if (res.status === 429 || res.status >= 500) {
            const wait = RETRY_BASE_MS * Math.pow(2, attempt - 1);
            console.warn(`Groq STT ${res.status}. Retry ${attempt}/${RETRIES} after ${wait}ms`);
            await sleep(wait);
            continue;
          }
          throw new Error(`Groq STT error: ${res.status} ${res.statusText} ${txt}`);
        }

        const js = await res.json();
        if (!js?.text) throw new Error('Groq STT returned no text');
        return js.text.trim();
      } catch (e) {
        lastErr = e;
        if (attempt >= RETRIES) console.warn(`STT attempt with ${model} failed:`, e.message);
      }
    }
  }
  throw lastErr || new Error('All STT attempts failed');
}

async function oneShotAnalysis(transcript, from = '') {
  if (!ENABLE_ONE_SHOT_LLM) return fallbackParse(transcript);

  const f = await getFetch();
  const system = [
    'You are MedSync AI Triage Assistant, an expert medical agent.',
    'Your goal is to extract clinical information from patient voice transcripts.',
    'IMPORTANT: If the transcript is in a regional language (e.g., Tamil, Telugu, Hindi, etc.), first mentally translate it to English and extract the medical intent, even if the text is slightly garbled from STT.',
    'Return ONLY minified JSON (no prose) with these keys:',
    '{',
    '  "type": "blood|emergency|medicine|consultation",',
    '  "urgency": "low|medium|high|life_threatening",',
    '  "description": "Professional 1-sentence triage summary in English (max 150 chars)",',
    '  "locationText": "Area/Landmark/Pincode if mentioned",',
    '  "hospital": "Specific hospital name if mentioned",',
    '  "bloodGroup": "Blood group if requested",',
    '  "units": integer units if blood requested,',
    '  "language": "Detected language (hi/en/ta/te/etc)",',
    '  "symptoms": "List of key symptoms mentioned in English",',
    '  "specialty": "Suggested doctor specialty (e.g., Cardiology, Orthopedics)",',
    '  "alertMessage": "Urgent triage note for the doctor in English"',
    '}',
    'Clinical Urgency Guide:',
    '- Life-threatening: Chest pain, severe bleeding, difficulty breathing, major trauma.',
    '- High: High fever, minor trauma, severe pain.',
    '- Medium: Booking a general checkup or follow-up.',
    'Be precise and extract meaning even from broken sentences. If anonymous, use "Patient".'
  ].join(' ');

  const basePayload = {
    model: GROQ_CHAT_MODEL,
    temperature: 0.2,
    max_tokens: 350,
    messages: [
      { role: 'system', content: system },
      { role: 'user', content: `Transcript: "${transcript}"\nCaller: "${from}"` }
    ]
  };

  // Try with JSON mode first, then without
  const payloads = [
    { ...basePayload, response_format: { type: 'json_object' } },
    { ...basePayload }
  ];

  let lastErr;
  for (const payload of payloads) {
    for (let attempt = 1; attempt <= RETRIES; attempt++) {
      try {
        const res = await f('https://api.groq.com/openai/v1/chat/completions', {
          method: 'POST',
          headers: { Authorization: `Bearer ${GROQ_API_KEY}`, 'Content-Type': 'application/json' },
          body: JSON.stringify(payload)
        });

        if (!res.ok) {
          const t = await res.text().catch(() => '');
          if (res.status === 429 || res.status >= 500) {
            const wait = RETRY_BASE_MS * Math.pow(2, attempt - 1);
            console.warn(`Groq LLM ${res.status}. Retry ${attempt}/${RETRIES} after ${wait}ms`);
            await sleep(wait);
            continue;
          }
          throw new Error(`Groq LLM error: ${res.status} ${res.statusText} ${t}`);
        }

        const data = await res.json();
        const content = data?.choices?.[0]?.message?.content || '{}';
        let obj;
        try {
          obj = JSON.parse(content);
        } catch {
          const s = content.indexOf('{');
          const e = content.lastIndexOf('}');
          obj = JSON.parse(content.slice(s, e + 1));
        }

        // Support either flat or {incident: {...}}
        const o = obj.incident ? obj.incident : obj;

        // Standardize output: Ensure strings for UI compatibility
        const ensureString = (val) => {
          if (Array.isArray(val)) return val.join(', ');
          return (val || '').toString();
        };

        return {
          type: (o.type || '').toString().toLowerCase(),
          urgency: (o.urgency || o.severity || 'medium').toString().toLowerCase(),
          description: ensureString(o.description || o.triage_summary || 'Voice SOS - No description.'),
          locationText: ensureString(o.locationText || o.location_text || ''),
          hospital: ensureString(o.hospital || ''),
          bloodGroup: ensureString(o.bloodGroup || o.blood_group || ''),
          units: Number(o.units || 0),
          language: (o.language || 'en').toString().toLowerCase(),
          alertMessage: ensureString(o.alertMessage || o.alert_message || o.symptoms || ''),
          symptoms: ensureString(o.symptoms || ''),
          specialty: ensureString(o.specialty || ''),
          // Optional passthroughs
          lat: toNumOrNull(o.lat),
          lng: toNumOrNull(o.lng),
          addressName: ensureString(o.addressName || o.address_name || '')
        };
      } catch (e) {
        lastErr = e;
        if (attempt >= RETRIES) console.warn('LLM attempt failed:', e.message);
      }
    }
  }
  console.warn('LLM failed, using fallback parser.');
  return fallbackParse(transcript);
}

// Simple fallback parse if LLM fails or disabled
function fallbackParse(transcript) {
  const bgMatch = (transcript.match(/\b(AB|A|B|O)[+-]\b/i) || [''])[0].toUpperCase();
  const unitsMatch = transcript.match(/\b(\d{1,2})\s*(unit|units|bag|bags)\b/i);
  const urgency = /\b(bleeding|behosh|serious|emergency|turant|immediate|accident|fire|aag)\b/i.test(transcript)
    ? 'high' : 'medium';
  return {
    type: bgMatch ? 'blood' : 'emergency',
    description: transcript.slice(0, 120) || 'Voice SOS - No description.',
    bloodGroup: bgMatch || '',
    urgency,
    locationText: '',
    units: unitsMatch ? parseInt(unitsMatch[1], 10) : (bgMatch ? 1 : 0),
    hospital: '',
    language: 'en',
    alertMessage: ''
  };
}

// ---------- Routes ----------
app.get('/health', (req, res) => res.json({ ok: true }));

// Optional: list Groq models for debugging
app.get('/debug/models', async (req, res) => {
  try {
    const f = await getFetch();
    const r = await f('https://api.groq.com/openai/v1/models', {
      headers: { Authorization: `Bearer ${GROQ_API_KEY}` }
    });
    const js = await r.json();
    res.json({
      available_whisper: (js.data || []).map(m => m.id).filter(id => /whisper/i.test(id)),
      all: (js.data || []).map(m => m.id)
    });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// Twilio IVR entrypoint
app.post('/voice_sos', (req, res) => {
  console.log('--- /voice_sos ---');
  const from = req.body.From || 'Unknown';
  console.log(`Incoming call from: ${from} (${req.body.FromCity || 'Unknown City'})`);

  const response = new twiml.VoiceResponse();
  response.say('Welcome to MedSync AI Assistant. Please state your emergency or consultation request after the beep. Press star when finished.');
  response.record({
    action: '/recording_complete',
    recordingStatusCallback: `/handle_recording?From=${encodeURIComponent(from)}`,
    recordingStatusCallbackEvent: ['completed'],
    finishOnKey: '*',
    playBeep: true,
    trim: 'do-not-trim',
    timeout: 10,
    maxLength: 120
  });
  res.type('text/xml').send(response.toString());
});

// Small “thank you” TwiML after the caller finishes
app.post('/recording_complete', (req, res) => {
  console.log('--- /recording_complete ---');
  const response = new twiml.VoiceResponse();
  response.say('Thank you. Your request is being shared with MedSync doctors. Goodbye.');
  response.hangup();
  res.type('text/xml').send(response.toString());
});

app.post('/ai/chat', async (req, res) => {
  try {
    const { messages, model, max_tokens, temperature, stream, chat_template_kwargs } = req.body;

    if (!Array.isArray(messages) || messages.length === 0) {
      return res.status(400).json({ error: 'The request body must include a non-empty messages array.' });
    }

    const ollamaModel = model || OLLAMA_DEFAULT_MODEL;

    const payload = {
      model: ollamaModel,
      messages: messages,
      max_tokens: max_tokens ?? 500,
      temperature: temperature ?? 0.7,
      stream: stream ?? false,
    };

    const responseData = await callOllamaServe(payload);
    return res.json(responseData);
  } catch (error) {
    console.error('/ai/chat error:', error.message || error);
    return res.status(502).json({ error: error.message || 'Ollama proxy failed' });
  }
});

// Handle Twilio recording callback (background)
app.post('/handle_recording', async (req, res) => {
  console.log('--- /handle_recording (background) ---');
  // Debug: Log params to see what Twilio is actually sending
  // console.log('Body:', req.body);
  // console.log('Query:', req.query);

  const { RecordingUrl, RecordingStatus, CallSid, FromCity, FromState, FromZip, FromCountry } = req.body;

  // Extract number from priority: Query Param > Request Body > Default
  const From = req.query.From || req.body.From || '';

  console.log(`[EVENT] Status: ${RecordingStatus} | CallSid: ${CallSid} | Caller: ${From || 'Unknown'}`);

  if (RecordingStatus && RecordingStatus !== 'completed') {
    return res.status(200).send('Ignored');
  }
  if (!RecordingUrl) return res.status(400).send('No Recording URL');

  let audioFilePath;
  try {
    console.log('Downloading audio from Twilio...');
    audioFilePath = await downloadTwilioRecording(RecordingUrl);

    console.log('Transcribing via Groq STT...');
    const transcript = await groqTranscribe(audioFilePath);
    console.log(`Transcript: "${transcript}"`);

    console.log('Analyzing and Triage via LLM...');
    const structured = await oneShotAnalysis(transcript, From);

    // If descriptionEn wasn't provided by LLM, force translate
    if (!structured.descriptionEn || structured.language !== 'en') {
      console.log('Translating to English...');
      structured.descriptionEn = await translateToEnglish(structured.description || transcript);
    }

    await pushToFirebase(structured, {
      caller: From,
      callSid: CallSid,
      city: FromCity,
      state: FromState,
      zip: FromZip,
      country: FromCountry,
      transcriptEn: structured.descriptionEn
    });

  } catch (error) {
    console.error('🚨 Pipeline error:', error);
  } finally {
    if (audioFilePath && fs.existsSync(audioFilePath)) {
      fs.unlinkSync(audioFilePath);
    }
  }
  res.status(200).send('OK');
});

// ---------- Server start ----------
const PORT = 3000;
app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
  console.log('Ready for Twilio calls!');
});