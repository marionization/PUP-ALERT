// Asks Sightengine how likely an image is AI-generated (0 to 1).
async function detectAi(bytes, apiUser, apiSecret, fetchImpl = fetch) {
  const form = new FormData();
  form.append("media", new Blob([bytes]), "photo.jpg");
  form.append("models", "genai");
  form.append("api_user", apiUser);
  form.append("api_secret", apiSecret);

  const res = await fetchImpl("https://api.sightengine.com/1.0/check.json", {
    method: "POST",
    body: form,
    signal: AbortSignal.timeout(15000),
  });
  const body = await res.json();
  const score = body?.type?.ai_generated;
  if (!res.ok || body.status !== "success" || typeof score !== "number") {
    throw new Error(body?.error?.message || "AI detection failed");
  }
  return score;
}

module.exports = { detectAi };
