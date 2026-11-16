/**
 * One-time codes (OTP) sent by email, for:
 *   - "register": verifying the email address of a new account;
 *   - "reset":    choosing a new password after "Forgot password";
 *   - "device":   the first sign-in on a phone not used before.
 *
 * The code is made and checked here, never on the phone: only its SHA-256
 * hash is stored (otp_codes, which no app can read or write), it expires
 * after 10 minutes, allows 5 wrong tries, and a new one can be asked for
 * after 60 seconds.
 *
 * Email goes out through a Gmail account with an App Password, kept as the
 * secrets GMAIL_USER and GMAIL_APP_PASSWORD (functions/.secret.local in the
 * emulator; `firebase functions:secrets:set` when deployed). Without them,
 * in the emulator, the code is written to the emulator log instead.
 */
const crypto = require("node:crypto");
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const {logger} = require("firebase-functions");
const admin = require("firebase-admin");
const {FieldValue} = require("firebase-admin/firestore");
const nodemailer = require("nodemailer");

const GMAIL_USER = defineSecret("GMAIL_USER");
const GMAIL_APP_PASSWORD = defineSecret("GMAIL_APP_PASSWORD");

const REGION = "asia-southeast1";
const PURPOSES = ["register", "reset", "device"];
const VALID_MS = 10 * 60 * 1000;
const RESEND_MS = 60 * 1000;
const MAX_TRIES = 5;

const db = () => admin.firestore();
const hash = (code, salt) =>
  crypto.createHash("sha256").update(`${salt}:${code}`).digest("hex");
const normaliseEmail = (email) => String(email || "").trim().toLowerCase();

/** The signed-in user, required for "register" and "device". */
function signedIn(request) {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  return request.auth;
}

/** The account for [purpose]: its uid and email, or null (reset only). */
async function accountFor(request, purpose, email) {
  if (purpose === "reset") {
    try {
      const user = await admin.auth().getUserByEmail(email);
      return {uid: user.uid, email: user.email};
    } catch (_) {
      return null; // Never reveal whether an email has an account.
    }
  }
  const auth = signedIn(request);
  return {uid: auth.uid, email: normaliseEmail(auth.token.email)};
}

async function sendEmail(to, code, purpose) {
  const subject = {
    register: "Your Smart Communication sign-up code",
    reset: "Your Smart Communication password reset code",
    device: "Your Smart Communication sign-in code",
  }[purpose];
  const user = GMAIL_USER.value();
  const pass = GMAIL_APP_PASSWORD.value();
  if (!user || !pass) {
    if (process.env.FUNCTIONS_EMULATOR === "true") {
      logger.info(`[emulator] ${purpose} code for ${to}: ${code}`);
      return;
    }
    throw new HttpsError("failed-precondition", "Email sending is not set up.");
  }
  const transport = nodemailer.createTransport({
    service: "gmail",
    auth: {user, pass},
  });
  await transport.sendMail({
    from: `Smart Communication <${user}>`,
    to,
    subject,
    text: `Your code is ${code}. It is valid for 10 minutes.\n\n` +
      "If you did not ask for it, you can ignore this email.",
    html: `<p>Your code is</p><p style="font-size:32px;font-weight:bold;` +
      `letter-spacing:6px">${code}</p><p>It is valid for 10 minutes.</p>` +
      "<p>If you did not ask for it, you can ignore this email.</p>",
  });
}

exports.requestOtp = onCall(
  {region: REGION, secrets: [GMAIL_USER, GMAIL_APP_PASSWORD]},
  async (request) => {
    const purpose = request.data?.purpose;
    if (!PURPOSES.includes(purpose)) {
      throw new HttpsError("invalid-argument", "Unknown purpose.");
    }
    const email = normaliseEmail(request.data?.email);
    const account = await accountFor(request, purpose, email);
    if (!account) return {sent: true}; // Same answer as for real accounts.

    const ref = db().doc(`otp_codes/${purpose}_${account.uid}`);
    const existing = await ref.get();
    const now = Date.now();
    if (existing.exists && now - existing.data().createdAt < RESEND_MS) {
      throw new HttpsError("resource-exhausted", "Wait before asking again.");
    }
    const code = String(crypto.randomInt(0, 1000000)).padStart(6, "0");
    const salt = crypto.randomBytes(16).toString("hex");
    await ref.set({
      uid: account.uid,
      purpose,
      salt,
      codeHash: hash(code, salt),
      createdAt: now,
      expiresAt: now + VALID_MS,
      tries: 0,
    });
    await sendEmail(account.email, code, purpose);
    return {sent: true};
  },
);

exports.verifyOtp = onCall({region: REGION}, async (request) => {
  const purpose = request.data?.purpose;
  if (!PURPOSES.includes(purpose)) {
    throw new HttpsError("invalid-argument", "Unknown purpose.");
  }
  const email = normaliseEmail(request.data?.email);
  const code = String(request.data?.code || "").trim();
  const account = await accountFor(request, purpose, email);
  const wrong = () => new HttpsError("permission-denied", "Wrong or expired code.");
  if (!account) throw wrong();

  const ref = db().doc(`otp_codes/${purpose}_${account.uid}`);
  const doc = await ref.get();
  if (!doc.exists) throw wrong();
  const otp = doc.data();
  if (Date.now() > otp.expiresAt || otp.tries >= MAX_TRIES) {
    await ref.delete();
    throw wrong();
  }
  if (hash(code, otp.salt) !== otp.codeHash) {
    await ref.update({tries: otp.tries + 1});
    throw wrong();
  }
  await ref.delete();

  if (purpose === "reset") {
    const password = String(request.data?.newPassword || "");
    if (password.length < 6) {
      throw new HttpsError("invalid-argument", "Password too short.");
    }
    await admin.auth().updateUser(account.uid, {password});
    return {ok: true};
  }
  if (purpose === "register") {
    await admin.auth().updateUser(account.uid, {emailVerified: true});
  }
  // The phone that verified (any purpose but reset) is trusted from now on.
  const deviceId = String(request.data?.deviceId || "");
  if (deviceId) {
    await db().doc(`trusted_devices/${account.uid}`).set(
      {deviceIds: FieldValue.arrayUnion(deviceId)},
      {merge: true},
    );
  }
  return {ok: true};
});
