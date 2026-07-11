import 'package:flutter/material.dart';

/// V-rating badge. Text-based (not color-only) so it stays legible for
/// colorblind users; uses the tertiary role exclusively per the theme.
class VRatingBadge extends StatelessWidget {
  const VRatingBadge({super.key, required this.vGrade});

  final int vGrade;

  String get _label => vGrade < 0 ? 'VB' : 'V$vGrade';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.tertiary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        _label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: scheme.onTertiary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
