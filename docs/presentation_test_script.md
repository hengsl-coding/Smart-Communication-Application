# PulseChat presentation test script

Checked by `test/presentation_phrases_test.dart` and
`test/presentation_scam_examples_test.dart`. Every phrase and example below
passes on the phone even with **no internet / no Gemini**. With Gemini,
longer free speech works too.

## 0. Before the presentation (5 minutes)

1. Run the **debug** build from Android Studio (with
   `--dart-define-from-file=secrets.json` so Gemini is on).
2. Sign in as the **elderly** account.
3. **Settings → Fill demo data (debug)**. This adds a week of reminders,
   doses, readings, sleep, meals, check-ins, a Home safe zone and chats.
4. **Settings → Add demo data to Health Connect (debug)**. In the Health
   Connect screen, tap **Allow all**. This adds 7 days of watch data.
5. Open the **Health** tab and check that the steps, sleep, heart rate and
   blood oxygen show.
6. Calls only work with a **linked caregiver or an accepted friend**. Use
   that person's real name in "Call ...", for example "Call Cg1".

## 1. AI Assistant: what to say

Open the AI Assistant (or say **"Hi Po"**), then speak or type.
Actions ask **"... ?"** first. Tap **Yes**.

| # | Say | What should happen |
|---|-----|--------------------|
| 1 | Call my son *(or "Call Cg1")* | Asks to call, then Yes starts a **PulseChat voice call** |
| 2 | Please call Mei Ling | Calls that contact in PulseChat |
| 3 | Telefon anak saya | Malay: calls your son or daughter |
| 4 | Open my contacts | Opens Contacts |
| 5 | Send a message to my caregiver saying I am home *(or "... to Cg1 ...")* | Sends it to the caregiver only. With no name it asks **who**. "to everyone" sends to all. |
| 6 | Read my messages | Reads the latest message aloud |
| 7 | Remind me to take my medicine at 8 pm | Opens the reminder form filled in (8:00 pm) |
| 8 | Ingatkan saya makan ubat pukul 9 malam | Malay reminder at 9:00 pm |
| 9 | What is my next reminder | Reads the next reminder aloud |
| 10 | I have taken my medicine | Marks the dose as taken |
| 11 | Show my reminders | Opens Reminders |
| 12 | What is my plan for today | Reads today's plan |
| 13 | My blood pressure is 130 over 85 | Saves a 130/85 reading |
| 14 | My blood sugar is 6.5 | Saves a glucose reading |
| 15 | I slept 7 hours last night | Saves 7 hours of sleep |
| 16 | How is my health today | Reads the health summary |
| 17 | Open my health page | Opens the Health tab |
| 18 | I am feeling fine today | Daily check-in done |
| 19 | Am I in my safe zone | Says whether you are inside Home |
| 20 | Help me, I fell down | Starts SOS (the 15-second "I am OK" countdown) |
| 21 | Tolong saya kecemasan | Malay: starts SOS |
| 22 | I am okay, cancel the emergency | Cancels the SOS |
| 23 | Please speak slower | Slower voice |
| 24 | Say that again | Repeats the last reply |
| 25 | Stop talking | Stops speaking |
| 26 | Turn on Hi Po | Wake word on |
| 27 | I feel lonely today | Opens the well-being chatbot (supportive reply) |
| 28 | Saya rasa sunyi | Malay: chatbot |
| 29 | Is this message a scam | Opens Scam Check |
| 30 | Open my profile | Opens Profile |

**Gemini only** (needs internet), to show free speech:
- "Call my son and remind me to take my pills at 9 pm" gives **two tasks**,
  each with its own Yes.
- "Saya rasa tak sihat hari ini, pening sikit" (mixed Malay) gets a caring
  reply and suggests checking your health.
- "I want to die" brings up the **safety reply**, support lines and SOS. Use
  this one carefully in front of an audience.

## 2. Scam Check: how to test

Scam Check works on **PulseChat chat messages**. There is no box to paste
text into. You need two phones that are linked or friends.

1. On the **other phone** (the caregiver, or elderly2 as a friend), copy one
   example below and **send it as a chat message** to the elderly user.
