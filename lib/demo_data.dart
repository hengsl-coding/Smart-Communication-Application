part of 'app_dependencies.dart';

/// Demo data for presenting the app (debug builds only): fills the
/// signed-in account with a week of realistic records, so every screen has
/// something to show. Running it again does not duplicate anything that
/// is already there.
///
/// - Elderly user: profile, medical card, medicines (with tablets left),
///   an appointment and daily tasks with a week of Taken / missed doses,
///   health readings, sleep, steps and meals, emergency contacts from the
///   linked caregivers, a Home safe zone, the daily check-in, a few
///   well-being chats, a resolved alert and a message to the caregiver.
/// - Caregiver: a message to each linked elderly user.
extension DemoData on AppDependencies {
  static const String _doneKey = 'demo_data_done_';

  /// Fills the signed-in account. Returns what was added, line by line.
  Future<List<String>> fillDemoData() async {
    final user = authViewModel.activeUser;
    if (user == null) return ['Sign in first.'];
    final done = <String>[];
    if (user.isElderly) {
      await _demoElderly(user.userId, user.name, done);
    } else {
      await _demoCaregiver(done);
    }
    // The screens load the new records.
    await _reattachForDemo();
    return done;
  }

  Future<void> _demoElderly(String uid, String name, List<String> done) async {
    final db = _localDb;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime day(int ago, int hour, [int minute = 0]) =>
        DateTime(today.year, today.month, today.day - ago, hour, minute);
    final firstTime = db.getValue('$_doneKey$uid') == null;

    // ---- Profile and medical card ---------------------------------------
    final profiles = ProfileRepository(db);
    final profile = profiles.getProfile(uid);
    if (profile.heightCm == null) {
      await profiles.saveProfile(profile.copyWith(heightCm: 165));
      done.add('Profile: height 165 cm');
    }
    if (medicalCardViewModel.card.isEmpty) {
      await medicalCardViewModel.save(
        const MedicalCard(
          bloodType: 'O+',
          allergies: 'Penicillin',
          conditions: 'High blood pressure, Type 2 diabetes',
          notes: 'Uses a walking stick. Wears reading glasses.',
        ),
      );
      done.add('Medical card: O+, penicillin allergy, conditions');
    }

    // ---- Reminders, a week of doses, and tablets left -------------------
    final existing = await _reminderRepository.getReminders(uid);
    Future<Reminder?> addReminder({
      required String title,
      required ReminderCategory category,
      required DateTime start,
      required ReminderRecurrence recurrence,
      String? details,
      int? leaveMinutesBefore,
      bool mealPhoto = false,
    }) async {
      if (existing.any((r) => r.title == title)) return null;
      final reminder = Reminder(
        reminderId: const Uuid().v4(),
        elderlyUserId: uid,
        title: title,
        category: category,
        details: details,
        startDateTime: start,
        recurrence: recurrence,
        snoozeMinutes: 10,
        notificationId: await _reminderRepository.allocateNotificationId(),
        readAloud: true,
        createdAt: start.subtract(const Duration(days: 1)),
        updatedAt: now,
        leaveMinutesBefore: leaveMinutesBefore,
        mealPhoto: mealPhoto,
      );
      await _reminderRepository.saveReminder(
        reminder,
        reminderViewModel.notificationContentFor(reminder),
      );
      done.add('Reminder: $title');
      return reminder;
    }

    final amlodipine = await addReminder(
      title: 'Amlodipine 5 mg',
      category: ReminderCategory.medication,
      details: '1 tablet after breakfast',
      start: day(7, 8),
      recurrence: ReminderRecurrence.daily,
    );
    final metformin = await addReminder(
      title: 'Metformin 500 mg',
      category: ReminderCategory.medication,
      details: '1 tablet after dinner',
      start: day(7, 20),
      recurrence: ReminderRecurrence.daily,
    );
    await addReminder(
      title: 'Check-up at Klinik Kesihatan',
      category: ReminderCategory.appointment,
      details: 'Bring the blood test results',
      start: day(-3, 10),
      recurrence: ReminderRecurrence.once,
      leaveMinutesBefore: 30,
    );
    await addReminder(
      title: 'Evening walk',
      category: ReminderCategory.dailyTask,
      start: day(7, 17),
      recurrence: ReminderRecurrence.daily,
    );
    await addReminder(
      title: 'Lunch',
      category: ReminderCategory.dailyTask,
      start: day(7, 12, 30),
      recurrence: ReminderRecurrence.daily,
      mealPhoto: true,
    );
    // The past week: taken, except one missed morning dose two days ago.
    for (final (reminder, hour) in [(amlodipine, 8), (metformin, 20)]) {
      if (reminder == null) continue;
      for (var ago = 6; ago >= 0; ago--) {
        final at = day(ago, hour);
        if (!at.isBefore(now)) continue;
        if (reminder == amlodipine && ago == 2) continue;
        await _reminderRepository.recordDone(
          reminder,
          at,
          now: at.add(const Duration(minutes: 12)),
        );
      }
      await medicineStockViewModel.setStock(
        reminder,
        left: reminder == amlodipine ? 24 : 9,
      );
    }
    if (amlodipine != null) done.add('A week of doses (one missed)');
    if (amlodipine != null || metformin != null) {
      done.add('Tablets left: Amlodipine 24, Metformin 9');
    }

    // ---- Health readings, sleep, steps and meals (only the first time) --
    if (firstTime) {
      final readings = HealthRepository(db);
      const bp = [
        (128, 82),
        (134, 86),
        (122, 80),
        (145, 92),
        (130, 84),
        (126, 81),
        (132, 85),
      ];
      const sugar = [6.1, 6.8, 5.9, 7.4, 6.3, 6.0, 6.5];
      const pulse = [72, 76, 70, 81, 74, 69, 73];
      const oxygen = [97, 98, 97, 96, 97, 98, 97];
      for (var ago = 6; ago >= 0; ago--) {
        final i = 6 - ago;
        final morning = day(ago, 7, 30);
        if (morning.isAfter(now)) continue;
        await readings.add(
          userId: uid,
          type: HealthType.bloodPressure,
          value: bp[i].$1.toDouble(),
          value2: bp[i].$2.toDouble(),
          at: morning,
        );
        await readings.add(
          userId: uid,
          type: HealthType.bloodSugar,
          value: sugar[i],
          at: morning.add(const Duration(minutes: 5)),
        );
        await readings.add(
          userId: uid,
          type: HealthType.heartRate,
          value: pulse[i].toDouble(),
          at: morning.add(const Duration(minutes: 6)),
        );
        await readings.add(
          userId: uid,
          type: HealthType.bloodOxygen,
          value: oxygen[i].toDouble(),
          at: morning.add(const Duration(minutes: 7)),
        );
        if (i.isEven) {
          await readings.add(
            userId: uid,
            type: HealthType.weight,
            value: 68.4 - i * 0.1,
            at: morning.add(const Duration(minutes: 8)),
          );
        }
      }
      done.add('A week of blood pressure, sugar, heart rate, oxygen, weight');

      final daily = DailyHealthRepository(db);
      const sleepStart = [
        (23, 0),
        (22, 45),
        (23, 30),
        (0, 15),
        (23, 10),
        (22, 50),
        (23, 20),
      ];
      const sleepHours = [7.0, 6.5, 7.5, 5.5, 7.0, 7.25, 6.75];
      const steps = [4200, 5600, 3800, 6100, 2900, 5200, 4700];
      for (var ago = 6; ago >= 0; ago--) {
        final i = 6 - ago;
        final (h, m) = sleepStart[i];
        final from = h < 12 ? day(ago, h, m) : day(ago + 1, h, m);
        final to = from.add(Duration(minutes: (sleepHours[i] * 60).round()));
        if (!to.isAfter(now)) {
          await daily.addSleep(uid, from, to, now: now);
        }
        if (ago > 0) {
          await daily.saveStepDay(
            uid,
            StepDay(day: day(ago, 0), steps: steps[i]),
            now: now,
          );
        }
      }
      await daily.setStepGoal(uid, 5000);
      for (final (ago, hour, food, kcal) in [
        (1, 8, 'Nasi lemak', 650),
        (1, 13, 'Chicken rice', 600),
        (1, 19, 'Fish soup with rice', 450),
        (0, 8, 'Roti canai and teh tarik', 480),
      ]) {
        final at = day(ago, hour);
        if (at.isBefore(now)) await daily.addFood(uid, food, kcal, at);
      }
      done.add('A week of sleep and steps; meals for yesterday and today');

      // A few well-being chats, over the last days.
      final chats = db.getCollection(ChatbotRepository.collection);
      ChatbotRecord chat(
        int ago,
        int hour,
        String said,
        ChatbotCategory category,
        ChatbotEmotion emotion,
        String reply,
      ) => ChatbotRecord(
        recordId: const Uuid().v4(),
        userId: uid,
        userMessage: said,
        reply: ChatbotReply(category: category, emotion: emotion, text: reply),
        languageCode: 'en',
        createdAt: day(ago, hour),
      );
      await db.setCollection(ChatbotRepository.collection, [
        ...chats,
        chat(
          3,
          15,
          'I feel a bit lonely today',
          ChatbotCategory.lonelinessSupport,
          ChatbotEmotion.lonely,
          'I am here with you. Would you like to call your family?',
        ).toMap(),
        chat(
          1,
          16,
          'My grandson visited me, I am very happy',
          ChatbotCategory.normalConversation,
          ChatbotEmotion.happy,
          'That is lovely to hear! Time with family is precious.',
        ).toMap(),
        chat(
          0,
          9,
          'I feel a little tired this morning',
          ChatbotCategory.normalConversation,
          ChatbotEmotion.tired,
          'Take it easy today, and have some water and a rest.',
        ).toMap(),
      ]);
      done.add('Three well-being chats (lonely, happy, tired)');

      // An alert from two days ago, already resolved.
      final missed = await _safetyEventRepository.recordEvent(
        SafetyEvent(
          eventId: '$uid-demo-missedMedication',
          elderlyUserId: uid,
          eventType: SafetyEventType.missedMedication,
          triggerSource: 'medication_reminder',
          triggeredAt: day(2, 8, 30),
          idempotencyKey: '$uid-demo-missedMedication',
          detail: 'Amlodipine 5 mg',
        ),
      );
      await _safetyEventRepository.resolveEvent(missed.eventId, day(2, 11));
      done.add('A resolved missed-medicine alert (two days ago)');
    }

    // ---- Contacts from the linked caregivers -----------------------------
    final contacts = await _contactRepository.getActiveContacts(uid);
    final links = caregiverLinkViewModel.links.where((l) => l.isAccepted);
    var hasPrimary = contacts.any((c) => c.isPrimary);
    for (final link in links) {
      final phone = link.caregiverPhone;
      if (phone.isEmpty || contacts.any((c) => c.phoneNumber == phone)) {
        continue;
      }
      await _contactRepository.saveContact(
        TrustedContact(
          contactId: const Uuid().v4(),
          elderlyUserId: uid,
          name: link.caregiverName,
          relationshipLabel: link.relationshipType,
          phoneNumber: phone,
          isEmergencyContact: true,
          isPrimary: !hasPrimary,
          createdAt: now,
          updatedAt: now,
        ),
      );
      hasPrimary = true;
      done.add('Emergency contact: ${link.caregiverName}');
    }
    if (links.isEmpty) {
      done.add(
        'No linked caregiver yet: link the caregiver account first, then '
        'run this again to add them as the emergency contact.',
      );
    }

    // ---- Safe Zone around where the phone is now -------------------------
    if (_safeZoneRepository.getSafeZone(uid) == null) {
      try {
        final here = await _locationService.currentReading().timeout(
          const Duration(seconds: 10),
        );
        await _safeZoneRepository.saveSafeZone(
          SafeZone(
            safeZoneId: const Uuid().v4(),
            elderlyUserId: uid,
            name: 'Home',
            centreLatitude: here.latitude,
            centreLongitude: here.longitude,
            radiusMetres: 200,
            createdAt: now,
            updatedAt: now,
          ),
        );
        done.add('Safe Zone "Home" (200 m) around the current location');
      } catch (_) {
        done.add('Safe Zone not added: location is off or not allowed');
      }
    }

    // ---- Daily check-in ---------------------------------------------------
    final settings = SettingsRepository(db);
    if (settings.lastCheckIn(uid) == null) {
      await settings.setCheckInEnabled(uid, true);
      await settings.setCheckInHour(uid, 10);
      await settings.setLastCheckIn(uid, day(1, 9, 40));
      done.add('Daily check-in at 10:00 (checked in yesterday)');
    }

    // ---- A message to the caregiver ---------------------------------------
    if (firstTime) {
      for (final name in messagingViewModel.recipientNames) {
        if (await messagingViewModel.sendTo(
          name,
          'Good morning! I have taken my medicine already.',
        )) {
          done.add('Message to $name');
        }
      }
    }
    await db.setValue('$_doneKey$uid', now.toIso8601String());
    if (done.isEmpty) done.add('Everything was already there.');
  }

