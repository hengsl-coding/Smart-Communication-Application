// Security-rule tests (Chapter 4, Table 4.2.6.1). Run with `npm test`,
// which starts the Firestore emulator for a demo project (no login needed).
const {test, before, beforeEach, after} = require("node:test");
const fs = require("node:fs");
const path = require("node:path");
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const {doc, getDoc, setDoc, updateDoc, deleteDoc, collection, collectionGroup, getDocs, query, where} =
  require("firebase/firestore");

let env;

const ELDER = "elder1";
const CARER = "carer1";
const STRANGER = "stranger1";
const LINK = `${ELDER}_${CARER}`;

const db = (uid, email) =>
  env.authenticatedContext(uid, email ? {email} : {}).firestore();

function link(status, extra = {}) {
  return {
    linkId: LINK,
    elderlyUserId: ELDER,
    elderlyName: "Ah Kow",
    caregiverUserId: CARER,
    caregiverName: "Mei Ling",
    status,
    emergencyAlertEnabled: true,
    safeZoneAlertEnabled: true,
    ...extra,
  };
}

function delivery(extra = {}) {
  return {
    deliveryId: LINK,
    eventId: "e1",
    caregiverLinkId: LINK,
    caregiverUserId: CARER,
    elderlyUserId: ELDER,
    elderlyName: "Ah Kow",
    eventType: "manualEmergency",
    deliveryStatus: "pending",
    ...extra,
  };
}

/** Writes setup data with rules disabled. */
async function seed(data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    for (const [p, value] of Object.entries(data)) {
      await setDoc(doc(ctx.firestore(), p), value);
    }
  });
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-smart-communication",
    firestore: {rules: fs.readFileSync(path.join(__dirname, "..", "firestore.rules"), "utf8")},
  });
});

beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

test("users can only reach their own records", async () => {
  await seed({[`users/${ELDER}/trusted_contacts/c1`]: {name: "Mei Ling"}});
  await assertSucceeds(getDoc(doc(db(ELDER), `users/${ELDER}/trusted_contacts/c1`)));
  await assertFails(getDoc(doc(db(STRANGER), `users/${ELDER}/trusted_contacts/c1`)));
  await assertFails(getDoc(doc(db(CARER), `users/${ELDER}/trusted_contacts/c1`)));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), `users/${ELDER}`)));
});

test("profiles are private to their owner (FR5.6)", async () => {
  await seed({[`user_profiles/${ELDER}`]: {userId: ELDER, textSize: "large"}});
  await assertSucceeds(getDoc(doc(db(ELDER), `user_profiles/${ELDER}`)));
  await assertSucceeds(setDoc(doc(db(ELDER), `user_profiles/${ELDER}`), {userId: ELDER, highContrast: true}));
  await assertFails(getDoc(doc(db(CARER), `user_profiles/${ELDER}`)));
  await assertFails(setDoc(doc(db(STRANGER), `user_profiles/${ELDER}`), {userId: ELDER}));
});

test("directory: look up one email, never list, only publish your own", async () => {
  await seed({"user_directory/meiling@example.com": {userId: CARER, role: "caregiver"}});
  await assertSucceeds(getDoc(doc(db(ELDER), "user_directory/meiling@example.com")));
  await assertFails(getDocs(collection(db(ELDER), "user_directory")));
  await assertSucceeds(setDoc(doc(db(ELDER, "ahkow@example.com"), "user_directory/ahkow@example.com"),
    {userId: ELDER, name: "Ah Kow", role: "elderly"}));
  // Claiming someone else's email (to intercept invitations) is refused.
  await assertFails(setDoc(doc(db(STRANGER, "x@example.com"), "user_directory/meiling@example.com"),
    {userId: STRANGER, name: "X", role: "caregiver"}));
});

test("phone directory: one number at a time, only your own number and role", async () => {
  await seed({
    [`users/${ELDER}`]: {userId: ELDER, role: "elderly", phoneNumber: "+60123456789"},
    [`users/${CARER}`]: {userId: CARER, role: "caregiver", phoneNumber: "+60198765432"},
    [`users/${STRANGER}`]: {userId: STRANGER, role: "caregiver", phoneNumber: "+60135550000"},
  });
  const elder = db(ELDER);
  // Publishing the number in your own account details, with your role.
  await assertSucceeds(setDoc(doc(elder, "phone_directory/+60123456789"),
    {userId: ELDER, name: "Ah Kow", role: "elderly"}));
  // Anyone signed in can look one number up, never list them all.
  await assertSucceeds(getDoc(doc(db(CARER), "phone_directory/+60123456789")));
  await assertFails(getDocs(collection(db(CARER), "phone_directory")));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), "phone_directory/+60123456789")));
  // Not someone else's number, not another role, no extra fields.
  await assertFails(setDoc(doc(db(STRANGER), "phone_directory/+60123456789"),
    {userId: STRANGER, name: "X", role: "caregiver"}));
  await assertFails(setDoc(doc(db(STRANGER), "phone_directory/+60111112222"),
    {userId: STRANGER, name: "X", role: "caregiver"}));
  await assertFails(setDoc(doc(db(CARER), "phone_directory/+60198765432"),
    {userId: CARER, name: "Mei Ling", role: "elderly"}));
  await assertFails(setDoc(doc(db(CARER), "phone_directory/+60198765432"),
    {userId: CARER, name: "Mei Ling", role: "caregiver", email: "x@example.com"}));
  // Only the owner removes their entry.
  await assertFails(deleteDoc(doc(db(STRANGER), "phone_directory/+60123456789")));
  await assertSucceeds(deleteDoc(doc(elder, "phone_directory/+60123456789")));
});

