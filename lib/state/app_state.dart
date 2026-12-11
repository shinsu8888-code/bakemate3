import 'package:flutter/foundation.dart';

import '../core/utils.dart' as util;
import '../data/app_repository.dart';
import '../models/daily_record.dart';
import '../models/ingredient.dart';
import '../models/product.dart';
import '../models/recipe.dart';
import '../services/cost_calculator.dart';

/// 앱 전역 상태 (레포지토리 래핑 + 선택 날짜 관리)
class AppState extends ChangeNotifier {
  AppState(this.repo) : _date = DateTime.now();

  final AppRepository repo;
  late CostCalculator calculator;

  DateTime _date;
  DateTime get selectedDate => _date;
  String get dateKey => util.dateKey(_date);

  bool get isLocked => repo.isDateLocked(dateKey);

  void init() {
    calculator = CostCalculator(repo);
  }

  void setDate(DateTime d) {
    _date = DateTime(d.year, d.month, d.day);
    notifyListeners();
  }

  void refresh() => notifyListeners();

  // ---------- Products ----------
  List<Product> get products => repo.products;
  List<Product> get activeProducts => repo.activeProducts;
  List<Product> get inactiveProducts => repo.inactiveProducts;

  Future<void> saveProduct(Product p) async {
    await repo.saveProduct(p);
    notifyListeners();
  }

  Future<void> deleteProduct(String id) async {
    await repo.deleteProduct(id);
    notifyListeners();
  }

  // ---------- Ingredients ----------
  List<Ingredient> get ingredients => repo.ingredients;
  List<Ingredient> get activeIngredients => repo.activeIngredients;
  List<Ingredient> get lowStockIngredients => repo.lowStockIngredients;

  double get totalStockValue =>
      repo.ingredients.fold(0.0, (a, b) => a + b.stockValue);

  Future<void> saveIngredient(Ingredient i) async {
    await repo.saveIngredient(i);
    notifyListeners();
  }

  Future<void> deleteIngredient(String id) async {
    await repo.deleteIngredient(id);
    notifyListeners();
  }

  // ---------- Ledger ----------
  List<PurchaseEntry> get ledger => repo.ledger;
  List<PurchaseEntry> ledgerFor(String ingredientId) =>
      repo.ledgerFor(ingredientId);

  Future<void> addLedgerEntry(PurchaseEntry e) async {
    await repo.addLedgerEntry(e);
    notifyListeners();
  }

  Future<void> deleteLedgerEntry(String id) async {
    await repo.deleteLedgerEntry(id);
    notifyListeners();
  }

  double get totalPurchasesThisMonth {
    final now = DateTime.now();
    return repo.ledger
        .where(
          (e) =>
              e.type == LedgerType.inbound &&
              e.date.year == now.year &&
              e.date.month == now.month,
        )
        .fold(0.0, (a, b) => a + b.amount);
  }

  // ---------- Recipes ----------
  List<Recipe> get recipes => repo.recipes;
  Recipe? recipeForProduct(String productId) =>
      repo.recipeForProduct(productId);

  Future<void> saveRecipe(Recipe r) async {
    await repo.saveRecipe(r);
    notifyListeners();
  }

  Future<void> deleteRecipe(String id) async {
    await repo.deleteRecipe(id);
    notifyListeners();
  }

  // ---------- Daily ----------
  DailyRecord get todayRecord => repo.recordFor(dateKey, createIfMissing: true);

  DailyRecord? get selectedRecord => repo.recordOrNull(dateKey);

  List<DailyRecord> get records => repo.dailyRecords;

  Future<void> saveRecord(DailyRecord r) async {
    await repo.saveRecord(r);
    notifyListeners();
  }

  Future<void> setLocked(String key, bool locked) async {
    await repo.setDateLocked(key, locked);
    notifyListeners();
  }

  // ---------- Cost ----------
  List<Product> get costTargets => repo.activeProducts;

