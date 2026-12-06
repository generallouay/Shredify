import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/meal_food_item.dart';
import '../../../core/providers/foods_provider.dart';
import '../../../core/utils/protein_suggest.dart';
import '../../shared/widgets/food_photo.dart';

/// Bottom sheet that suggests foods to cover a protein gap, leanest first.
/// Tapping a suggestion adds it via [onAdd] and keeps the sheet open with the
/// gap reduced, so several foods can be stacked (1 can tuna + 1 scoop...).
class HitProteinSheet extends ConsumerStatefulWidget {
  /// Protein still needed to reach today's goal, counting the meal being
  /// edited. Null when no goal is available.
  final double? dayRemaining;
  final double margin;
  final ValueChanged<MealFoodItem> onAdd;

  const HitProteinSheet({
    super.key,
    required this.dayRemaining,
    required this.margin,
    required this.onAdd,
  });

  @override
  ConsumerState<HitProteinSheet> createState() => _HitProteinSheetState();
}

enum _Mode { day, custom }

class _HitProteinSheetState extends ConsumerState<HitProteinSheet> {
  late _Mode _mode;
  final _customCtrl = TextEditingController();
  final _customFocus = FocusNode();

  /// Protein added from this sheet since it opened.
  double _added = 0;
  final List<String> _addedLabels = [];

  @override
  void initState() {
    super.initState();
    final rem = widget.dayRemaining;
    _mode = rem != null && rem > 0 ? _Mode.day : _Mode.custom;
    if (_mode == _Mode.custom) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _customFocus.requestFocus());
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _customFocus.dispose();
    super.dispose();
  }

  double? get _target => _mode == _Mode.day
      ? widget.dayRemaining
      : double.tryParse(_customCtrl.text.replaceAll(',', '.'));

  double? get _gap {
    final t = _target;
    return t == null ? null : t - _added;
  }

  void _add(ProteinSuggestion s) {
    widget.onAdd(s.toMealItem());
    setState(() {
      _added += s.protein;
      _addedLabels.add('${s.amountLabel} ${s.food.name}');
    });
  }

  void _setMode(_Mode m) {
    setState(() => _mode = m);
    if (m == _Mode.custom) _customFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final foods = ref.watch(foodsProvider).valueOrNull ?? const [];
    final gap = _gap;
    final suggestions = gap == null
        ? const <ProteinSuggestion>[]
        : suggestProtein(foods, gap: gap, margin: widget.margin);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scroll) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  const Text('Hit Protein',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<_Mode>(
                segments: [
                  ButtonSegment(
                    value: _Mode.day,
                    enabled: widget.dayRemaining != null,
                    label: Text(widget.dayRemaining == null
                        ? 'Close the day'
                        : widget.dayRemaining! > 0
                            ? 'Close the day · ${widget.dayRemaining!.toStringAsFixed(0)}g'
                            : 'Day goal reached'),
                  ),
                  const ButtonSegment(
                      value: _Mode.custom, label: Text('Custom amount')),
                ],
                selected: {_mode},
                showSelectedIcon: false,
                onSelectionChanged: (s) => _setMode(s.first),
              ),
            ),
            if (_mode == _Mode.custom)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  controller: _customCtrl,
                  focusNode: _customFocus,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Protein to eat',
                    suffixText: 'g',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: _GapLine(gap: gap, added: _added, color: color),
            ),
            if (_addedLabels.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text('Added: ${_addedLabels.join(' + ')}',
                    style:
                        const TextStyle(fontSize: 12, color: Colors.white54)),
              ),
            const Divider(height: 12),
            Expanded(
              child: gap != null && gap > 0 && suggestions.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No protein-rich foods yet.\nFoods need at least '
                          '20% of their calories from protein to show here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white38),
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: suggestions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _SuggestionTile(
                        s: suggestions[i],
                        onAdd: () => _add(suggestions[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GapLine extends StatelessWidget {
  final double? gap;
  final double added;
  final Color color;
  const _GapLine(
      {required this.gap, required this.added, required this.color});

  @override
  Widget build(BuildContext context) {
    final g = gap;
    if (g == null) {
      return const Text('Enter how much protein you want',
          style: TextStyle(color: Colors.white54));
    }
    if (g <= 0) {
      return Text(
        added > 0
            ? 'Target reached 🎯  (${(-g).toStringAsFixed(1)}g over)'
            : 'Nothing left to cover 🎯',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      );
    }
    return Text.rich(TextSpan(children: [
      TextSpan(
          text: '${g.toStringAsFixed(1)}g',
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 16)),
      const TextSpan(
          text: ' protein left  ·  leanest first',
          style: TextStyle(color: Colors.white54)),
    ]));
  }
}

class _SuggestionTile extends StatelessWidget {
  final ProteinSuggestion s;
  final VoidCallback onAdd;
  const _SuggestionTile({required this.s, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final diff = s.diff;
    final diffText = diff.abs() < 0.5
        ? 'spot on'
        : diff > 0
            ? '+${diff.toStringAsFixed(1)}g over'
            : '${(-diff).toStringAsFixed(1)}g short — stack another';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onAdd,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              FoodPhoto(
                photoPath: s.food.photoPath,
                width: 44,
                height: 44,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(s.food.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                              '${s.food.proteinPercent!.toStringAsFixed(0)}% P',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: color,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.amountLabel}'
                      '${s.units != null ? ' (${s.grams.toStringAsFixed(0)}g)' : ''}'
                      '  ·  ${s.protein.toStringAsFixed(1)}g P'
                      '  ·  ${s.kcal.toStringAsFixed(0)} kcal',
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(diffText,
                        style: const TextStyle(
                            fontSize: 11, color: Colors.white38)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.add_circle, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