test("the caregiver requests, and only the elderly user can approve", async () => {
  const carer = db(CARER);
  const elder = db(ELDER);
  // Only the caregiver creates the request, and only as pending.
  await assertFails(setDoc(doc(elder, `caregiver_links/${LINK}`), link("pending")));
  await assertFails(setDoc(doc(carer, `caregiver_links/${LINK}`), link("accepted")));
  await assertSucceeds(setDoc(doc(carer, `caregiver_links/${LINK}`), link("pending")));
  // The caregiver cannot approve their own request; strangers cannot either.
  await assertFails(updateDoc(doc(carer, `caregiver_links/${LINK}`), {status: "accepted"}));
  await assertFails(updateDoc(doc(db(STRANGER), `caregiver_links/${LINK}`), {status: "accepted"}));
  // The elderly user cannot rewrite who the link connects while approving.
  await assertFails(updateDoc(doc(elder, `caregiver_links/${LINK}`),
    {status: "accepted", caregiverName: "Someone"}));
  await assertFails(updateDoc(doc(elder, `caregiver_links/${LINK}`),
    {status: "accepted", elderlyPhone: "x".repeat(21)}));
  await assertSucceeds(updateDoc(doc(elder, `caregiver_links/${LINK}`),
    {status: "accepted", acceptedAt: "2030-01-01T09:00:00.000", trustedContactId: "c1",
      elderlyPhone: "+60123456789"}));
  // Only the elderly user shares their number; the caregiver cannot change it.
  await assertFails(updateDoc(doc(carer, `caregiver_links/${LINK}`), {elderlyPhone: "+60111111111"}));
  // The elderly user can update it later (a new number).
  await assertSucceeds(updateDoc(doc(elder, `caregiver_links/${LINK}`), {elderlyPhone: "+60122222222"}));
  await assertSucceeds(updateDoc(doc(carer, `caregiver_links/${LINK}`), {safeZoneAlertEnabled: false}));
  await assertFails(updateDoc(doc(carer, `caregiver_links/${LINK}`), {elderlyName: "Someone"}));
  // The elderly user removes the link; the caregiver may ask again later.
  await assertSucceeds(updateDoc(doc(elder, `caregiver_links/${LINK}`), {status: "revoked"}));
  await assertFails(updateDoc(doc(carer, `caregiver_links/${LINK}`), {status: "accepted"}));
  await assertSucceeds(updateDoc(doc(carer, `caregiver_links/${LINK}`), {status: "pending"}));
});

test("the elderly user can decline a request", async () => {
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {status: "rejected"}));
  await assertFails(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {status: "accepted"}));
});

