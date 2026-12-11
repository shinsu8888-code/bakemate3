import '../core/utils.dart';

/// 일별 생산 / 마감 기록 (날짜 1건 = 1레코드)
class DailyRecord {
  DailyRecord({
    required this.dateKey,
    Map<String, int>? production,
    Map<String, int>? remain,
    this.productionCost = 0,
    this.locked = false,
    DateTime? updatedAt,
    Map<String, double>? unitCostSnapshot,
    Map<String, int>? priceSnapshot,
  }) : production = production ?? <String, int>{},
       remain = remain ?? <String, int>{},
       unitCostSnapshot = unitCostSnapshot ?? <String, double>{},
       priceSnapshot = priceSnapshot ?? <String, int>{},
       updatedAt = updatedAt ?? DateTime.now();

  /// yyyy-MM-dd
  String dateKey;

  /// productId -> 생산 수량
  Map<String, int> production;

  /// productId -> 마감 잔량
  Map<String, int> remain;

  /// 해당일 생산 원가 합계 (마감 확정 시점 스냅샷, 참고용 저장값)
  /// 화면 집계는 이 값이 아니라 [unitCostSnapshot] 로 다시 계산한다.
  double productionCost;

  /// productId -> 마감 확정 시점의 개당 원가.
  /// 비어 있으면(구버전 기록 / 미마감) 현재 레시피·단가로 계산한다.
  Map<String, double> unitCostSnapshot;

  /// productId -> 마감 확정 시점의 판매가.
  Map<String, int> priceSnapshot;

  bool get hasSnapshot => unitCostSnapshot.isNotEmpty;

  bool locked;
  DateTime updatedAt;

  int get totalProduction => production.values.fold(0, (a, b) => a + b);

  int get totalRemain => remain.values.fold(0, (a, b) => a + b);

  int get totalSales => totalProduction - totalRemain;

  int salesOf(String productId) =>
      (production[productId] ?? 0) - (remain[productId] ?? 0);

  Map<String, dynamic> toJson() => {
    'dateKey': dateKey,
    'production': production,
    'remain': remain,
    'productionCost': productionCost,
    'unitCostSnapshot': unitCostSnapshot,
    'priceSnapshot': priceSnapshot,
    'locked': locked,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory DailyRecord.fromJson(Map<String, dynamic> json) => DailyRecord(
    dateKey: toStr(json['dateKey']),
    production: safeMap(
      json['production'],
    ).map((k, v) => MapEntry(k, toInt(v))),
    remain: safeMap(json['remain']).map((k, v) => MapEntry(k, toInt(v))),
    productionCost: toDouble(json['productionCost']),
    unitCostSnapshot: safeMap(
      json['unitCostSnapshot'],
    ).map((k, v) => MapEntry(k, toDouble(v))),
    priceSnapshot: safeMap(
      json['priceSnapshot'],
    ).map((k, v) => MapEntry(k, toInt(v))),
    locked: toBool(json['locked']),
    updatedAt: DateTime.tryParse(toStr(json['updatedAt'])) ?? DateTime.now(),
  );
}
