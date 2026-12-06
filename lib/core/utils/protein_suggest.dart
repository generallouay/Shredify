import '../models/food.dart';
import '../models/meal_food_item.dart';

/// One way to cover a protein gap with a single food.
class ProteinSuggestion {
  final Food food;

  /// Whole units (cans, scoops...) when the food is countable and a whole
  /// count lands within the margin; otherwise null and [grams] is used.
  final int? units;
  final double grams;
  final double protein;
  final double kcal;

  /// protein − gap: positive means a little over, negative a little short.
  final double diff;

  const ProteinSuggestion({
    required this.food,
    required this.units,
    required this.grams,
    required this.protein,
    required this.kcal,
    required this.diff,
  });

  String get amountLabel => units != null
      ? '$units ${food.unitLabelFor(units!.toDouble())}'
      : '${grams.toStringAsFixed(0)}g';

  MealFoodItem toMealItem() => MealFoodItem(
        id: '',
        mealId: '',
        foodId: food.id,
        method: units != null
            ? MeasurementMethod.canister
            : MeasurementMethod.standard,
        canCount: units?.toDouble(),
        weightGrams: units == null ? grams : null,
        food: food,
      );
}

/// Foods below this protein % of calories (rice, oil, bread...) are left out.
const double minProteinPercent = 20;

/// Suggests, for each protein-rich food, an amount that covers [gap] grams of
/// protein, sorted leanest first (highest protein % of calories).
///
/// Countable foods are suggested in whole units: the nearest count when it
/// lands within ±[margin] grams of the gap, else the largest count that stays
/// under it. Only when a single unit overshoots by more than the margin is the
/// food suggested in grams (rounded to 5g), like non-countable foods.
List<ProteinSuggestion> suggestProtein(
  List<Food> foods, {
  required double gap,
  required double margin,
}) {
  if (gap <= 0) return const [];
  final out = <ProteinSuggestion>[];
  for (final f in foods) {
    final pct = f.proteinPercent;
    if (pct == null || pct < minProteinPercent || f.protein <= 0) continue;

    final perUnitGrams = f.isCountable ? f.canSize : null;
    if (perUnitGrams != null && perUnitGrams > 0) {
      final perUnitProtein = perUnitGrams * f.protein / 100;
      // Nearest whole count if it lands within the margin; otherwise the
      // largest whole count that stays under the gap (the rest gets stacked
      // with another food). Grams only when even one unit overshoots.
      var n = (gap / perUnitProtein).round();
      if (n < 1 || (n * perUnitProtein - gap).abs() > margin) {
        n = (gap / perUnitProtein).floor();
      }
      if (n >= 1) {
        final protein = n * perUnitProtein;
        final grams = n * perUnitGrams;
        out.add(ProteinSuggestion(
          food: f,
          units: n,
          grams: grams,
          protein: protein,
          kcal: grams * f.kcal / 100,
          diff: protein - gap,
        ));
        continue;
      }
    }

    var grams = (gap / f.protein * 100 / 5).round() * 5.0;
    if (grams < 5) grams = 5;
    final protein = grams * f.protein / 100;
    out.add(ProteinSuggestion(
      food: f,
      units: null,
      grams: grams,
      protein: protein,
      kcal: grams * f.kcal / 100,
      diff: protein - gap,
    ));
  }
  out.sort((a, b) => b.food.proteinPercent!.compareTo(a.food.proteinPercent!));
  return out;
}