test("the elderly user sets alert preferences only on an accepted link", async () => {
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertFails(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {emergencyAlertEnabled: false}));
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {emergencyAlertEnabled: false}));
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {safeZoneAlertEnabled: false}));
  // Not combined with anything else, e.g. renaming the caregiver.
  await assertFails(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`),
    {safeZoneAlertEnabled: true, caregiverName: "Someone"}));
  await assertFails(updateDoc(doc(db(STRANGER), `caregiver_links/${LINK}`), {safeZoneAlertEnabled: true}));
});

test("each side lists only its own links", async () => {
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertSucceeds(getDocs(query(collection(db(CARER), "caregiver_links"),
    where("caregiverUserId", "==", CARER))));
  await assertSucceeds(getDocs(query(collection(db(ELDER), "caregiver_links"),
    where("elderlyUserId", "==", ELDER))));
  await assertFails(getDocs(query(collection(db(STRANGER), "caregiver_links"),
    where("elderlyUserId", "==", ELDER))));
});

test("safety events are visible to accepted caregivers only", async () => {
  await seed({"safety_events/e1": {elderlyUserId: ELDER, eventType: "manualEmergency"}});
  await assertSucceeds(getDoc(doc(db(ELDER), "safety_events/e1")));
  await assertFails(getDoc(doc(db(CARER), "safety_events/e1")));
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  await assertSucceeds(getDoc(doc(db(CARER), "safety_events/e1")));
  await seed({[`caregiver_links/${LINK}`]: link("revoked")});
  await assertFails(getDoc(doc(db(CARER), "safety_events/e1")));
  await assertFails(setDoc(doc(db(STRANGER), "safety_events/e2"), {elderlyUserId: ELDER}));
});

test("deliveries: created pending for accepted links, acknowledged only by that caregiver", async () => {
  await seed({"safety_events/e1": {elderlyUserId: ELDER, eventType: "manualEmergency"}});
  const path = `safety_events/e1/deliveries/${LINK}`;

  // No delivery for a link that is not accepted.
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertFails(setDoc(doc(db(ELDER), path), delivery()));

  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  await assertFails(setDoc(doc(db(ELDER), path), delivery({deliveryStatus: "submitted"})));
  await assertSucceeds(setDoc(doc(db(ELDER), path), delivery()));

  // The elderly user lists their event's deliveries; the caregiver theirs.
  await assertSucceeds(getDocs(collection(db(ELDER), "safety_events/e1/deliveries")));
  await assertSucceeds(getDocs(query(collectionGroup(db(CARER), "deliveries"),
    where("caregiverUserId", "==", CARER))));
  await assertFails(getDocs(query(collectionGroup(db(STRANGER), "deliveries"),
    where("caregiverUserId", "==", CARER))));

  // Submission states belong to the Cloud Function, not to any app.
  await assertFails(updateDoc(doc(db(CARER), path), {deliveryStatus: "submitted"}));
  await assertFails(updateDoc(doc(db(ELDER), path), {deliveryStatus: "acknowledged"}));
  await assertFails(updateDoc(doc(db(STRANGER), path), {deliveryStatus: "acknowledged"}));
  await assertSucceeds(updateDoc(doc(db(CARER), path),
    {deliveryStatus: "acknowledged", acknowledgedAt: "2030-01-01T09:00:00", updatedAt: "2030-01-01T09:00:00"}));
  await assertSucceeds(updateDoc(doc(db(ELDER), path), {eventResolvedAt: "2030-01-01T09:05:00"}));
});

test("a revoked caregiver can no longer acknowledge", async () => {
  await seed({
    "safety_events/e1": {elderlyUserId: ELDER, eventType: "manualEmergency"},
    [`caregiver_links/${LINK}`]: link("revoked"),
    [`safety_events/e1/deliveries/${LINK}`]: delivery(),
  });
  await assertFails(updateDoc(doc(db(CARER), `safety_events/e1/deliveries/${LINK}`),
    {deliveryStatus: "acknowledged", acknowledgedAt: "x", updatedAt: "x"}));
});

test("the caregiver can remove the elderly user, and nothing else", async () => {
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  const ref = doc(db(CARER), `caregiver_links/${LINK}`);
  // Not by changing anything else at the same time.
  await assertFails(updateDoc(ref, {status: "revoked", revokedAt: "x", wellbeingSharingEnabled: true}));
  // A stranger cannot.
  await assertFails(updateDoc(doc(db(STRANGER), `caregiver_links/${LINK}`), {status: "revoked", revokedAt: "x"}));
  await assertSucceeds(updateDoc(ref, {status: "revoked", revokedAt: "x"}));
  // Removed: no more alerts to acknowledge.
  await seed({
    "safety_events/e1": {elderlyUserId: ELDER, eventType: "manualEmergency"},
    [`safety_events/e1/deliveries/${LINK}`]: delivery(),
  });
  await assertFails(updateDoc(doc(db(CARER), `safety_events/e1/deliveries/${LINK}`),
    {deliveryStatus: "acknowledged", acknowledgedAt: "x", updatedAt: "x"}));
});

function message(extra = {}) {
  return {
    messageId: "m1",
    linkId: LINK,
    senderUserId: ELDER,
    senderName: "Ah Kow",
    receiverUserId: CARER,
    messageText: "Hello Mei Ling",
    sentAt: "2030-01-01T09:00:00",
    deliveryStatus: "sent",
    isRead: false,
    readAt: null,
    viaVoice: false,
    ...extra,
  };
}

test("messages: only the two people of an accepted link", async () => {
  const path = `caregiver_links/${LINK}/chat_messages/m1`;

  // Not yet accepted: nobody can send.
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertFails(setDoc(doc(db(ELDER), path), message()));

  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  // No sending as someone else, to yourself, or an empty message.
  await assertFails(setDoc(doc(db(CARER), path), message()));
  await assertFails(setDoc(doc(db(ELDER), path), message({receiverUserId: ELDER})));
  await assertFails(setDoc(doc(db(ELDER), path), message({messageText: ""})));
  await assertFails(setDoc(doc(db(ELDER), path), message({isRead: true})));
  await assertFails(setDoc(doc(db(STRANGER), path),
    message({senderUserId: STRANGER})));
  await assertSucceeds(setDoc(doc(db(ELDER), path), message()));

  // Both read the conversation; a stranger cannot.
  const conversation = `caregiver_links/${LINK}/chat_messages`;
  await assertSucceeds(getDocs(collection(db(ELDER), conversation)));
  await assertSucceeds(getDocs(collection(db(CARER), conversation)));
  await assertFails(getDocs(collection(db(STRANGER), conversation)));
  await assertFails(getDoc(doc(db(STRANGER), path)));

  // Only the receiver marks it read; the text never changes.
  await assertFails(updateDoc(doc(db(ELDER), path), {isRead: true, readAt: "x", deliveryStatus: "read"}));
  await assertFails(updateDoc(doc(db(CARER), path), {messageText: "changed"}));
  await assertSucceeds(updateDoc(doc(db(CARER), path), {isRead: true, readAt: "x", deliveryStatus: "read"}));
});

test("messages: a revoked link can still be read but not written to", async () => {
  await seed({
    [`caregiver_links/${LINK}`]: link("revoked"),
    [`caregiver_links/${LINK}/chat_messages/m1`]: message(),
  });
  await assertSucceeds(getDoc(doc(db(CARER), `caregiver_links/${LINK}/chat_messages/m1`)));
  await assertFails(setDoc(doc(db(CARER), `caregiver_links/${LINK}/chat_messages/m2`),
    message({messageId: "m2", senderUserId: CARER, receiverUserId: ELDER})));
});

test("profile photos: owner writes; only linked people (either way) read", async () => {
  const photo = {userId: ELDER, photo: "abc", updatedAt: "x"};
  // Owner only, and only a reasonably small photo.
  await assertSucceeds(setDoc(doc(db(ELDER), `profile_photos/${ELDER}`), photo));
  await assertFails(setDoc(doc(db(CARER), `profile_photos/${ELDER}`), photo));
  await assertFails(setDoc(doc(db(ELDER), `profile_photos/${ELDER}`),
    {...photo, photo: "x".repeat(300000)}));
  await assertFails(setDoc(doc(db(ELDER), `profile_photos/${CARER}`), {...photo, userId: CARER}));

  // Not linked (or only pending): nobody else sees it.
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertFails(getDoc(doc(db(CARER), `profile_photos/${ELDER}`)));
  await assertFails(getDoc(doc(db(STRANGER), `profile_photos/${ELDER}`)));

  // Accepted: the caregiver sees the elderly user's photo and vice versa.
  await seed({
    [`caregiver_links/${LINK}`]: link("accepted"),
    [`profile_photos/${CARER}`]: {userId: CARER, photo: "def", updatedAt: "x"},
  });
  await assertSucceeds(getDoc(doc(db(CARER), `profile_photos/${ELDER}`)));
  await assertSucceeds(getDoc(doc(db(ELDER), `profile_photos/${CARER}`)));
  await assertFails(getDoc(doc(db(STRANGER), `profile_photos/${CARER}`)));
});

test("messages: a photo or file alone is allowed, within the size limit", async () => {
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  const base = {
    linkId: LINK, senderUserId: CARER, senderName: "Mei Ling", receiverUserId: ELDER,
    messageText: "", sentAt: "x", deliveryStatus: "sent", isRead: false, readAt: null, viaVoice: false,
  };
  const path = (id) => `caregiver_links/${LINK}/chat_messages/${id}`;
  await assertSucceeds(setDoc(doc(db(CARER), path("p1")),
    {...base, messageId: "p1", attachmentType: "image", attachmentName: "photo.jpg", attachmentData: "AAAA", attachmentSize: 3}));
  // A voice message.
  await assertSucceeds(setDoc(doc(db(CARER), path("v1")),
    {...base, messageId: "v1", attachmentType: "audio", attachmentName: "voice.m4a", attachmentData: "AAAA", attachmentSize: 3, audioDurationMs: 7000}));
  // Neither text nor attachment: refused.
  await assertFails(setDoc(doc(db(CARER), path("p2")), {...base, messageId: "p2"}));
  // Larger than 500 KB of data: refused.
  await assertFails(setDoc(doc(db(CARER), path("p3")),
    {...base, messageId: "p3", attachmentType: "file", attachmentName: "big.pdf", attachmentData: "A".repeat(700001), attachmentSize: 525001}));
  // Unknown attachment kind: refused.
  await assertFails(setDoc(doc(db(CARER), path("p4")),
    {...base, messageId: "p4", attachmentType: "video", attachmentData: "AAAA"}));
});

test("well-being summary: only with the elderly user's consent", async () => {
  const summary = `wellbeing_summaries/${ELDER}`;
  const data = {elderlyUserId: ELDER, updatedAt: "2030-01-01T09:00:00.000", moods: [], reminders: []};
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  // Only the elderly user writes their own summary.
  await assertFails(setDoc(doc(db(CARER), summary), data));
  await assertFails(setDoc(doc(db(ELDER), summary), {...data, elderlyUserId: CARER}));
  await assertSucceeds(setDoc(doc(db(ELDER), summary), data));
  // Accepted, but sharing is off: the caregiver cannot read it.
  await assertFails(getDoc(doc(db(CARER), summary)));
  // The caregiver cannot switch sharing on for themselves.
  await assertFails(updateDoc(doc(db(CARER), `caregiver_links/${LINK}`), {wellbeingSharingEnabled: true}));
  // The elderly user switches it on: now readable, but never by strangers.
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {wellbeingSharingEnabled: true}));
  await assertSucceeds(getDoc(doc(db(CARER), summary)));
  await assertFails(getDoc(doc(db(STRANGER), summary)));
  // A removed link loses access even with sharing still on.
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {status: "revoked"}));
  await assertFails(getDoc(doc(db(CARER), summary)));
  await assertFails(deleteDoc(doc(db(CARER), summary)));
  await assertSucceeds(deleteDoc(doc(db(ELDER), summary)));
});

test("calls: only the two people of an accepted link, each with their own part", async () => {
  const path = (id) => `caregiver_links/${LINK}/calls/${id}`;
  const call = (id, extra = {}) => ({
    callId: id, linkId: LINK, callerUserId: CARER, callerName: "Mei Ling", calleeUserId: ELDER,
    video: true, status: "ringing", createdAt: "x", answeredAt: null, endedAt: null, talkSeconds: null,
    offer: {sdp: "o", type: "offer"}, answer: null, ...extra,
  });

  // A pending link cannot ring.
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertFails(setDoc(doc(db(CARER), path("c1")), call("c1")));

  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  // Nobody rings in someone else's name, or rings a stranger.
  await assertFails(setDoc(doc(db(ELDER), path("c1")), call("c1")));
  await assertFails(setDoc(doc(db(CARER), path("c1")), call("c1", {calleeUserId: STRANGER})));
  await assertFails(setDoc(doc(db(STRANGER), path("c1")), call("c1", {callerUserId: STRANGER})));
  await assertSucceeds(setDoc(doc(db(CARER), path("c1")), call("c1")));

  // Both see it (and the elderly user's phone finds it ringing); strangers do not.
  await assertSucceeds(getDoc(doc(db(ELDER), path("c1"))));
  await assertSucceeds(getDocs(query(collection(db(ELDER), `caregiver_links/${LINK}/calls`), where("calleeUserId", "==", ELDER))));
  await assertFails(getDoc(doc(db(STRANGER), path("c1"))));

  // Network routes: each phone adds its own, both read them.
  const route = `${path("c1")}/candidates/r1`;
  await assertSucceeds(setDoc(doc(db(CARER), route), {candidate: "a", fromUserId: CARER}));
  await assertFails(setDoc(doc(db(CARER), `${path("c1")}/candidates/r2`), {candidate: "a", fromUserId: ELDER}));
  await assertFails(setDoc(doc(db(STRANGER), `${path("c1")}/candidates/r3`), {candidate: "a", fromUserId: STRANGER}));
  await assertSucceeds(getDoc(doc(db(ELDER), route)));

  // Only the callee answers, and nobody changes who called whom.
  await assertFails(updateDoc(doc(db(CARER), path("c1")), {status: "accepted", answer: {sdp: "a", type: "answer"}}));
  await assertFails(updateDoc(doc(db(ELDER), path("c1")), {status: "accepted", callerUserId: ELDER}));
  await assertSucceeds(updateDoc(doc(db(ELDER), path("c1")),
    {status: "accepted", answer: {sdp: "a", type: "answer"}, answeredAt: "y"}));
  // An answered call can only be ended, by either person.
  await assertFails(updateDoc(doc(db(CARER), path("c1")), {status: "missed"}));
  await assertSucceeds(updateDoc(doc(db(CARER), path("c1")), {status: "ended", endedAt: "z", talkSeconds: 95}));
  await assertFails(updateDoc(doc(db(ELDER), path("c1")), {status: "accepted"}));

  // While ringing: the caller may give up, the callee may decline.
  await assertSucceeds(setDoc(doc(db(CARER), path("c2")), call("c2", {video: false})));
  await assertFails(updateDoc(doc(db(ELDER), path("c2")), {status: "missed"}));
  await assertSucceeds(updateDoc(doc(db(CARER), path("c2")), {status: "missed", endedAt: "z"}));
  await assertSucceeds(setDoc(doc(db(CARER), path("c3")), call("c3")));
  await assertSucceeds(updateDoc(doc(db(ELDER), path("c3")), {status: "declined", endedAt: "z"}));

  // History cannot be deleted.
  await assertFails(deleteDoc(doc(db(CARER), path("c1"))));
});

test("live location: only accepted caregivers with Safe-Zone alerts on", async () => {
  const live = `live_locations/${ELDER}`;
  const data = {elderlyUserId: ELDER, latitude: 3.139, longitude: 101.687, updatedAt: "2030-01-01T09:00:00.000", isActive: true};
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  await assertFails(setDoc(doc(db(CARER), live), data));
  await assertSucceeds(setDoc(doc(db(ELDER), live), data));
  await assertSucceeds(getDoc(doc(db(CARER), live)));
  await assertFails(getDoc(doc(db(STRANGER), live)));
  // Shared after a Safe-Zone exit or during an SOS: readable with either
  // kind of alert on, not with both off.
  await assertSucceeds(updateDoc(doc(db(CARER), `caregiver_links/${LINK}`), {safeZoneAlertEnabled: false}));
  await assertSucceeds(getDoc(doc(db(CARER), live)));
  await assertSucceeds(updateDoc(doc(db(CARER), `caregiver_links/${LINK}`), {emergencyAlertEnabled: false}));
  await assertFails(getDoc(doc(db(CARER), live)));
  // A removed link loses access.
  await assertSucceeds(updateDoc(doc(db(CARER), `caregiver_links/${LINK}`), {safeZoneAlertEnabled: true, emergencyAlertEnabled: true}));
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {status: "revoked"}));
  await assertFails(getDoc(doc(db(CARER), live)));
});

test('"Are you OK?": the linked caregiver asks, only the elderly user answers', async () => {
  const path = `check_requests/${LINK}`;
  const ask = {
    linkId: LINK,
    elderlyUserId: ELDER,
    caregiverUserId: CARER,
    caregiverName: "Mei Ling",
    requestedAt: "2030-01-01T09:00:00.000",
    answer: null,
    answeredAt: null,
  };
  // Not before the link is accepted, and not by a stranger.
  await seed({[`caregiver_links/${LINK}`]: link("pending")});
  await assertFails(setDoc(doc(db(CARER), path), ask));
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  await assertFails(setDoc(doc(db(STRANGER), path), {...ask, caregiverUserId: STRANGER}));
  await assertSucceeds(setDoc(doc(db(CARER), path), ask));
  await assertSucceeds(getDoc(doc(db(ELDER), path)));
  await assertFails(getDoc(doc(db(STRANGER), path)));
  // The caregiver cannot answer for them; the elderly user answers only.
  const answer = {
    answer: "ok",
    answeredAt: "2030-01-01T09:01:00.000",
    answeredFor: ask.requestedAt,
  };
  await assertFails(updateDoc(doc(db(CARER), path), answer));
  await assertFails(updateDoc(doc(db(ELDER), path), {...answer, answer: "maybe"}));
  await assertFails(updateDoc(doc(db(ELDER), path), {...answer, caregiverName: "x"}));
  // An answer must name the question it is for: an old card's answer
  // (another time, or none) is refused.
  await assertFails(updateDoc(doc(db(ELDER), path), {answer: "ok", answeredAt: "x"}));
  await assertFails(updateDoc(doc(db(ELDER), path),
      {...answer, answeredFor: "2030-01-01T08:00:00.000"}));
  await assertSucceeds(updateDoc(doc(db(ELDER), path), answer));
  // Answered once only.
  await assertFails(updateDoc(doc(db(ELDER), path), {...answer, answer: "help"}));
  // A stranger cannot remove it; either person of the link can.
  await assertFails(deleteDoc(doc(db(STRANGER), path)));
  await assertSucceeds(deleteDoc(doc(db(ELDER), path)));
  // After the link is revoked, a question left over cannot be answered.
  await seed({
    [`caregiver_links/${LINK}`]: link("revoked"),
    [path]: ask,
  });
  await assertFails(updateDoc(doc(db(ELDER), path), answer));
});

test("account deletion: only the elderly user deletes their safety alerts", async () => {
  await seed({
    [`caregiver_links/${LINK}`]: link("accepted"),
    "safety_events/e9": {elderlyUserId: ELDER, eventType: "manualEmergency"},
    [`safety_events/e9/deliveries/${LINK}`]: delivery({eventId: "e9"}),
  });
  await assertFails(deleteDoc(doc(db(CARER), `safety_events/e9/deliveries/${LINK}`)));
  await assertFails(deleteDoc(doc(db(CARER), "safety_events/e9")));
  await assertSucceeds(deleteDoc(doc(db(ELDER), `safety_events/e9/deliveries/${LINK}`)));
  await assertSucceeds(deleteDoc(doc(db(ELDER), "safety_events/e9")));
});

test("backup caregiver: only the elderly user decides who is a backup", async () => {
  await seed({[`caregiver_links/${LINK}`]: link("accepted")});
  await assertFails(updateDoc(doc(db(CARER), `caregiver_links/${LINK}`), {isBackup: true}));
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${LINK}`), {isBackup: true}));
  // The caregiver can still change their own alert switches afterwards.
  await assertSucceeds(updateDoc(doc(db(CARER), `caregiver_links/${LINK}`), {safeZoneAlertEnabled: false}));
});

