import 'package:flutter/material.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/widgets/category_pill.dart';

/// Sent/Received switch, followed by the categories that match it.
class DirectionPicker extends StatelessWidget {
  final ExpenseCategory selected;
  final ValueChanged<ExpenseCategory> onChanged;

  final String outLabel;
  final String inLabel;

  const DirectionPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.outLabel = 'Sent',
    this.inLabel = 'Received',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(outLabel), icon: const Icon(Icons.north_east)),
              ButtonSegment(value: true, label: Text(inLabel), icon: const Icon(Icons.south_west)),
            ],
            selected: {selected.isIncome},
            onSelectionChanged: (val) =>
                onChanged(val.first ? ExpenseCategory.received : ExpenseCategory.other),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppColors.lime,
              selectedForegroundColor: AppColors.black,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Category', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cat in ExpenseCategory.values)
              if (cat.isIncome == selected.isIncome)
                CategoryPill(category: cat, isSelected: selected == cat, onTap: () => onChanged(cat)),
          ],
        ),
      ],
    );
  }
}
