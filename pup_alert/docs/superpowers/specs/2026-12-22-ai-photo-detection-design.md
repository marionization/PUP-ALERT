# AI-generated photo detection (Sightengine)

**Intent:** flag report photos that look AI-generated so admins can review them.

**Approaches considered:** Sightengine API (chosen: works on every phone, free tier);
self-hosting lynote-ai/ai-image-detector (server to maintain, modest accuracy);
on-device model (no ready, clearly licensed mobile model found in a quick search).

**Design**
- The app sends each picked photo once to the `checkAiImage` callable function.
- The function calls Sightengine (`genai`); the API keys stay in Firebase secrets.
- Score >= 0.5: the student sees a warning, and admins see the report flagged.
- Never blocks. If the check fails, reporting works as before (score not stored).
- The existing Gemini/on-device relevance check is unchanged.

**Non-goals:** video, automatic rejection, checking old reports.

**Known limit:** the app writes the score, so a modified app could omit it.