test("feedback: each user sends their own; nobody reads or changes it in the app", async () => {
  const fb = (id, extra = {}) => ({
    feedbackId: id, userId: ELDER, role: "elderly", topic: "aiAssistant",
    rating: 1, message: "The assistant did not understand me", languageCode: "en",
    source: "aiChat", recentChat: [], createdAt: "2030-01-01T09:00:00.000", ...extra,
  });
  await assertSucceeds(setDoc(doc(db(ELDER), "feedback/f1"), fb("f1")));
  // Not in someone else's name, not under another id, no extra fields.
  await assertFails(setDoc(doc(db(STRANGER), "feedback/f2"), fb("f2")));
  await assertFails(setDoc(doc(db(ELDER), "feedback/f3"), fb("other-id")));
  await assertFails(setDoc(doc(db(ELDER), "feedback/f4"), fb("f4", {email: "x@y.z"})));
  await assertFails(setDoc(doc(db(ELDER), "feedback/f5"), fb("f5", {message: "x".repeat(2001)})));
  await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(), "feedback/f6"), fb("f6")));
  // Read only in the Firebase console.
  await assertFails(getDoc(doc(db(ELDER), "feedback/f1")));
  await assertFails(updateDoc(doc(db(ELDER), "feedback/f1"), {rating: 5}));
  await assertFails(deleteDoc(doc(db(ELDER), "feedback/f1")));
});

