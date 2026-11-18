import 'package:flutter/material.dart';

import 'tokens.dart';

/// Logo Prolog: quadrado arredondado com chevrons (mesmo desenho do client React).
class PrologLogo extends StatelessWidget {
  const PrologLogo({super.key, this.size = 36, this.showName = true, this.color = AppColors.white});

  final double size;
  final bool showName;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: Size.square(size), painter: _LogoPainter()),
        if (showName) ...[
          const SizedBox(width: AppSpace.s2),
          Text('Prolog', style: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w600, fontSize: size * .62, color: color)),
        ],
      ],
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(11 * s)),
      Paint()..color = AppColors.white.withValues(alpha: .12),
    );
    Paint stroke(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Path chevron(double y) => Path()
      ..moveTo(11 * s, (y + 8) * s)
      ..lineTo(20 * s, y * s)
      ..lineTo(29 * s, (y + 8) * s);
    canvas.drawPath(chevron(14), stroke(AppColors.white));
    canvas.drawPath(chevron(22), stroke(AppColors.cyan500));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Padrão gráfico de chevrons usado no fundo do login.
class ChevronPattern extends StatelessWidget {
  const ChevronPattern({super.key, this.size = 240});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _PatternPainter()));
}

class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 240;
    final box = Paint()
      ..color = AppColors.white.withValues(alpha: .16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10 * s;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(16 * s, 16 * s, 96 * s, 96 * s), Radius.circular(26 * s)), box);
    for (final (y, alpha) in [(40.0, 1.0), (72.0, .7), (104.0, .4)]) {
      canvas.drawPath(
        Path()
          ..moveTo(140 * s, (y + 32) * s)
          ..lineTo(176 * s, y * s)
          ..lineTo(212 * s, (y + 32) * s),
        Paint()
          ..color = AppColors.cyan500.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12 * s
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
