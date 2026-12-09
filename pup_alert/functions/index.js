const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");
const crypto = require("crypto");

admin.initializeApp();
const db = admin.firestore();
const BREVO_USER = defineSecret("BREVO_USER");
const BREVO_SMTP_KEY = defineSecret("BREVO_SMTP_KEY");
const SENDER_EMAIL = defineSecret("SENDER_EMAIL");

const hashCode = (uid, code) =>
  crypto.createHash("sha256").update(`${uid}:${code}`).digest("hex");

exports.sendEmailOtp = onCall(
  { secrets: [BREVO_USER, BREVO_SMTP_KEY, SENDER_EMAIL] },
  async (req) => {
    if (!req.auth) throw new HttpsError("unauthenticated", "Sign in first.");
    const uid = req.auth.uid;
    const email = req.auth.token.email;
    if (!email) throw new HttpsError("failed-precondition", "No email on account.");

    const ref = db.collection("emailOtps").doc(uid);
    const existing = await ref.get();
    if (existing.exists && Date.now() - existing.data().createdAt < 60000) {
      throw new HttpsError("resource-exhausted", "Wait a minute before resending.");
    }

    const code = crypto.randomInt(100000, 1000000).toString();
    await ref.set({
      hash: hashCode(uid, code),
      createdAt: Date.now(),
      expiresAt: Date.now() + 5 * 60 * 1000,
      attempts: 0,
    });

    const transporter = nodemailer.createTransport({
      host: "smtp-relay.brevo.com",
      port: 587,
      auth: { user: BREVO_USER.value(), pass: BREVO_SMTP_KEY.value() },
    });
    await transporter.sendMail({
      from: `PUP-ALERT <${SENDER_EMAIL.value()}>`,
      to: email,
      subject: "Your PUP-ALERT verification code",
      text: `Your verification code is ${code}. It expires in 5 minutes. If you didn't request this, ignore this email.`,
    });
    return { sent: true };
  }
);

exports.verifyEmailOtp = onCall(async (req) => {
  if (!req.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  const uid = req.auth.uid;
  const code = String(req.data.code || "");
  const ref = db.collection("emailOtps").doc(uid);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError("not-found", "Request a new code.");

  const d = snap.data();
  if (Date.now() > d.expiresAt || d.attempts >= 5) {
    await ref.delete();
    throw new HttpsError("deadline-exceeded", "Code expired. Request a new one.");
  }

  const ok = crypto.timingSafeEqual(
    Buffer.from(hashCode(uid, code)),
    Buffer.from(d.hash)
  );
  if (!ok) {
    await ref.update({ attempts: admin.firestore.FieldValue.increment(1) });
    throw new HttpsError("invalid-argument", "Wrong code.");
  }
  await ref.delete();
  return { verified: true };
});