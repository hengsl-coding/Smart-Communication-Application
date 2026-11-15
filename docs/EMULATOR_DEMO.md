# Demo with the local Firebase emulators

Runs the whole app, including the cloud features (accounts, caregiver
linking, safety alerts, acknowledgement, messaging), against the Firebase
**emulators on this PC**, never the live project. The emulators use the same
`firestore.rules`.

```bash
# Terminal 1 (Java from Android Studio)
export JAVA_HOME="/c/Program Files/Android/Android Studio/jbr"
export PATH="$JAVA_HOME/bin:$PATH"
firebase emulators:start --only auth,firestore

# Terminal 2
flutter run --dart-define=USE_FIREBASE_EMULATOR=true
```

Emulator UI (users and Firestore data): http://localhost:4000

`firebase emulators:start` needs `java` on the PATH, not only `JAVA_HOME`.
The first start after a cold emulator boot can be slow ("isn't responding"):
tap **Wait**.

## A real phone on the same emulators (USB)

A phone can join the demo, for example as the caregiver while the elderly
user runs on the Android emulator. Forward the emulator ports over USB and
build with host `127.0.0.2`: FlutterFire rewrites `127.0.0.1` and
`localhost` to `10.0.2.2` on Android, which only exists inside the
emulator.

```bash
adb -s <phone-serial> reverse tcp:8080 tcp:8080
adb -s <phone-serial> reverse tcp:9099 tcp:9099
flutter run -d <phone-serial> --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.2
```

## Demo accounts (emulator only)

These exist only in the local Auth emulator and disappear when it stops.

| Role | Name | Email | Password |
|---|---|---|---|
| Elderly user | Ah Kow | ahkow@demo.test | demo123 |
| Caregiver / family member | Mei Ling | meiling@demo.test | demo123 |

## Simulating the phone's sensors

```bash
# GPS (longitude first): home, then about 800 m away
adb emu geo fix 101.6869 3.1390
adb emu geo fix 101.6869 3.1462

# A fall (turn on Home → Fall detection first)
adb emu sensor set gyroscope 4:2:0 && adb emu sensor set acceleration 20:25:5 && adb emu sensor set gyroscope 0:0:0 && adb emu sensor set acceleration 0:9.8:0
```

The emulator microphone is silent, so "Tap to speak" ends with "No speech
was detected"; type commands in the voice assistant instead. Most emulator
images have no text-to-speech voice, so the app shows "Voice Assistance is
currently unavailable" and keeps the text on screen.

## Suggested demo flow (about 15 minutes)

**1. Accounts and setup**
1. Choose **English**. Register Mei Ling as **Caregiver / family member**,
   then sign out (Settings → Sign out at the bottom).
2. Register Ah Kow as **Elderly user**. Add Mei Ling (Daughter, 0123456789)
   as the emergency contact. Set up the Safe Zone with **Use my current
   location** (after `geo fix` to home).
3. **Contacts → Link caregiver account** with `meiling@demo.test`.

**2. Elderly features (Ah Kow)**
4. **Voice command** → type *Remind me to drink water at* (two minutes from
   now) → the reminder form is filled in → Save. The notification fires on
   time; open it and tap **Taken**.
5. Type *Call my daughter* → the phone dialler opens with Mei Ling's number.
6. Send the far `geo fix` a few times (every 5 s for about a minute) → "You
   have left Home" notification; the home tile shows *outside Home*. Send
   the home position again.
7. **Fall detection** → turn on → run the fall command → countdown ring →
   **I am OK**.
8. **Chat with me** → *I am worried* → breathing advice; type *I want to die*
   → support lines and **Call Mei Ling**.
9. **Scam check** → paste *URGENT: your Maybank account is blocked. Send your
   TAC and pay RM50 at bit.ly/mbb-verify* with sender *+60178889999* → High
   risk with reasons → **Explain this to me**, **Block this sender**,
   **Report** (opens the dialler at 997). A screenshot of such a message can
   be checked with **Check a screenshot** (ML Kit reads it on the phone).
10. **Settings** → preferred name *Uncle Kow* → Save (the home greeting
    changes); try **Extra large** text and **High contrast**.

**3. Caregiver features (Mei Ling)**
11. Sign out, sign in as Mei Ling → **Accept** the invitation.
12. **Messages** → Ah Kow → send *Pa, I will visit at 6 tonight.*
13. Sign in as Ah Kow → home shows *1 new message* → open it → reply.
14. Hold **SOS** for 2 seconds → emergency screen (recorded, location saved,
    alert to Mei Ling waiting) → **I am safe now**.
15. Sign in as Mei Ling → the SOS alert appears (marked safe) →
    **Acknowledge**; the Safe-Zone alert from step 6 is listed too.

With two phones (or two emulators) signed in at once, acknowledgement is
announced immediately on Ah Kow's phone: "Emergency alert acknowledged by
Mei Ling", and new messages are read aloud as they arrive.

**4. Bahasa Melayu**
16. Settings → **Bahasa Melayu**: the whole app, including dates, switches
    language.
