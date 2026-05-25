import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models/cylinder_inspection.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  factory StatusBadge.forInspection(InspectionStatus status) {
    return switch (status) {
      InspectionStatus.draft => const StatusBadge(
        label: 'Draft',
        color: CtsPalette.slate,
        icon: Icons.description_outlined,
      ),
      InspectionStatus.complete => const StatusBadge(
        label: 'Complete',
        color: CtsPalette.success,
        icon: Icons.verified_outlined,
      ),
      InspectionStatus.emailed => const StatusBadge(
        label: 'Emailed',
        color: CtsPalette.info,
        icon: Icons.mark_email_read_outlined,
      ),
    };
  }

  factory StatusBadge.forCondition(ConditionRating rating) {
    return switch (rating) {
      ConditionRating.satisfactory => const StatusBadge(
        label: 'Satisfactory',
        color: CtsPalette.success,
        icon: Icons.check_circle_outline,
      ),
      ConditionRating.monitor => const StatusBadge(
        label: 'At Risk',
        color: CtsPalette.warning,
        icon: Icons.visibility_outlined,
      ),
      ConditionRating.unsatisfactory => const StatusBadge(
        label: 'Unsatisfactory',
        color: CtsPalette.orange,
        icon: Icons.error_outline,
      ),
      ConditionRating.critical => const StatusBadge(
        label: 'Critical',
        color: CtsPalette.danger,
        icon: Icons.warning_amber_rounded,
      ),
    };
  }

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
