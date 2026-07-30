# MedSync Catalyst Migration Plan

This document is the exact implementation plan for moving MedSync's AI layer and backend routing to Zoho Catalyst, replacing the current LM Studio dependency and any ngrok-exposed local backend.

## Scope

What this migration does:

- Moves AI triage and AI chat to Catalyst QuickML LLM Serving.
- Adds a Catalyst Function layer as the secure backend proxy.
- Exposes the backend through Catalyst API Gateway instead of ngrok.
- Adds a Catalyst Pipelines CI/CD flow for automated deployment.

What this migration does not do in phase 1:

- It does not replace Firebase Auth or Firestore yet.
- It does not rewrite the Flutter UI.
- It does not remove every non-Catalyst dependency from the app.

That is intentional. The current codebase is already tightly coupled to Firebase for auth and data, so the safest path is:

1. Move AI and backend endpoints to Catalyst.
2. Keep Firebase for auth/data.
3. Migrate Firebase later only if you still want a full platform replacement.

---

## Current State Of This Repo

### AI and backend entry points in the codebase

- `lib/services/ai_service.dart`
  - Sends chat/completions requests directly to LM Studio.
- `lib/utils/constants.dart`
  - Hardcodes the LM Studio base URL and endpoint paths.
- `lib/screens/triage_chat_screen.dart`
  - Calls the AI triage flow.
- `lib/screens/doctor_list_screen.dart`
  - Uses the triage output to guide doctor selection.

### Backend-like infrastructure already in use

- Firebase Auth
- Cloud Firestore
- Local notification/session logic in Flutter

### External backend

- No ngrok configuration exists in this repo.
- If you have a Node/Python backend exposed through ngrok, it is outside this checkout and should be moved into Catalyst Functions or AppSail.

---

## Target Architecture

### Final flow

Flutter app -> Catalyst API Gateway -> Catalyst Function -> QuickML LLM Serving

Optional:

Flutter app -> Catalyst API Gateway -> Catalyst Function -> Firestore/Firebase integration

### Recommended resource split

- `Functions` for the AI proxy and any small backend endpoints.
- `API Gateway` for routing, throttling, and public endpoints.
- `QuickML LLM Serving` for hosted model inference.
- `Pipelines` for Git-based CI/CD.

### Recommended model choice

For MedSync, start with a text reasoning model such as:

- `Qwen 2.5 - 14B Instruct`

Reason:

- Better general reasoning than a small local model.
- More suitable for structured triage output.
- Hosted in Catalyst, so you do not need LM Studio or ngrok.

---

## Budget Plan

You said you have `250$` credits. Based on the current Catalyst pricing page:

- QuickML LLM input tokens are billed at roughly `US$0.2 / million tokens`.
- QuickML LLM output tokens are billed at roughly `US$0.4 / million tokens`.

That means your budget is very comfortable for:

- Development testing
- Internal QA
- A pilot rollout

Practical guidance:

- Keep triage responses capped at `256-384` tokens.
- Keep general chat capped at `384-512` tokens.
- Keep temperature low for triage, usually `0.2` to `0.4`.
- Truncate conversation history aggressively, which this app already does.

Budget rule:

- Do not spend the credits on large uncontrolled chats.
- Route only the triage and medical assistant traffic through QuickML.

If you later add RAG or longer knowledge-base prompts, expect higher token usage.

---

## Phase 1. Create The Catalyst Project

### In the Catalyst website

1. Log in to the Catalyst console.
2. Create a new Catalyst project for MedSync.
3. Choose the data center that matches your deployment region.
4. For this app, prefer `IN` if your users are primarily in India.
5. Name the project something stable, for example:
   - `medsync-prod`
   - `medsync-dev`

### Why this matters

- QuickML and backend resources will live inside this project.
- Pipelines will deploy into this project.

---

## Phase 2. Create The QuickML AI Deployment

### In the Catalyst website

1. Open the Catalyst project.
2. Go to the `QuickML` or `Generative AI` area.
3. Open `LLM Serving`.
4. Create a new LLM deployment.
5. Select the model:
   - `Qwen 2.5 - 14B Instruct`
