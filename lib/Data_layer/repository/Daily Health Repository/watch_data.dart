import '../../service/Activity Service/activity.dart';

/// A worrying watch reading that caregivers are told about.
enum WatchAlert { highHeartRate, lowBloodOxygen }

/// What a linked smart watch recorded, summarised for the Health tab.
///
/// The watch's own app (Mi Fitness for a Xiaomi Watch S4, Samsung Health,
/// Fitbit, ...) writes its data to Google Health Connect; PulseChat reads
/// it from there. Nothing here is stored: it is read again on each sync.
class WatchData {
  const WatchData({
    this.source,
    this.latestHeartRate,
    this.restingHeartRate,
    this.lowestHeartRateToday,
    this.highestHeartRateToday,
    this.latestOxygen,
    this.lastNight = const {},
  });

  /// Summarises the raw readings. [now] decides what "today" and "last
  /// night" mean.
  factory WatchData.from({
    required List<HcSample> heartRates,
    required List<HcSample> restingHeartRates,
    required List<HcSample> oxygen,
    required List<HcStage> stages,
    required DateTime now,
  }) {
    HcSample? latest(List<HcSample> list) =>
        list.isEmpty ? null : list.reduce((a, b) => b.at.isAfter(a.at) ? b : a);
    final midnight = DateTime(now.year, now.month, now.day);
    final today = [
      for (final s in heartRates)
        if (!s.at.isBefore(midnight)) s.value,
    ];
    // Last night: sleep stages that ended after 6 pm yesterday.
    final nightStart = midnight.subtract(const Duration(hours: 6));
    final night = <HcSleepStage, Duration>{};
    for (final s in stages) {
      if (!s.to.isAfter(nightStart)) continue;
      night[s.stage] =
          (night[s.stage] ?? Duration.zero) + s.to.difference(s.from);
    }
    final sources = <String, int>{};
    for (final s in [...heartRates, ...restingHeartRates, ...oxygen]) {
      sources[s.source] = (sources[s.source] ?? 0) + 1;
    }
    final source = sources.isEmpty
        ? null
        : sources.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return WatchData(
      source: source == null ? null : appName(source),
      latestHeartRate: latest(heartRates),
      restingHeartRate: latest(restingHeartRates)?.value,
      lowestHeartRateToday: today.isEmpty
          ? null
          : today.reduce((a, b) => a < b ? a : b),
      highestHeartRateToday: today.isEmpty
          ? null
          : today.reduce((a, b) => a > b ? a : b),
      latestOxygen: latest(oxygen),
      lastNight: night,
    );
  }

  /// The app that wrote the data, e.g. "Mi Fitness".
  final String? source;
  final HcSample? latestHeartRate;
  final double? restingHeartRate;
  final double? lowestHeartRateToday;
  final double? highestHeartRateToday;
  final HcSample? latestOxygen;

  /// Time spent in each sleep stage last night.
  final Map<HcSleepStage, Duration> lastNight;

  bool get hasData =>
      latestHeartRate != null ||
      restingHeartRate != null ||
      latestOxygen != null ||
      lastNight.isNotEmpty;

  /// Total sleep last night, without the time awake.
  Duration get lastNightAsleep => lastNight.entries
      .where((e) => e.key != HcSleepStage.awake)
      .fold(Duration.zero, (sum, e) => sum + e.value);

  /// What caregivers see of this summary (sent with the well-being summary
  /// when sharing is on). `null` when there is nothing to show.
  SharedWatch? shared(DateTime syncedAt) => hasData
      ? SharedWatch(
          source: source,
          heartRate: latestHeartRate?.value.round(),
          heartRateAt: latestHeartRate?.at,
          restingHeartRate: restingHeartRate?.round(),
          lowestToday: lowestHeartRateToday?.round(),
          highestToday: highestHeartRateToday?.round(),
          oxygen: latestOxygen?.value.round(),
          oxygenAt: latestOxygen?.at,
          sleepMinutes: lastNight.isEmpty ? null : lastNightAsleep.inMinutes,
          syncedAt: syncedAt,
        )
      : null;

  /// A readable name for a Health Connect source (an app name or its
  /// Android package name).
  static String appName(String source) => switch (source) {
    'com.xiaomi.wearable' => 'Mi Fitness',
    'com.mi.health' => 'Mi Fitness',
    'com.xiaomi.hm.health' => 'Zepp Life',
    'com.sec.android.app.shealth' => 'Samsung Health',
    'com.google.android.apps.fitness' => 'Google Fit',
    'com.fitbit.FitbitMobile' => 'Fitbit',
    'com.huawei.health' => 'Huawei Health',
    'com.garmin.android.apps.connectmobile' => 'Garmin Connect',
    _ => source,
  };
}

/// The watch readings an elderly user shares with caregivers who may see
/// their well-being summary: the latest heart rate and blood oxygen, the
/// resting heart rate, today's range and last night's sleep. Stored inside
/// `wellbeing_summaries/{elderlyUserId}`.
class SharedWatch {
  const SharedWatch({
    required this.syncedAt,
    this.source,
    this.heartRate,
    this.heartRateAt,
    this.restingHeartRate,
    this.lowestToday,
    this.highestToday,
    this.oxygen,
    this.oxygenAt,
    this.sleepMinutes,
  });

  factory SharedWatch.fromMap(Map<String, dynamic> map) => SharedWatch(
    syncedAt: DateTime.parse(map['syncedAt'] as String),
    source: map['source'] as String?,
    heartRate: (map['heartRate'] as num?)?.toInt(),
    heartRateAt: DateTime.tryParse(map['heartRateAt'] as String? ?? ''),
    restingHeartRate: (map['restingHeartRate'] as num?)?.toInt(),
    lowestToday: (map['lowestToday'] as num?)?.toInt(),
    highestToday: (map['highestToday'] as num?)?.toInt(),
    oxygen: (map['oxygen'] as num?)?.toInt(),
    oxygenAt: DateTime.tryParse(map['oxygenAt'] as String? ?? ''),
    sleepMinutes: (map['sleepMinutes'] as num?)?.toInt(),
  );

  /// When the elderly user's phone last read the watch.
  final DateTime syncedAt;

  /// The watch's app, e.g. "Mi Fitness".
  final String? source;

  /// Beats a minute.
  final int? heartRate;
  final DateTime? heartRateAt;
  final int? restingHeartRate;
  final int? lowestToday;
  final int? highestToday;

  /// Per cent.
  final int? oxygen;
  final DateTime? oxygenAt;

  /// Time asleep last night (without time awake).
  final int? sleepMinutes;

  Map<String, dynamic> toMap() => {
    'syncedAt': syncedAt.toIso8601String(),
    'source': source,
    'heartRate': heartRate,
    'heartRateAt': heartRateAt?.toIso8601String(),
    'restingHeartRate': restingHeartRate,
    'lowestToday': lowestToday,
    'highestToday': highestToday,
    'oxygen': oxygen,
    'oxygenAt': oxygenAt?.toIso8601String(),
    'sleepMinutes': sleepMinutes,
  };
}