  // ---------- 일별 손익 (마감 스냅샷 우선) ----------
  //
  // 마감 확정된 기록은 확정 시점의 개당 원가·판매가를 쓴다.
  // 스냅샷이 없는 기록(미마감 / 구버전)은 현재 레시피·단가로 계산한다.
  // 손익 구조: 이익 = 매출 - 생산원가 전체(= 판매분 원가 + 폐기분 원가)

  /// 기록 기준 제품의 개당 원가
  double unitCostFor(DailyRecord? record, Product p) {
    final snap = record?.unitCostSnapshot[p.id];
    if (snap != null) return snap;
    return calculator.calculate(p).unitCost;
  }

  /// 기록 기준 제품의 판매가
  int priceFor(DailyRecord? record, Product p) =>
      record?.priceSnapshot[p.id] ?? p.sellingPrice;

  /// 폐기(잔량) 수량. 생산량을 넘을 수 없다.
  int _wasteQty(DailyRecord record, String productId) {
    final produced = record.production[productId] ?? 0;
    if (produced <= 0) return 0;
    final remain = record.remain[productId] ?? 0;
    if (remain <= 0) return 0;
    return remain > produced ? produced : remain;
  }

  double revenueOf(DailyRecord? record) {
    if (record == null) return 0;
    double total = 0;
    for (final p in repo.products) {
      final sold = record.salesOf(p.id);
      if (sold > 0) total += sold * priceFor(record, p);
    }
    return total;
  }

  /// 판매분 원가 (매출원가)
  double costOf(DailyRecord? record) {
    if (record == null) return 0;
    double total = 0;
    for (final p in repo.products) {
      final produced = record.production[p.id] ?? 0;
      if (produced <= 0) continue;
      final soldQty = produced - _wasteQty(record, p.id);
      if (soldQty > 0) total += unitCostFor(record, p) * soldQty;
    }
    return total;
  }

  /// 폐기(잔량) 원가: 팔리지 않고 남은 빵을 만드는 데 든 원가
  double wasteCostOf(DailyRecord? record) {
    if (record == null) return 0;
    double total = 0;
    for (final p in repo.products) {
      final w = _wasteQty(record, p.id);
      if (w > 0) total += unitCostFor(record, p) * w;
    }
    return total;
  }

  /// 생산 원가 전체 = 판매분 원가 + 폐기분 원가
  double productionCostOf(DailyRecord? record) {
    if (record == null) return 0;
    double total = 0;
    for (final p in repo.products) {
      final produced = record.production[p.id] ?? 0;
      if (produced > 0) total += unitCostFor(record, p) * produced;
    }
    return total;
  }

  /// 이익 = 매출 - 생산원가 전체 (폐기 손실 포함)
  double profitOf(DailyRecord? record) =>
      revenueOf(record) - productionCostOf(record);

  /// 마감 확정 시점의 개당 원가·판매가를 기록에 고정한다.
  /// 마감 확정 직전에 호출한다. 다시 마감하면 그 시점 값으로 다시 고정된다.
  void applyClosingSnapshot(DailyRecord record) {
    final unitCosts = <String, double>{};
    final prices = <String, int>{};
    double total = 0;
    for (final p in repo.products) {
      final produced = record.production[p.id] ?? 0;
      if (produced <= 0) continue;
      final unit = calculator.calculate(p).unitCost;
      unitCosts[p.id] = unit;
      prices[p.id] = p.sellingPrice;
      total += unit * produced;
    }
    record.unitCostSnapshot = unitCosts;
    record.priceSnapshot = prices;
    record.productionCost = total;
  }

  double get avgMarginRate {
    final costs = calculator
        .calculateAll(repo.activeProducts)
        .where((c) => c.hasRecipe && c.effectiveYield > 0)
        .toList();
    if (costs.isEmpty) return 0;
    return costs.fold(0.0, (a, b) => a + b.marginRate) / costs.length;
  }

  int get recipeMissingCount => repo.activeProducts
      .where((p) => repo.recipeForProduct(p.id) == null)
      .length;
}