test("messages: reactions, replies and deleting for everyone", async () => {
  const path = `caregiver_links/${LINK}/chat_messages/m1`;
  await seed({
    [`caregiver_links/${LINK}`]: link("accepted"),
    [path]: message(),
  });

  // A reply quotes the message it answers.
  await assertSucceeds(setDoc(doc(db(CARER), `caregiver_links/${LINK}/chat_messages/m2`),
    message({messageId: "m2", senderUserId: CARER, senderName: "Mei Ling",
      receiverUserId: ELDER, messageText: "Hi Pa", replyToId: "m1",
      replyToSender: "Ah Kow", replyToText: "Hello Mei Ling"})));

  // Each person sets or removes only their own reaction.
  await assertSucceeds(updateDoc(doc(db(CARER), path), {[`reactions.${CARER}`]: "❤️"}));
  await assertSucceeds(updateDoc(doc(db(ELDER), path), {[`reactions.${ELDER}`]: "👍"}));
  await assertFails(updateDoc(doc(db(CARER), path), {[`reactions.${ELDER}`]: ""}));
  await assertFails(updateDoc(doc(db(STRANGER), path), {[`reactions.${STRANGER}`]: "👍"}));
  await assertSucceeds(updateDoc(doc(db(CARER), path), {[`reactions.${CARER}`]: ""}));

  // Only the sender deletes it for everyone, and only by emptying it.
  await assertFails(updateDoc(doc(db(CARER), path),
    {deleted: true, messageText: "", attachmentData: null}));
  await assertFails(updateDoc(doc(db(ELDER), path),
    {deleted: true, messageText: "something else"}));
  await assertSucceeds(updateDoc(doc(db(ELDER), path),
    {deleted: true, messageText: "", attachmentData: null}));
});

