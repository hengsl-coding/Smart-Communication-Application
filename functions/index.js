/**
 * Trusted server-side alert submission (Chapter 4, Figure 4.4.1 and
 * Table 4.2.6.1).
 *
 * The elderly user's app creates one pending delivery per accepted caregiver
 * link at safety_events/{eventId}/deliveries/{caregiverLinkId}. This
 * function then:
 *   1. re-checks that the link is still accepted with the matching alert
 *      preference enabled;
 *   2. finds the caregiver's active registered devices with notifications
 *      enabled;
 *   3. sends the FCM notification and records Submitted or Failed.
 * Submission is never treated as acknowledgement; only the caregiver can
 * acknowledge, from the app.
 *
 * Deploying Cloud Functions needs the Firebase Blaze (pay-as-you-go) plan.
 * Without it, deliveries stay Pending and caregivers still see alerts live
 * while their app is open.
 */
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {logger} = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// Must be the same location as the Firestore database.
const REGION = "asia-southeast1";

const TITLES = {
  manualEmergency: (name) => `${name} needs help (SOS)`,
  fallEmergency: (name) => `Possible fall: ${name}`,
  safeZoneExit: (name) => `${name} has left the Safe Zone`,
  missedMedication: (name, detail) =>
    `${name} has not taken their medicine${detail ? ` (${detail})` : ""}`,
  medicineRunningLow: (name, detail) =>
    `${name} is running low on medicine${detail ? `: ${detail}` : ""}`,
  lowBattery: (name, detail) =>
    `${name}'s phone battery is low${detail ? ` (${detail})` : ""}`,
  noMovement: (name, detail) =>
    `${name}'s phone has not moved for ${detail || "several"} hours`,
  noCheckIn: (name, detail) =>
    `${name} has not checked in today${detail ? ` (by ${detail})` : ""}`,
  highHeartRate: (name, detail) =>
    `${name}'s watch measured a very high heart rate${detail ? ` (${detail})` : ""}`,
  lowBloodOxygen: (name, detail) =>
    `${name}'s watch measured low blood oxygen${detail ? ` (${detail})` : ""}`,
};

exports.submitSafetyAlert = onDocumentCreated(
  {document: "safety_events/{eventId}/deliveries/{caregiverLinkId}", region: REGION},
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;
    const delivery = snapshot.data();
    if (delivery.deliveryStatus !== "pending") return;

    const fail = (reason) => record(snapshot.ref, "failed", reason);

    const link = await db.doc(`caregiver_links/${event.params.caregiverLinkId}`).get();
    const isSafeZone = delivery.eventType === "safeZoneExit";
    if (!link.exists || link.data().status !== "accepted") {
      return fail("linkNotAccepted");
    }
    if (isSafeZone ? !link.data().safeZoneAlertEnabled : !link.data().emergencyAlertEnabled) {
      return fail("alertPreferenceDisabled");
    }

    const devices = await db
        .collection(`users/${delivery.caregiverUserId}/devices`)
        .where("isActive", "==", true)
        .where("notificationsEnabled", "==", true)
        .get();
    const tokens = devices.docs.map((d) => d.data().fcmToken).filter(Boolean);
    if (tokens.length === 0) return fail("noActiveDevice");

    const title = (TITLES[delivery.eventType] || TITLES.manualEmergency)(
        delivery.elderlyName, delivery.detail);
    const message = (to) => ({
      tokens: to,
      notification: {
        title,
        body: "Open the app to see the details and acknowledge. / " +
          "Buka aplikasi untuk melihat butiran dan mengakui.",
      },
      data: {
        eventId: event.params.eventId,
        caregiverLinkId: event.params.caregiverLinkId,
        eventType: delivery.eventType,
      },
      android: {
        priority: "high",
        notification: {channelId: "safety_alerts"},
      },
    });
    const response = await sendWithRetries(tokens, message, snapshot.ref);

    // Tokens FCM no longer accepts are marked inactive.
    await Promise.all(response.responses.map((r, i) => {
      const code = r.error && r.error.code;
      if (code === "messaging/registration-token-not-registered" ||
          code === "messaging/invalid-registration-token") {
        return devices.docs[i].ref.update({isActive: false});
      }
      return null;
    }));

    if (response.successCount > 0) return record(snapshot.ref, "submitted");
    return fail(response.responses[0].error?.code || "sendFailed");
  },
);

/** FCM errors worth trying again: the service was briefly unavailable. */
const TEMPORARY = new Set([
  "messaging/internal-error",
  "messaging/server-unavailable",
  "messaging/unavailable",
  "messaging/quota-exceeded",
  "messaging/message-rate-exceeded",
]);

/** Tries this many times in all, waiting longer each time. */
const MAX_ATTEMPTS = 3;

/**
 * Sends to [tokens], trying the ones that failed for a temporary reason
 * again (up to MAX_ATTEMPTS, 2 s then 4 s apart), but only while the alert
 * is still open and unacknowledged. Returns the combined result, one
 * response per token in the original order.
 */
async function sendWithRetries(tokens, message, ref) {
  const results = new Array(tokens.length);
  let pending = tokens.map((token, i) => ({token, i}));
  for (let attempt = 1; attempt <= MAX_ATTEMPTS && pending.length; attempt++) {
    if (attempt > 1) {
      await new Promise((r) => setTimeout(r, 1000 * 2 ** (attempt - 1)));
      const current = await ref.get();
      const data = current.exists ? current.data() : null;
      // Resolved or acknowledged meanwhile: no more pushes.
      if (!data || data.eventResolvedAt ||
          data.deliveryStatus === "acknowledged") break;
    }
    let response;
    try {
      response = await admin.messaging().sendEachForMulticast(
          message(pending.map((p) => p.token)));
    } catch (e) {
      // The whole request failed (e.g. network): every token is retried.
      logger.warn(`Push attempt ${attempt} failed: ${e.message}`);
      for (const p of pending) {
        results[p.i] = {success: false, error: {code: "messaging/unavailable"}};
      }
      continue;
    }
    const retry = [];
    response.responses.forEach((r, k) => {
      const p = pending[k];
      results[p.i] = r;
      if (!r.success && TEMPORARY.has(r.error && r.error.code)) retry.push(p);
    });
    pending = retry;
  }
  return {
    successCount: results.filter((r) => r && r.success).length,
    responses: results.map((r) =>
      r || {success: false, error: {code: "sendFailed"}}),
  };
}

/** Records a submission result without ever overwriting Acknowledged. */
async function record(ref, status, failureReason = null) {
  const now = new Date().toISOString();
  await db.runTransaction(async (tx) => {
    const current = await tx.get(ref);
    if (!current.exists || current.data().deliveryStatus === "acknowledged") return;
    tx.update(ref, {
      deliveryStatus: status,
      failureReason,
      attemptCount: (current.data().attemptCount || 0) + 1,
      lastAttemptAt: now,
      updatedAt: now,
    });
  });
  logger.info(`Delivery ${ref.path}: ${status}${failureReason ? ` (${failureReason})` : ""}`);
}
