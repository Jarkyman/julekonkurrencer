import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/dimensions.dart';

class AdventPanel extends StatelessWidget {
  const AdventPanel({
    super.key,
    required this.label,
    required this.title,
    required this.description,
    this.footer,
  });

  final String label;
  final String title;
  final String description;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.pine,
        borderRadius: BorderRadius.circular(Dimensions.panelRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.gutter),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final artwork =
                constraints.maxWidth >= 275 &&
                MediaQuery.textScalerOf(context)
                        .scale(Dimensions.displayText) <=
                    Dimensions.displayText * 1.15;
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.frost,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Dimensions.md),
                      Text(
                        title,
                        style: text.headlineLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: Dimensions.sm),
                      Text(
                        description,
                        style: text.bodyMedium?.copyWith(
                          color: const Color(0xFFE3EFE5),
                          height: 1.35,
                        ),
                      ),
                      if (footer case final content?) ...[
                        const SizedBox(height: Dimensions.md),
                        content,
                      ],
                    ],
                  ),
                ),
                if (artwork) ...[
                  const SizedBox(width: Dimensions.md),
                  const ExcludeSemantics(
                    child: CustomPaint(
                      size: Size.square(Dimensions.adventArtwork),
                      painter: _AdventDoors(),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AdventDoors extends CustomPainter {
  const _AdventDoors();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 96, size.height / 96);
    final ink = Paint()..color = AppColors.frost;
    final line = Paint()
      ..color = AppColors.frost.withValues(alpha: .52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    for (var row = 0; row < 2; row++) {
      for (var column = 0; column < 2; column++) {
        final left = 4.0 + column * 46;
        final top = 4.0 + row * 46;
        final frame = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, 38, 38),
          const Radius.circular(6),
        );
        if (row == 0 && column == 1) {
          canvas.drawRRect(frame, ink);
          final center = Offset(left + 19, top + 19);
          final star = Path()
            ..moveTo(center.dx, center.dy - 11)
            ..lineTo(center.dx + 3, center.dy - 3)
            ..lineTo(center.dx + 11, center.dy)
            ..lineTo(center.dx + 3, center.dy + 3)
            ..lineTo(center.dx, center.dy + 11)
            ..lineTo(center.dx - 3, center.dy + 3)
            ..lineTo(center.dx - 11, center.dy)
            ..lineTo(center.dx - 3, center.dy - 3)
            ..close();
          canvas.drawPath(star, Paint()..color = AppColors.pine);
        } else {
          canvas.drawRRect(frame, line);
          canvas.drawLine(
            Offset(left + 29, top + 16),
            Offset(left + 29, top + 22),
            line,
          );
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AdventDoors oldDelegate) => false;
}
