import 'dart:io';

import 'package:bakery_cost_manager/data/app_repository.dart';
import 'package:bakery_cost_manager/models/daily_record.dart';
import 'package:bakery_cost_manager/models/ingredient.dart';
import 'package:bakery_cost_manager/models/product.dart';
import 'package:bakery_cost_manager/models/recipe.dart';
import 'package:bakery_cost_manager/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

/// 손익 계산(마감 스냅샷 / 폐기 손실) + 이동평균 엔진 + 샘플 데이터 일관성
///
/// 기준 데이터: 밀가루 1,000g @2원 → 제품 1개당 원가 100원, 판매가 1,000원
///   레시피: 1배치 10개, 밀가루 500g  →  500 × 2 / 10 = 100원
void main() {
  late Directory tempDir;
  late AppRepository repo;
  late AppState state;

  const flourId = 'i_flour';
  const productId = 'p_bread';
  const day = '2026-01-10';

  Future<void> buildFixture() async {
    await repo.saveIngredient(
      Ingredient(id: flourId, name: '밀가루', baseUnit: 'g'),
    );
    await state.addLedgerEntry(
      PurchaseEntry(
        id: 'pe_1',
        ingredientId: flourId,
        date: DateTime(2026, 1, 1),
        type: LedgerType.inbound,
        quantity: 1000,
        unitCost: 2,
      ),
    );
    await repo.saveProduct(
      Product(id: productId, name: '식빵', sellingPrice: 1000),
    );
    await repo.saveRecipe(
      Recipe(
        id: 'r_1',
        productId: productId,
        batchYield: 10,
        items: [RecipeItem(ingredientId: flourId, quantity: 500)],
      ),
    );
  }

  DailyRecord dayRecord({required int produced, required int remain}) {
    state.setDate(DateTime(2026, 1, 10));
    final r = state.todayRecord;
    r.production[productId] = produced;
    r.remain[productId] = remain;
    return r;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('bakemate_pnl_');
    repo = AppRepository();
    await repo.init(seed: false, overridePath: tempDir.path);
    state = AppState(repo)..init();
    await buildFixture();
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('폐기 손실을 포함한 일별 손익', () {
    test('개당 원가가 레시피·이동평균 단가에서 계산된다', () {
      final product = repo.productById(productId)!;
      expect(state.calculator.calculate(product).unitCost, closeTo(100, 1e-9));
    });

    test('생산 10 / 잔량 3 → 매출 7,000, 판매원가 700, 폐기 300, 이익 6,000', () {
      final r = dayRecord(produced: 10, remain: 3);

      expect(state.revenueOf(r), closeTo(7000, 1e-9));
      expect(state.costOf(r), closeTo(700, 1e-9));
      expect(state.wasteCostOf(r), closeTo(300, 1e-9));
      expect(state.productionCostOf(r), closeTo(1000, 1e-9));
      expect(state.profitOf(r), closeTo(6000, 1e-9));
    });

    test('판매원가 + 폐기원가 = 생산원가 전체', () {
      final r = dayRecord(produced: 10, remain: 4);
      expect(
        state.costOf(r) + state.wasteCostOf(r),
        closeTo(state.productionCostOf(r), 1e-9),
      );
    });

    test('잔량이 0이면 폐기 손실이 0이다', () {
      final r = dayRecord(produced: 10, remain: 0);
      expect(state.wasteCostOf(r), 0);
      expect(state.profitOf(r), closeTo(10000 - 1000, 1e-9));
    });

    test('잔량이 생산량을 넘어도 폐기 수량은 생산량을 넘지 않는다', () {
      final r = dayRecord(produced: 10, remain: 25);
      expect(state.wasteCostOf(r), closeTo(1000, 1e-9));
      expect(state.revenueOf(r), 0);
      expect(state.costOf(r), 0);
    });
  });

  group('마감 스냅샷', () {
    test('마감 후 재료 단가가 올라도 마감한 날의 손익은 변하지 않는다', () async {
      final r = dayRecord(produced: 10, remain: 3);
      state.applyClosingSnapshot(r);
      await state.saveRecord(r);
      await state.setLocked(day, true);

      final profitBefore = state.profitOf(r);

      // 밀가루 2원 → 평균 3원 으로 인상 (개당 원가 100 → 150)
      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_2',
          ingredientId: flourId,
          date: DateTime(2026, 1, 12),
          type: LedgerType.inbound,
          quantity: 1000,
          unitCost: 4,
        ),
      );
      final product = repo.productById(productId)!;
      expect(state.calculator.calculate(product).unitCost, closeTo(150, 1e-9));

      expect(state.profitOf(r), closeTo(profitBefore, 1e-9));
      expect(state.wasteCostOf(r), closeTo(300, 1e-9));
      expect(state.costOf(r), closeTo(700, 1e-9));
    });

    test('스냅샷이 없는 기록은 현재 단가를 따라간다', () async {
      final r = dayRecord(produced: 10, remain: 3);
      await state.saveRecord(r);
      expect(state.wasteCostOf(r), closeTo(300, 1e-9));

      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_2',
          ingredientId: flourId,
          date: DateTime(2026, 1, 12),
          type: LedgerType.inbound,
          quantity: 1000,
          unitCost: 4,
        ),
      );
      expect(state.wasteCostOf(r), closeTo(450, 1e-9));
    });

    test('마감 후 판매가를 바꿔도 마감한 날의 매출은 변하지 않는다', () async {
      final r = dayRecord(produced: 10, remain: 3);
      state.applyClosingSnapshot(r);
      await state.saveRecord(r);

      final product = repo.productById(productId)!;
      product.sellingPrice = 2000;
      await state.saveProduct(product);

      expect(state.revenueOf(r), closeTo(7000, 1e-9));
    });

    test('스냅샷은 JSON 저장/복원 후에도 유지된다', () {
      final r = dayRecord(produced: 10, remain: 3);
      state.applyClosingSnapshot(r);

      final restored = DailyRecord.fromJson(r.toJson());
      expect(restored.hasSnapshot, isTrue);
      expect(restored.unitCostSnapshot[productId], closeTo(100, 1e-9));
      expect(restored.priceSnapshot[productId], 1000);
      expect(restored.productionCost, closeTo(1000, 1e-9));
    });

    test('구버전 JSON(스냅샷 필드 없음)도 읽을 수 있다', () {
      final restored = DailyRecord.fromJson({
        'dateKey': day,
        'production': {productId: 5},
        'remain': {productId: 1},
        'productionCost': 123.0,
        'locked': true,
      });
      expect(restored.hasSnapshot, isFalse);
      expect(restored.unitCostSnapshot, isEmpty);
      expect(restored.priceSnapshot, isEmpty);
      expect(restored.locked, isTrue);
    });
  });

  group('이동평균 단가 엔진', () {
    test('입고 단가가 다르면 가중평균으로 갱신된다', () async {
      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_2',
          ingredientId: flourId,
          date: DateTime(2026, 1, 2),
          type: LedgerType.inbound,
          quantity: 1000,
          unitCost: 4,
        ),
      );
      final i = repo.ingredientById(flourId)!;
      expect(i.currentStock, closeTo(2000, 1e-9));
      expect(i.avgUnitCost, closeTo(3, 1e-9));
    });

    test('출고는 재고만 줄이고 평균단가는 유지한다', () async {
      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_out',
          ingredientId: flourId,
          date: DateTime(2026, 1, 3),
          type: LedgerType.outbound,
          quantity: 400,
          unitCost: 0,
        ),
      );
      final i = repo.ingredientById(flourId)!;
      expect(i.currentStock, closeTo(600, 1e-9));
      expect(i.avgUnitCost, closeTo(2, 1e-9));
    });

    test('원장을 삭제하면 처음부터 재생해 재고·단가가 일관된다', () async {
      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_2',
          ingredientId: flourId,
          date: DateTime(2026, 1, 2),
          type: LedgerType.inbound,
          quantity: 1000,
          unitCost: 4,
        ),
      );
      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_out',
          ingredientId: flourId,
          date: DateTime(2026, 1, 3),
          type: LedgerType.outbound,
          quantity: 500,
          unitCost: 0,
        ),
      );

      // 첫 입고(2원)를 삭제 → 남은 기록: 1,000g @4 입고 후 500g 출고
      await state.deleteLedgerEntry('pe_1');
      final i = repo.ingredientById(flourId)!;
      expect(i.currentStock, closeTo(500, 1e-9));
      expect(i.avgUnitCost, closeTo(4, 1e-9));
    });

    test('재고보다 많이 출고하면 재고는 0으로 처리된다', () async {
      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_out',
          ingredientId: flourId,
          date: DateTime(2026, 1, 3),
          type: LedgerType.outbound,
          quantity: 5000,
          unitCost: 0,
        ),
      );
      expect(repo.ingredientById(flourId)!.currentStock, 0);
    });
  });

  group('샘플 데이터 일관성', () {
    test('모든 샘플 재료의 현재고가 원장 입고 합계와 일치한다', () async {
      await Hive.close();
      final dir = await Directory.systemTemp.createTemp('bakemate_seed_');
      addTearDown(() async {
        await Hive.close();
        if (dir.existsSync()) await dir.delete(recursive: true);
      });

      final seeded = AppRepository();
      await seeded.init(seed: true, overridePath: dir.path);

      expect(seeded.ingredients, isNotEmpty);
      for (final ing in seeded.ingredients) {
        final inbound = seeded
            .ledgerFor(ing.id)
            .where((e) => e.type == LedgerType.inbound)
            .fold<double>(0, (a, e) => a + e.quantity);
        expect(
          inbound,
          closeTo(ing.currentStock, 1e-9),
          reason: '${ing.name}: 원장 입고 합계와 현재고가 달라야 할 이유가 없다',
        );
      }
    });
  });
}