// ---- Friends: two elderly users (chat and calls only) ----------------------
const ELDER2 = "elder2";
const FRIEND = `${ELDER2}_${ELDER}`; // elder1 asked elder2

function friend(status, extra = {}) {
  return {
    linkId: FRIEND,
    elderlyUserId: ELDER2,
    elderlyName: "Ah Lan",
    caregiverUserId: ELDER,
    caregiverName: "Ah Kow",
    caregiverEmail: "",
    status,
    kind: "friend",
    invitedBy: "",
    emergencyAlertEnabled: false,
    safeZoneAlertEnabled: false,
    wellbeingSharingEnabled: false,
    ...extra,
  };
}

async function seedUsers() {
  await seed({
    [`users/${ELDER}`]: {userId: ELDER, role: "elderly"},
    [`users/${ELDER2}`]: {userId: ELDER2, role: "elderly"},
    [`users/${CARER}`]: {userId: CARER, role: "caregiver"},
  });
}

test("friends: an elderly user asks another; alerts and sharing stay off", async () => {
  await seedUsers();
  // A request with alerts or sharing on is refused.
  await assertFails(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`),
    friend("pending", {emergencyAlertEnabled: true})));
  await assertFails(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`),
    friend("pending", {wellbeingSharingEnabled: true})));
  // It cannot start accepted, or be sent in someone else's name.
  await assertFails(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`), friend("accepted")));
  await assertFails(setDoc(doc(db(STRANGER), `caregiver_links/${FRIEND}`), friend("pending")));
  // A caregiver account cannot be asked, nor ask, as a friend.
  await assertFails(setDoc(doc(db(ELDER), `caregiver_links/${CARER}_${ELDER}`),
    friend("pending", {linkId: `${CARER}_${ELDER}`, elderlyUserId: CARER})));
  await assertFails(setDoc(doc(db(CARER), `caregiver_links/${ELDER}_${CARER}`),
    friend("pending", {linkId: `${ELDER}_${CARER}`, elderlyUserId: ELDER, caregiverUserId: CARER})));
  await assertSucceeds(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`), friend("pending")));
  // The one who asked cannot accept for the other.
  await assertFails(updateDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`), {status: "accepted"}));
  // The one asked accepts, but cannot turn sharing on.
  await assertFails(updateDoc(doc(db(ELDER2), `caregiver_links/${FRIEND}`),
    {status: "accepted", wellbeingSharingEnabled: true}));
  await assertSucceeds(updateDoc(doc(db(ELDER2), `caregiver_links/${FRIEND}`),
    {status: "accepted", acceptedAt: "2026-12-04T10:00:00.000"}));
  // Neither can turn alerts on later.
  await assertFails(updateDoc(doc(db(ELDER2), `caregiver_links/${FRIEND}`), {emergencyAlertEnabled: true}));
  await assertFails(updateDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`), {safeZoneAlertEnabled: true}));
  await assertFails(updateDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`), {kind: "caregiver"}));
});

test("friends: chat and calls, but no alerts, location, health or questions", async () => {
  await seedUsers();
  await seed({
    [`caregiver_links/${FRIEND}`]: friend("accepted"),
    [`live_locations/${ELDER2}`]: {elderlyUserId: ELDER2},
    [`wellbeing_summaries/${ELDER2}`]: {elderlyUserId: ELDER2},
    [`safety_events/e9`]: {eventId: "e9", elderlyUserId: ELDER2, eventType: "manualEmergency"},
    [`profile_photos/${ELDER2}`]: {userId: ELDER2, photo: "x"},
  });
  // Both can chat and ring each other.
  await assertSucceeds(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}/chat_messages/m1`), {
    messageId: "m1", linkId: FRIEND, senderUserId: ELDER, receiverUserId: ELDER2,
    isRead: false, messageText: "Hello!",
  }));
  await assertSucceeds(setDoc(doc(db(ELDER2), `caregiver_links/${FRIEND}/calls/c1`), {
    callId: "c1", linkId: FRIEND, callerUserId: ELDER2, calleeUserId: ELDER,
    status: "ringing", video: true,
  }));
  await assertSucceeds(getDoc(doc(db(ELDER), `profile_photos/${ELDER2}`)));
  // The one who asked is in the "caregiver" fields, but is no caregiver.
  await assertFails(getDoc(doc(db(ELDER), `live_locations/${ELDER2}`)));
  await assertFails(getDoc(doc(db(ELDER), `wellbeing_summaries/${ELDER2}`)));
  await assertFails(getDoc(doc(db(ELDER), `safety_events/e9`)));
  await assertFails(setDoc(doc(db(ELDER), `check_requests/${FRIEND}`), {
    caregiverUserId: ELDER, elderlyUserId: ELDER2, answer: null, requestedAt: "t",
  }));
  // The one asked cannot send alerts to the friend either.
  await assertFails(setDoc(doc(db(ELDER2), `safety_events/e9/deliveries/${FRIEND}`), {
    caregiverLinkId: FRIEND, caregiverUserId: ELDER, elderlyUserId: ELDER2, deliveryStatus: "pending",
  }));
});

