import 'package:flutter_test/flutter_test.dart';
import 'package:shredify/core/models/food.dart';
import 'package:shredify/core/models/meal_food_item.dart';
import 'package:shredify/core/utils/protein_suggest.dart';

const tuna = Food(
    id: 'tuna', name: 'Tuna', kcal: 119, protein: 27.8, fat: 1, carbs: 0,
    type: FoodType.canister, canSize: 150);
const powder = Food(
    id: 'whey', name: 'Protein powder', kcal: 390, protein: 79.9, fat: 0.3,
    carbs: 4, type: FoodType.unit, canSize: 30, unitLabel: 'Scoop');
const chicken = Food(
    id: 'chk', name: 'Chicken', kcal: 165, protein: 31, fat: 3.6, carbs: 0,
    type: FoodType.standard);
const rice = Food(
    id: 'rice', name: 'Rice', kcal: 130, protein: 2.7, fat: 0.3, carbs: 28,
    type: FoodType.standard);

void main() {
  final foods = [rice, chicken, powder, tuna];

  test('protein percent', () {
    expect(tuna.proteinPercent!.round(), 93);
    expect(powder.proteinPercent!.round(), 82);
  });

  test('40g gap: whole can of tuna, sorted leanest first, rice hidden', () {
    final s = suggestProtein(foods, gap: 40, margin: 10);
    expect(s.map((e) => e.food.id), ['tuna', 'whey', 'chk']);
    expect(s[0].units, 1);
    expect(s[0].protein, closeTo(41.7, 0.01));
    expect(s[0].amountLabel, '1 can');
    expect(s[0].toMealItem().method, MeasurementMethod.canister);
    expect(s[2].units, isNull);
    expect(s[2].grams, 130); // 40/31*100 = 129 -> 130
  });

  test('120g gap: 3 cans of tuna, 5 scoops', () {
    final s = suggestProtein(foods, gap: 120, margin: 10);
    expect(s[0].units, 3);
    expect(s[0].protein, closeTo(125.1, 0.01));
    expect(s[1].amountLabel, '5 Scoops');
  });

  test('gap a whole can misses by more than margin falls back to grams', () {
    // 20g: 0 cans not allowed, 1 can = 41.7 (+21.7) > 10 -> grams
    final s = suggestProtein(foods, gap: 20, margin: 10);
    final t = s.firstWhere((e) => e.food.id == 'tuna');
    expect(t.units, isNull);
    expect(t.grams, 70); // 20/27.8*100 = 71.9 -> 70
    final w = s.firstWhere((e) => e.food.id == 'whey');
    expect(w.units, 1); // 1 scoop = 24g, +4
  });

  test('stacking: 60g -> 1 whole can (not 215g) leaves 18.3g', () {
    final first = suggestProtein(foods, gap: 60, margin: 10).first;
    expect(first.units, 1);
    final left = 60 - first.protein;
    expect(left, closeTo(18.3, 0.01));
    final next = suggestProtein(foods, gap: left, margin: 10);
    expect(next.firstWhere((e) => e.food.id == 'whey').units, 1);
  });

  test('no gap, no suggestions', () {
    expect(suggestProtein(foods, gap: 0, margin: 10), isEmpty);
  });
}