6. Configure the parameters:
   - Temperature: `0.2` for triage, `0.3-0.4` for general chat
   - Top-K: `40` if available
   - Top-P: `0.9`
   - Max Tokens: `256` for triage, `384-512` for chat
7. Add a medical safety instruction prompt.
8. Save and deploy the model.
9. Open the `View API` panel.
10. Copy:
    - The endpoint URL
    - The OAuth scope requirement
    - Any headers or auth details shown by QuickML

### Recommended system instruction

Use a safety-focused prompt like this in the QuickML instructions field:

- You are a medical triage assistant.
- You must not claim certainty.
- You must give concise, structured guidance.
- You must recommend emergency care for red-flag symptoms.
- You must return JSON when the client asks for JSON.

### Important note

QuickML LLM Serving exposes REST endpoints and uses OAuth-based access control. Do not put any secret OAuth token inside the Flutter client.

---

## Phase 3. Build The Catalyst Backend Function

### Goal

Create one secure backend function that:

- Receives triage/chat requests from Flutter
- Calls the QuickML endpoint server-side
- Normalizes the model response
- Returns a stable JSON shape to the app

### In the Catalyst website

1. Open `Functions`.
2. Create a new function.
3. Choose a server-side function type suitable for REST APIs.
4. Use Node.js unless your team prefers another supported runtime.
5. Name it something like:
   - `ai-triage`
   - `ai-chat`
   - `medsync-ai-proxy`
6. Make sure it is set up as a Basic I/O style API function.
7. Add environment variables for the function:
   - `QUICKML_ENDPOINT_URL`
   - `QUICKML_ACCESS_TOKEN`
   - `QUICKML_MODEL_NAME`
   - `MEDSYNC_ENV`

### Backend responsibilities

The function should:

1. Validate the input payload.
2. Decide whether the request is:
   - triage
   - chat
   - consultation suggestion
3. Build the model prompt.
4. Call the QuickML LLM Serving endpoint.
5. Parse the model output.
6. Convert the response into the app's existing JSON schema.
7. Return a consistent response, even when the model output is imperfect.

### Suggested backend contract

#### Request

```json
{
  "mode": "triage",
  "messages": [
    {"role": "user", "content": "I have a fever"}
  ],
  "symptoms": "fever and cough",
  "age": 31,
  "history": "asthma",
  "forceComplete": false
}
```

#### Response

```json
{
  "status": "complete",
  "summary": "Possible viral illness with monitoring advice.",
  "specialization": "General Physician",
  "priority": "green",
  "recommendation": "Rest, hydrate, and see a doctor if symptoms worsen.",
  "question": null
}
```

### Recommended backend logic

- If the request is triage:
  - Return `continue` until enough symptoms are collected.
  - Return `complete` after a short number of turns.
- If the request is general chat:
  - Return a concise medical assistant answer.
- If the response is not valid JSON:
  - Fallback to a safe default response.

### Security recommendation

Use the backend function as the only place that knows the QuickML credentials.

Do not:

- Put the QuickML token in Flutter.
- Call QuickML directly from Flutter for production.
- Expose the backend function without any protection if this will carry patient data.

---

## Phase 4. Create API Gateway Routes

### In the Catalyst website

1. Open `API Gateway`.
2. Enable API Gateway for the project if it is not already enabled.
3. Create routes for your function.
4. Add a route for triage, for example:
   - `POST /api/ai/triage`
5. Add a route for general chat, for example:
   - `POST /api/ai/chat`
6. Map each route to the backend function.
7. Turn on throttling so a single client cannot spam the model.
8. Enable authentication if you are ready to use it.

### Suggested API design

- `POST /api/ai/triage`
  - Used by `TriageChatScreen`
- `POST /api/ai/chat`
  - Used by general assistant screens
- `POST /api/ai/consultation`
  - Optional, if you keep the remedy/medicine response separate

### CORS

If you host the Flutter web build later, enable CORS for the web client domain.

---

## Phase 5. Add Catalyst Environment Configuration

### In the Catalyst website

1. Open the function or project environment settings.
2. Add the following environment values:
   - `QUICKML_ENDPOINT_URL`
   - `QUICKML_ACCESS_TOKEN`
   - `QUICKML_MODEL_NAME`
   - `MEDSYNC_API_MODE=prod`

