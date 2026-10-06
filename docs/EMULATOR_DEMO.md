# Demo with the local Firebase emulators

Runs the cloud features (accounts, caregiver linking, safety alerts,
acknowledgement) against the Firebase **emulators on this PC**, never the
live project. The emulators use the same `firestore.rules`.

```bash
# Terminal 1 (Java from Android Studio)
JAVA_HOME="/c/Program Files/Android/Android Studio/jbr" firebase emulators:start --only auth,firestore

# Terminal 2
flutter run --dart-define=USE_FIREBASE_EMULATOR=true
```

Emulator UI (users and Firestore data): http://localhost:4000

## Demo accounts (emulator only)

These exist only in the local Auth emulator and disappear when it stops.

| Role | Name | Email | Password |
|---|---|---|---|
| Elderly user | Ah Kow | ahkow@demo.test | demo123 |
| Caregiver / family member | Mei Ling | meiling@demo.test | demo123 |

## Flow

1. Register Mei Ling as **Caregiver / family member**, then sign out.
2. Register Ah Kow as **Elderly user**, add Mei Ling (Daughter) as the
   emergency contact, then **Contacts → Link caregiver account** with
   `meiling@demo.test`.
3. Sign in as Mei Ling → **Accept** the invitation.
4. Sign in as Ah Kow → hold **SOS** → the emergency screen shows the alert to
   Mei Ling as waiting to be delivered.
5. Sign in as Mei Ling → the alert appears → **Acknowledge**.

With two phones (or two emulators) signed in at once, step 5 is announced
immediately on Ah Kow's phone: "Emergency alert acknowledged by Mei Ling."
