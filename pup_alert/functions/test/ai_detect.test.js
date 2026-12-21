const test = require("node:test");
const assert = require("node:assert");
const { detectAi } = require("../ai_detect");

const reply = (body, ok = true) => async () => ({ ok, json: async () => body });

test("returns the AI score and sends photo and keys", async () => {
  let sent;
  const score = await detectAi(Buffer.from("x"), "u", "s", async (url, opts) => {
    sent = { url, form: opts.body };
    return { ok: true, json: async () => ({ status: "success", type: { ai_generated: 0.93 } }) };
  });
  assert.strictEqual(score, 0.93);
  assert.match(sent.url, /sightengine\.com/);
  assert.strictEqual(sent.form.get("models"), "genai");
  assert.strictEqual(sent.form.get("api_user"), "u");
  assert.strictEqual(sent.form.get("api_secret"), "s");
  assert.ok(sent.form.get("media"));
});

test("throws on API failure or a missing score", async () => {
  const b = Buffer.from("x");
  await assert.rejects(detectAi(b, "u", "s", reply({ status: "failure" })));
  await assert.rejects(detectAi(b, "u", "s", reply({}, false)));
  await assert.rejects(detectAi(b, "u", "s", reply({ status: "success", type: {} })));
});