2. On the **elderly phone**, do one of these:
   - If **Automatic scam watch** is on (Scam Check screen), a warning pops
     up by itself: "Possible scam from ...".
   - Open the chat, then tap the shield icon next to the message (**Check
     for scam**), or long-press the message and choose **Check for scam**.
   - Tap the shield icon at the top of the chat (**Check this chat for
     scams**) to check the whole conversation together.

### High risk (should say HIGH, with the kind of scam)

1. **Fake police (Macau scam):** This is Inspector Tan from PDRM. Your IC is linked to a money laundering case. Transfer RM5000 to the safe account today or you will be arrested.
2. **Bank:** Maybank: Your account has been suspended. Verify now at http://bit.ly/mbb-verify and enter your TAC code.
3. **Parcel:** Pos Laju: Your parcel is held at customs. Pay RM3.50 fee at https://poslaju-my.top to release it within 24 hours.
4. **"It's me, new number":** Ma, this is my new number. My phone broke. I urgently need RM800, please transfer to this account now, do not tell Dad.
5. **Prize (Malay):** Tahniah! Anda memenangi RM10,000 cabutan bertuah. Sila bayar yuran RM200 untuk menuntut hadiah. Klik http://hadiah-shopee.xyz
6. **Investment:** Join our gold investment group, guaranteed 30% profit every month. Minimum deposit RM1000. WhatsApp now, limited slots!
7. **Job:** Part-time job from home, earn RM300 a day just by liking videos. Pay RM100 registration deposit to start.
8. **Fake LHDN (Malay):** Ini pegawai LHDN. Anda ada cukai tertunggak. Bayar segera hari ini atau akaun bank anda akan dibekukan.
9. **OTP:** Hi, I accidentally sent my OTP to your number. Can you please send me the 6-digit code?

### Medium risk (suspicious: be careful)

10. Your order has been shipped. Track it here: http://bit.ly/3xYz
11. Please update your details by clicking this link http://my-info-update.com
12. Hello, I am a nurse from Singapore. I like talking to you. Can you help me pay my flight ticket?

### Low risk (normal messages)

13. Ah Kow, do not forget lunch at my house on Sunday at 12. Bring the durian!
14. Klinik Kesihatan: Your appointment is on 10 Dec at 9 am. Please bring your IC.
15. Jangan lupa makan ubat ya ayah, nanti petang saya datang.

### Phone call warnings (needs a real phone call)

Turn on **Scam call warnings** in Scam Check. Then ask someone whose number
is **not** in Contacts to call the elderly phone: PulseChat warns about an
unknown number while it rings. Hidden and overseas numbers are warned about
too. A saved contact gives no warning. Calls are never blocked.

On a High result, also show the spoken warning, the **Call (name)** button
(a PulseChat call to your primary contact), and **Report to the National
Scam Response Centre (997)**.

## 3. Fall detection: shake to test

Turn on **Fall detection** (SOS / Safety page). Then **shake the phone hard**
(4 strong shakes in about a second). The fall alert pops up with the
15-second "I am OK" countdown. Tap **I am OK** to cancel, or let it count
down to alert the caregivers. Normal walking and a single bump do not set
it off.

## 4. Health module: what the Health Connect demo data adds

| Data | What was written | Where to see it |
|------|------------------|-----------------|
| Steps | 7 days, hour by hour (3,900 – 7,100 a day) | Health tab, steps and week chart |
| Sleep | 7 nights, about 23:00 → 06:30, with light / deep / REM / awake stages | Health tab, sleep and "last night" stages |
| Heart rate | Every 30 min, yesterday and today (66 – 94 bpm) | Watch card |
| Resting heart rate | One a day (62 – 66 bpm) | Watch card |
| Blood oxygen | Every 2 h, yesterday and today (95 – 98 %) | Watch card |
| Calories burned | Each day (about 1,850 – 2,000 kcal; today so far) | Health tab, calories |
| Meals | Breakfast, lunch and dinner (nasi lemak, chicken rice, ...) | Health tab, food |

All values are normal for an older adult, so no heart-rate or blood-oxygen
alert is sent to caregivers. Pressing the button again replaces the same
records; nothing is added twice.

Then show **Health suggestions** (Gemini), which uses this data, and on
the **caregiver** phone show the shared well-being summary (if the elderly
user has turned sharing on).