### Recommendation

Use separate values for:

- Development
- Staging
- Production

Do not reuse the same long-lived token everywhere if Catalyst lets you isolate environments.

---

## Phase 6. Update The Flutter App

### Files to change

- `lib/utils/constants.dart`
- `lib/services/ai_service.dart`
- `lib/screens/triage_chat_screen.dart`
- `lib/screens/doctor_list_screen.dart`
- `README.md`
- Optionally add `.env.example`

### What to remove

- Remove LM Studio base URLs.
- Remove all direct calls to the local `/v1/chat/completions` endpoint.
- Remove ngrok-related assumptions if they exist outside this repo.

### What to add

Use a Catalyst backend base URL such as:

- `https://<your-api-gateway-domain>/api/ai`

### Flutter environment variables

Use `.env` or a config file for:

- `CATALYST_AI_BASE_URL`
- `CATALYST_ENV`

Do not store production secrets in the app.

### AI service refactor

Change `AIService` so it:

1. Posts to the Catalyst API Gateway URL.
2. Sends the same request data it already builds today.
3. Accepts the normalized JSON from the Catalyst function.
4. Keeps the current screen flows unchanged.

### Keep the existing UX flow

The screens already expect:

- `continue`
- `complete`
- `priority`
- `specialization`
- `recommendation`

So the Catalyst backend should return the same shape and the Flutter UI should barely change.

---

## Phase 7. Test The Backend Before You Touch The App

### Console tests

Test the function in Catalyst before wiring Flutter to it.

1. Use the function test panel if available.
2. Send a sample triage payload.
3. Confirm the JSON response shape.
4. Test a valid emergency case.
5. Test a benign case.
6. Test malformed input.
7. Test a very long message history.

### Expected results

- Emergency symptoms should return `red`.
- Mild symptoms should return `green`.
- Moderate symptoms should return `yellow`.
- The response should always be valid JSON.

### Red-flag test cases

Make sure these always trigger urgent guidance:

- Chest pain
- Breathing difficulty
- Stroke-like symptoms
- Heavy bleeding
- Loss of consciousness

---

## Phase 8. Update The Flutter Code Paths

### `lib/services/ai_service.dart`

Replace the LM Studio HTTP call with the Catalyst function call.

### `lib/utils/constants.dart`

Replace:

- `lmStudioBaseUrl`
- `lmStudioV1ChatCompletions`

with:

- `catalystApiBaseUrl`

### Triage screen flow

Keep the current triage flow:

- collect symptoms
- call AI
- save triage result
- navigate to doctor list

### Chat flow

If you keep the general AI chat screen, point it to the same backend service.

---

## Phase 9. Set Up Catalyst Pipelines

This is the CI/CD piece that replaces manual deploys and helps you avoid repeated console clicks.

### In the Catalyst website

1. Open `Pipelines`.
2. Create a new pipeline.
3. Connect your Git repository.
4. Use your GitHub repository containing this app.
5. Set the pipeline trigger to your main branch.
6. Add stages in this order:
   - Install dependencies
   - Run analyzer/tests
   - Deploy Catalyst resources
7. Save the pipeline.

### Suggested pipeline stages

#### Stage 1: Validate

- `flutter pub get`
- `flutter analyze`
- `flutter test`

#### Stage 2: Backend deploy

- Deploy Catalyst Functions
- Deploy API Gateway rules

#### Stage 3: Optional frontend deploy

Only if you later host the Flutter web build in Catalyst Web Client Hosting.

### Important note

This repo is primarily a mobile Flutter app. So:

- Catalyst Pipelines should definitely deploy the backend.
- If you want web hosting, add a separate web-client deployment step.
- Mobile app release to Play Store/App Store should still happen through your normal mobile release pipeline.

---

## Phase 10. CLI Workflow

Since you already have Catalyst CLI installed, use it for local iteration and deploys.

### Login

```bash
catalyst login
```

If browser-based login is not convenient:

```bash
catalyst login --no-localhost
```

### Check account

```bash
catalyst whoami
```

