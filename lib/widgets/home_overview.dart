import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/dimensions.dart';
import 'advent_panel.dart';

class HomeOverview extends StatelessWidget {
  const HomeOverview({super.key, required this.total, required this.usedToday});

  final int total;
  final int usedToday;

  @override
  Widget build(BuildContext context) {
    final description = total == 0
        ? 'Dine konkurrencer samlet ét sted.'
        : '$usedToday af $total klaret i dag';
    return AdventPanel(
      label: 'Julesæsonen ${DateTime.now().year}',
      title: 'Mine kalendere',
      description: description,
      footer: total == 0
          ? null
          : ExcludeSemantics(
              child: LinearProgressIndicator(
                value: usedToday / total,
                minHeight: Dimensions.xs,
                borderRadius: BorderRadius.circular(Dimensions.xs),
                color: AppColors.frost,
                backgroundColor: AppColors.frost.withValues(alpha: .18),
              ),
            ),
    );
  }
}
