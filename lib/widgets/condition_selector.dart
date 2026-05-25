import 'package:flutter/material.dart';

import '../data/models/cylinder_inspection.dart';

class ConditionSelector extends StatelessWidget {
  const ConditionSelector({
    super.key,
    required this.value,
    required this.onChanged,
    required this.keyPrefix,
  });

  final ConditionRating? value;
  final ValueChanged<ConditionRating> onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _button(context, ConditionRating.satisfactory, 'satisfactory'),
        _button(context, ConditionRating.monitor, 'monitor'),
        _button(context, ConditionRating.unsatisfactory, 'unsatisfactory'),
        _button(context, ConditionRating.critical, 'critical'),
      ],
    );
  }

  Widget _button(BuildContext context, ConditionRating rating, String keyName) {
    final selected = value == rating;
    return ChoiceChip(
      key: ValueKey('$keyPrefix-$keyName'),
      selected: selected,
      avatar: Icon(_icon(rating), size: 18),
      label: Text(rating.label),
      onSelected: (_) => onChanged(rating),
    );
  }

  IconData _icon(ConditionRating rating) => switch (rating) {
    ConditionRating.satisfactory => Icons.check_circle_outline,
    ConditionRating.monitor => Icons.visibility_outlined,
    ConditionRating.unsatisfactory => Icons.error_outline,
    ConditionRating.critical => Icons.warning_amber_rounded,
  };
}
