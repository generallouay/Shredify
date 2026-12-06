class DailyGoals {
  final double kcal;
  final double protein;
  final double fat;
  final double carbs;

  /// ± grams of protein a whole-unit suggestion (e.g. 1 can) may miss the
  /// target by in Hit Protein before it falls back to grams.
  final double proteinMargin;

  const DailyGoals({
    this.kcal = 2000,
    this.protein = 150,
    this.fat = 65,
    this.carbs = 200,
    this.proteinMargin = 10,
  });

  DailyGoals copyWith({
    double? kcal,
    double? protein,
    double? fat,
    double? carbs,
    double? proteinMargin,
  }) =>
      DailyGoals(
        kcal: kcal ?? this.kcal,
        protein: protein ?? this.protein,
        fat: fat ?? this.fat,
        carbs: carbs ?? this.carbs,
        proteinMargin: proteinMargin ?? this.proteinMargin,
      );
}