### Select the project

```bash
catalyst project:list
catalyst project:use <project_id>
```

### Initialize resources

If the project directory is not already initialized:

```bash
catalyst init
```

Then add the needed resources:

```bash
catalyst functions:setup
catalyst functions:add
catalyst apig:enable
```

### Deploy

```bash
catalyst deploy
```

### Deploy only specific resources

If you want to deploy only backend resources:

```bash
catalyst deploy functions
catalyst deploy apig
```

### Local testing

Use local serving/testing where applicable before deploying.

---

## Phase 11. Rollout Order

Use this order so you do not break the whole app at once.

1. Create the Catalyst project.
2. Create QuickML deployment.
3. Create the Catalyst function proxy.
4. Test the function in Catalyst.
5. Add API Gateway routes.
6. Point Flutter `AIService` to Catalyst.
7. Verify triage end-to-end.
8. Verify doctor recommendation flow.
9. Verify chat flow.
10. Turn off the LM Studio dependency.
11. Only then remove any old ngrok references in external backend code.

---

## Phase 12. Acceptance Checklist

The migration is done when all of these are true:

- Triage works without LM Studio running locally.
- The Flutter app never calls `localhost`, `127.0.0.1`, or your LAN LM Studio address.
- API traffic goes through Catalyst API Gateway.
- QuickML LLM Serving is the only AI inference backend.
- The function returns stable JSON on success and failure.
- The app still routes triage results into doctor selection.
- `flutter analyze` is clean.
- The Catalyst pipeline can deploy from Git.

---

## Cost Control Checklist

To keep the `250$` credits safe:

- Keep triage max tokens low.
- Keep general chat short.
- Truncate long histories.
- Limit test runs in the console.
- Use the Catalyst function as a proxy to enforce limits.
- Add throttling in API Gateway.

Practical target:

- Triage: `256` max tokens
- Chat: `384` max tokens
- Temperature: `0.2-0.4`

---

## Recommended File Changes In This Repo

### Update

- `lib/services/ai_service.dart`
- `lib/utils/constants.dart`
- `lib/screens/triage_chat_screen.dart`
- `lib/screens/doctor_list_screen.dart`
- `README.md`

### Add

- `.env.example`
- `catalyst-pipelines.yaml`

### Optional future additions

- `backend/` or `catalyst/` function source folder
- API request/response DTOs

---

## Suggested Implementation Sequence

If you want the safest execution order, do it exactly like this:

1. Create the Catalyst project.
2. Create QuickML LLM Serving with the chosen model.
3. Create one Catalyst Function to proxy AI requests.
4. Add API Gateway route(s).
5. Test with curl/Postman.
6. Refactor Flutter `AIService`.
7. Run the app and verify triage.
8. Add Catalyst Pipelines.
9. Remove LM Studio constants and README mentions.
10. Remove any leftover ngrok usage in external backend code.

---

## Official Docs Used

- Functions: https://docs.catalyst.zoho.com/en/serverless/help/functions/introduction/
- API Gateway: https://docs.catalyst.zoho.com/en/cloud-scale/help/api-gateway/introduction/
- QuickML LLM Serving: https://docs.catalyst.zoho.com/en/quickml/help/generative-ai/llm-serving/
- QuickML pipeline endpoints: https://docs.catalyst.zoho.com/en/quickml/help/pipeline-endpoints/
- Catalyst deploy resources: https://docs.catalyst.zoho.com/en/cli/v1/deploy-resources/introduction/
- Catalyst deploy all resources: https://docs.catalyst.zoho.com/en/cli/v1/deploy-resources/deploy-all-resources/
- Catalyst CLI login: https://docs.catalyst.zoho.com/en/cli/v1/login/login-from-cli/
- Catalyst CLI command reference: https://docs.catalyst.zoho.com/en/cli/v1/cli-command-reference/
- Catalyst Pipelines: https://docs.catalyst.zoho.com/en/pipelines/help/pipelines/introduction/
- Create a Pipeline: https://docs.catalyst.zoho.com/en/pipelines/help/pipelines/create-a-pipeline/
- QuickML pricing: https://catalyst.zoho.com/pricing.html

