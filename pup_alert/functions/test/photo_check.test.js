const test = require("node:test");
const assert = require("node:assert");
const { checkPhoto } = require("../photo_check");

const input = { image: "eA==", mimeType: "image/png", title: "Leak", category: "Maintenance", description: "Pipe leak" };
const answer = { showsCampusIssue: true, isInappropriate: false };
const ok = {
  ok: true,
  status: 200,
  json: async () => ({ candidates: [{ content: { parts: [{ text: JSON.stringify(answer) }] } }] }),
};

test("sends the photo with the key in a header and returns the answer", async () => {
  let sent;
  const out = await checkPhoto(input, "KEY", async (url, opts) => ((sent = { url, opts }), ok));
  assert.deepStrictEqual(out.result, answer);
  assert.strictEqual(sent.opts.headers["x-goog-api-key"], "KEY");
  assert.ok(!sent.url.includes("KEY"));
  const parts = JSON.parse(sent.opts.body).contents[0].parts;
  assert.strictEqual(parts[0].inline_data.data, "eA==");
  assert.match(parts[1].text, /Pipe leak/);
});

test("falls back to a second model, then throws if both fail", async () => {
  const urls = [];
  const out = await checkPhoto(input, "K", async (url) => {
    urls.push(url);
    return urls.length === 1 ? { ok: false, status: 404 } : ok;
  });
  assert.strictEqual(urls.length, 2);
  assert.strictEqual(out.model, "gemini-3.5-flash-lite");
  await assert.rejects(checkPhoto(input, "K", async () => ({ ok: false, status: 429 })));
});
