import '../../service/Local Database Service/local_database.dart';

/// How many tablets (or doses) of a medication reminder's medicine are
/// left, and how many are taken each time.
class MedicineStock {
  const MedicineStock({
    required this.reminderId,
    required this.left,
    required this.perDose,
    required this.setAt,
    this.lowNotified = false,
    this.takenDoses = const [],
  });

  factory MedicineStock.fromMap(Map<String, dynamic> map) => MedicineStock(
    reminderId: map['reminderId'] as String,
    left: (map['left'] as num).toInt(),
    perDose: (map['perDose'] as num?)?.toInt() ?? 1,
    setAt: DateTime.parse(map['setAt'] as String),
    lowNotified: map['lowNotified'] as bool? ?? false,
    takenDoses: (map['takenDoses'] as List? ?? const []).cast<String>(),
  );

  final String reminderId;
  final int left;
  final int perDose;

  /// When the count was last set (a refill), so a new refill can warn
  /// again.
  final DateTime setAt;

  /// "Running low" was already shown for this refill.
  final bool lowNotified;

  /// The doses (occurrence ids) already taken off this count, saved with
  /// it in one write: the same dose is never taken off twice.
  final List<String> takenDoses;

  /// Most dose ids kept (a few weeks of doses).
  static const int keepDoses = 60;

  MedicineStock copyWith({
    int? left,
    bool? lowNotified,
    List<String>? takenDoses,
  }) => MedicineStock(
    reminderId: reminderId,
    left: left ?? this.left,
    perDose: perDose,
    setAt: setAt,
    lowNotified: lowNotified ?? this.lowNotified,
    takenDoses: takenDoses ?? this.takenDoses,
  );

  Map<String, dynamic> toMap() => {
    'reminderId': reminderId,
    'left': left,
    'perDose': perDose,
    'setAt': setAt.toIso8601String(),
    'lowNotified': lowNotified,
    if (takenDoses.isNotEmpty) 'takenDoses': takenDoses,
  };
}

/// Medicine counts per reminder, kept on the phone.
class MedicineStockRepository {
  MedicineStockRepository(this.localDatabaseService);

  final LocalDatabaseService localDatabaseService;

  static const String collection = 'medicine_stock';

  Map<String, MedicineStock> all() => {
    for (final map in localDatabaseService.getCollection(collection))
      map['reminderId'] as String: MedicineStock.fromMap(map),
  };

  Future<void> save(MedicineStock stock) =>
      localDatabaseService.setCollection(collection, [
        for (final map in localDatabaseService.getCollection(collection))
          if (map['reminderId'] != stock.reminderId) map,
        stock.toMap(),
      ]);

  Future<void> remove(String reminderId) =>
      localDatabaseService.setCollection(collection, [
        for (final map in localDatabaseService.getCollection(collection))
          if (map['reminderId'] != reminderId) map,
      ]);
}