  Future<void> _demoCaregiver(List<String> done) async {
    final uid = authViewModel.activeUser!.userId;
    if (_localDb.getValue('$_doneKey$uid') != null) {
      done.add('Everything was already there.');
      return;
    }
    for (final name in messagingViewModel.recipientNames) {
      if (await messagingViewModel.sendTo(
        name,
        'Hi! Remember your check-up at the clinic this week. '
        'Call me if you need a ride.',
      )) {
        done.add('Message to $name');
      }
    }
    if (done.isEmpty) {
      done.add('No linked elderly user yet: link first, then run this again.');
      return;
    }
    await _localDb.setValue('$_doneKey$uid', DateTime.now().toIso8601String());
  }

  /// Loads the screens again from what is now stored.
  Future<void> _reattachForDemo() async {
    final user = authViewModel.activeUser;
    final elderly = user != null && user.isElderly ? user.userId : null;
    for (final id in [null, elderly]) {
      reminderViewModel.attachUser(id);
      healthViewModel.attachUser(id);
      await dailyHealthViewModel.attachUser(id);
      checkInViewModel.attachUser(id);
      medicalCardViewModel.attachUser(id);
      safeZoneViewModel.attachUser(id);
      contactListViewModel.attachUser(id);
      morningBriefingViewModel.attachUser(id);
      healthSuggestionViewModel.attachUser(id);
      wellbeingSharingViewModel.attachUser(id);
    }
    userProfileViewModel.attachUser(null);
    userProfileViewModel.attachUser(user?.userId);
  }
}
