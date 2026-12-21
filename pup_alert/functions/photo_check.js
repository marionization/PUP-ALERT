// Asks Gemini whether a photo shows a real campus problem. The API key stays here.
const MODELS = ["gemini-flash-latest", "gemini-3.5-flash-lite"];
const CATEGORIES = ["Facilities", "Maintenance", "Safety", "Cleanliness", "Equipment"];

const responseSchema = {
  type: "OBJECT",
  properties: {
    sceneDescription: { type: "STRING" },
    showsCampusIssue: { type: "BOOLEAN" },
    isInappropriate: { type: "BOOLEAN" },
    suggestedCategory: { type: "STRING", enum: CATEGORIES },
    feedback: { type: "STRING" },
  },
  required: ["sceneDescription", "showsCampusIssue", "isInappropriate", "suggestedCategory", "feedback"],
};

const buildPrompt = ({ title, category, description }) => `You verify photos attached to campus incident reports for PUP-ALERT (Polytechnic University of the Philippines).

Report details:
- Title: "${title}"
- Selected category: "${category}"
- Description: "${description}"

Look at the photo carefully and answer each field honestly. Fill in the description fields first, then decide.

INCIDENT CHECK:
- showsCampusIssue is true if the photo shows a real physical place or object with an issue that could fall under Facilities, Maintenance, Safety, Cleanliness, or Equipment (e.g. broken furniture, leaks, trash, damaged walls/floors, broken devices, hazards). Be reasonable: a hallway, classroom or restroom with a visible problem counts.
- isInappropriate is true for memes, cartoons/anime, screenshots, video games, pets, food, blank/black frames, or explicit content.

suggestedCategory must be exactly one of: Facilities, Maintenance, Safety, Cleanliness, Equipment.
feedback: 1-2 friendly sentences for the student explaining what was found and, if no problem is visible, what to retake.
`;

async function checkPhoto(input, apiKey, fetchImpl = fetch) {
  const body = JSON.stringify({
    contents: [{
      parts: [
        { inline_data: { mime_type: input.mimeType, data: input.image } },
        { text: buildPrompt(input) },
      ],
    }],
    generationConfig: { temperature: 0, responseMimeType: "application/json", responseSchema },
  });

  let status;
  for (const model of MODELS) {
    const res = await fetchImpl(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
        body,
        signal: AbortSignal.timeout(20000),
      }
    );
    status = res.status;
    if (!res.ok) continue;
    const data = await res.json();
    const text = (data.candidates?.[0]?.content?.parts ?? [])
      .filter((p) => !p.thought && p.text)
      .map((p) => p.text)
      .join("")
      .replace(/```(json)?/g, "")
      .trim();
    if (text) return { model, result: JSON.parse(text) };
  }
  throw new Error(`Gemini HTTP ${status}`);
}

module.exports = { checkPhoto };