test("friends: either one ends it; the sender can take back a request", async () => {
  await seedUsers();
  await seed({[`caregiver_links/${FRIEND}`]: friend("pending")});
  await assertSucceeds(updateDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`),
    {status: "revoked", revokedAt: "2026-12-04T10:00:00.000"}));
  await seed({[`caregiver_links/${FRIEND}`]: friend("accepted")});
  // Ending it changes nothing else.
  await assertFails(updateDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`),
    {status: "revoked", caregiverName: "Someone else"}));
  await assertSucceeds(updateDoc(doc(db(ELDER2), `caregiver_links/${FRIEND}`),
    {status: "revoked", revokedAt: "2026-12-04T10:00:00.000"}));
  // Asking again later: still no alerts.
  await assertFails(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`),
    friend("pending", {emergencyAlertEnabled: true})));
  await assertSucceeds(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}`), friend("pending")));
  // Messages stop once it has ended.
  await seed({[`caregiver_links/${FRIEND}`]: friend("revoked")});
  await assertFails(setDoc(doc(db(ELDER), `caregiver_links/${FRIEND}/chat_messages/m2`), {
    messageId: "m2", linkId: FRIEND, senderUserId: ELDER, receiverUserId: ELDER2,
    isRead: false, messageText: "Still there?",
  }));
});
