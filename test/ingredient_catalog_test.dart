import 'dart:io';

import 'package:bakery_cost_manager/data/app_repository.dart';
import 'package:bakery_cost_manager/data/ingredient_catalog.dart';
import 'package:bakery_cost_manager/models/ingredient.dart';
import 'package:bakery_cost_manager/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

/// 단가표(엑셀) 일괄 불러오기
void main() {
  late Directory tempDir;
  late AppRepository repo;
  late AppState state;

  CatalogItem catalogItem(String name) =>
      kIngredientCatalog.firstWhere((c) => c.name == name);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('bakemate_catalog_');
    repo = AppRepository();
    await repo.init(seed: false, overridePath: tempDir.path);
    state = AppState(repo)..init();
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('단가표 데이터', () {
    test('134개이고 이름이 중복되지 않는다', () {
      expect(kIngredientCatalog.length, 134);
      final names = kIngredientCatalog.map((c) => c.name).toSet();
      expect(names.length, kIngredientCatalog.length);
    });

    test('수량·가격이 양수이고 단위는 g/ml/개 중 하나다', () {
      for (final c in kIngredientCatalog) {
        expect(c.quantity, greaterThan(0), reason: c.name);
        expect(c.price, greaterThan(0), reason: c.name);
        expect(['g', 'ml', '개'], contains(c.unit), reason: c.name);
      }
    });

    test('베이컨은 1kg 16,500원 → 1g당 16.5원', () {
      final c = catalogItem('베이컨(사조)');
      expect(c.unit, 'g');
      expect(c.quantity, 1000);
      expect(c.unitCost, closeTo(16.5, 1e-9));
    });

    test('베이커리치즈는 100매 19,000원 → 장당 190원', () {
      final c = catalogItem('베이커리치즈(서울)');
      expect(c.unit, '개');
      expect(c.quantity, 100);
      expect(c.unitCost, closeTo(190, 1e-9));
    });
  });

  group('일괄 불러오기', () {
    test('빈 상태에서 전부 새로 등록되고 재고 0, 단가는 가격/수량이다', () async {
      final r = await state.importIngredientCatalog(kIngredientCatalog);

      expect(r.added, 134);
      expect(r.updated, 0);
      expect(r.skipped, 0);
      expect(repo.ingredients.length, 134);

      for (final c in kIngredientCatalog) {
        final ing = repo.ingredients.firstWhere((i) => i.name == c.name);
        expect(ing.baseUnit, c.unit, reason: c.name);
        expect(ing.currentStock, 0, reason: c.name);
        expect(ing.avgUnitCost, closeTo(c.unitCost, 1e-9), reason: c.name);
      }
    });

    test('다시 불러와도 중복 등록되지 않는다', () async {
      await state.importIngredientCatalog(kIngredientCatalog);
      final r = await state.importIngredientCatalog(kIngredientCatalog);

      expect(r.added, 0);
      expect(r.updated, 134);
      expect(r.skipped, 0);
      expect(repo.ingredients.length, 134);
    });

    test('같은 이름·같은 단위의 기존 재료는 재고를 유지하고 단가만 바꾼다', () async {
      final c = catalogItem('S500');
      await repo.saveIngredient(
        Ingredient(id: 'i_s500', name: 'S500', baseUnit: 'g'),
      );
      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_old',
          ingredientId: 'i_s500',
          date: DateTime(2026, 1, 1),
          type: LedgerType.inbound,
          quantity: 300,
          unitCost: 10,
        ),
      );

      final r = await state.importIngredientCatalog([c]);

      expect(r.added, 0);
      expect(r.updated, 1);
      final ing = repo.ingredientById('i_s500')!;
      expect(ing.currentStock, closeTo(300, 1e-9));
      expect(ing.avgUnitCost, closeTo(c.unitCost, 1e-9));
    });

    test('같은 이름이어도 단위가 다르면 건드리지 않는다', () async {
      await repo.saveIngredient(
        Ingredient(id: 'i_s500', name: 'S500', baseUnit: '개'),
      );
      final r = await state.importIngredientCatalog([catalogItem('S500')]);

      expect(r.added, 0);
      expect(r.updated, 0);
      expect(r.skipped, 1);
      expect(repo.ingredientById('i_s500')!.avgUnitCost, 0);
      expect(repo.ledger, isEmpty);
    });

    test('불러온 뒤 과거 날짜 입고를 입력해도 기준 단가 기록에 지워지지 않는다', () async {
      final c = catalogItem('S500');
      await state.importIngredientCatalog([c]);
      final id = repo.ingredients.firstWhere((i) => i.name == 'S500').id;

      await state.addLedgerEntry(
        PurchaseEntry(
          id: 'pe_real',
          ingredientId: id,
          date: DateTime(2026, 1, 1),
          type: LedgerType.inbound,
          quantity: 100,
          unitCost: 12,
        ),
      );

      final ing = repo.ingredientById(id)!;
      expect(ing.currentStock, closeTo(100, 1e-9));
      expect(ing.avgUnitCost, closeTo(12, 1e-9));
    });
  });
}
