import 'package:flutter/material.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BrandMarkPainter(
        accent: Colors.white,
        detail: const Color(0xFF39C6B2),
        highlight: const Color(0xFFFFC857),
        background: onDark
            ? Colors.white.withValues(alpha: 0.14)
            : const Color(0xFF102A43),
      ),
    );
  }
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.compact = false, this.onDark = false});

  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final titleColor = onDark ? Colors.white : const Color(0xFF102A43);
    final subtitleColor = onDark ? Colors.white70 : const Color(0xFF627D98);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: compact ? 36 : 48, onDark: onDark),
        const SizedBox(width: 12),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gestion Classe',
              style: TextStyle(
                color: titleColor,
                fontSize: compact ? 16 : 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'PRO',
              style: TextStyle(
                color: onDark
                    ? const Color(0xFFFFC857)
                    : const Color(0xFF175CD3),
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
              ),
            ),
            if (!compact)
              Text(
                'Le suivi clair, en équipe.',
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({
    required this.accent,
    required this.detail,
    required this.highlight,
    required this.background,
  });

  final Color accent;
  final Color detail;
  final Color highlight;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = size.width * 0.26;
    final mark = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.drawRRect(mark, Paint()..color = background);

    final center = Offset(size.width / 2, size.height * 0.56);
    final bookWidth = size.width * 0.58;
    final bookHeight = size.height * 0.34;
    final left = center.dx - bookWidth / 2;
    final right = center.dx + bookWidth / 2;
    final top = center.dy - bookHeight / 2;
    final bottom = center.dy + bookHeight / 2;

    final bookPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(center.dx, bottom)
      ..lineTo(left + size.width * 0.03, bottom - size.width * 0.04)
      ..lineTo(left + size.width * 0.03, top)
      ..quadraticBezierTo(
        center.dx - size.width * 0.11,
        top - size.width * 0.05,
        center.dx,
        top + size.width * 0.06,
      )
      ..quadraticBezierTo(
        center.dx + size.width * 0.11,
        top - size.width * 0.05,
        right - size.width * 0.03,
        top,
      )
      ..lineTo(right - size.width * 0.03, bottom - size.width * 0.04)
      ..close();
    canvas.drawPath(path, bookPaint);

    final spinePaint = Paint()
      ..color = detail
      ..strokeWidth = size.width * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, top + size.height * 0.08),
      Offset(center.dx, bottom - size.height * 0.035),
      spinePaint,
    );

    final sparkPaint = Paint()..color = highlight;
    final spark = Path()
      ..moveTo(center.dx, size.height * 0.15)
      ..lineTo(center.dx + size.width * 0.06, size.height * 0.26)
      ..lineTo(center.dx + size.width * 0.17, size.height * 0.31)
      ..lineTo(center.dx + size.width * 0.06, size.height * 0.36)
      ..lineTo(center.dx, size.height * 0.48)
      ..lineTo(center.dx - size.width * 0.06, size.height * 0.36)
      ..lineTo(center.dx - size.width * 0.17, size.height * 0.31)
      ..lineTo(center.dx - size.width * 0.06, size.height * 0.26)
      ..close();
    canvas.drawPath(spark, sparkPaint);
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return oldDelegate.accent != accent ||
        oldDelegate.detail != detail ||
        oldDelegate.highlight != highlight ||
        oldDelegate.background != background;
  }
}
