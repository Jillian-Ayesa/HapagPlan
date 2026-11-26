import 'package:flutter/widgets.dart';

/// The thin-line icons from the design's bottom bar, drawn on a 24×24 grid.
enum NavIconType { home, calendar, sparkle, utensils, bag }

class NavIcon extends StatelessWidget {
  const NavIcon(this.type, {super.key, required this.color, this.size = 24});

  final NavIconType type;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _NavIconPainter(type, color),
    );
  }
}

class _NavIconPainter extends CustomPainter {
  const _NavIconPainter(this.type, this.color);

  final NavIconType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    switch (type) {
      case NavIconType.home:
        _home(canvas, stroke);
      case NavIconType.calendar:
        _calendar(canvas, stroke, fill);
      case NavIconType.sparkle:
        _sparkle(canvas, stroke, fill);
      case NavIconType.utensils:
        _utensils(canvas, stroke);
      case NavIconType.bag:
        _bag(canvas, stroke);
    }
  }

  // House with rounded corners and a small smile.
  void _home(Canvas canvas, Paint stroke) {
    final house = Path()
      ..moveTo(4, 10.6)
      ..quadraticBezierTo(4, 9.6, 4.8, 9)
      ..lineTo(10.8, 4.4)
      ..quadraticBezierTo(12, 3.5, 13.2, 4.4)
      ..lineTo(19.2, 9)
      ..quadraticBezierTo(20, 9.6, 20, 10.6)
      ..lineTo(20, 17)
      ..quadraticBezierTo(20, 20.5, 16.5, 20.5)
      ..lineTo(7.5, 20.5)
      ..quadraticBezierTo(4, 20.5, 4, 17)
      ..close();
    canvas.drawPath(house, stroke);
    canvas.drawPath(
      Path()
        ..moveTo(9.6, 15.6)
        ..quadraticBezierTo(12, 17.6, 14.4, 15.6),
      stroke,
    );
  }

  // Calendar page with two rings and a 3×2 grid of dots.
  void _calendar(Canvas canvas, Paint stroke, Paint fill) {
    canvas.drawRRect(
      RRect.fromLTRBR(3.5, 5.5, 20.5, 20.5, const Radius.circular(4)),
      stroke,
    );
    canvas.drawLine(const Offset(3.5, 10), const Offset(20.5, 10), stroke);
    canvas.drawLine(const Offset(8, 3.5), const Offset(8, 7), stroke);
    canvas.drawLine(const Offset(16, 3.5), const Offset(16, 7), stroke);
    for (final y in const [13.6, 17.0]) {
      for (final x in [8.0, 12.0, 16.0]) {
        canvas.drawCircle(Offset(x, y), 1, fill);
      }
    }
  }

  // A large outlined four-point star with a small filled one.
  void _sparkle(Canvas canvas, Paint stroke, Paint fill) {
    canvas.drawPath(_star(const Offset(10, 14), 6.5, 0.9), stroke);
    canvas.drawPath(_star(const Offset(17.5, 6.5), 3.2, 0.45), fill);
  }

  Path _star(Offset c, double r, double pinch) {
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + pinch, c.dy - pinch, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + pinch, c.dy + pinch, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - pinch, c.dy + pinch, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - pinch, c.dy - pinch, c.dx, c.dy - r)
      ..close();
  }

  // Fork, upside-down spoon and knife side by side.
  void _utensils(Canvas canvas, Paint stroke) {
    // Fork: cup-shaped head on a stem.
    canvas.drawPath(
      Path()
        ..moveTo(4, 3.5)
        ..lineTo(4, 7.6)
        ..quadraticBezierTo(4, 10.6, 6.6, 10.6)
        ..quadraticBezierTo(9.2, 10.6, 9.2, 7.6)
        ..lineTo(9.2, 3.5),
      stroke,
    );
    canvas.drawLine(const Offset(6.6, 10.6), const Offset(6.6, 20.5), stroke);
    // Spoon: stem from the top, bowl at the bottom.
    canvas.drawLine(const Offset(12.6, 3.5), const Offset(12.6, 14.4), stroke);
    canvas.drawCircle(const Offset(12.6, 17.4), 3, stroke);
    // Knife: straight spine with a rounded blade.
    canvas.drawPath(
      Path()
        ..moveTo(17.4, 20.5)
        ..lineTo(17.4, 3.8)
        ..quadraticBezierTo(20.6, 5, 20.6, 10)
        ..lineTo(20.6, 12.4)
        ..lineTo(17.4, 12.4),
      stroke,
    );
  }

  // Shopping bag that widens to a rounded base, with a smile-shaped handle.
  void _bag(Canvas canvas, Paint stroke) {
    final bag = Path()
      ..moveTo(6.6, 4.5)
      ..lineTo(17.4, 4.5)
      ..quadraticBezierTo(18.6, 4.5, 18.9, 5.7)
      ..lineTo(20.3, 16.6)
      ..quadraticBezierTo(20.8, 20.5, 16.8, 20.5)
      ..lineTo(7.2, 20.5)
      ..quadraticBezierTo(3.2, 20.5, 3.7, 16.6)
      ..lineTo(5.1, 5.7)
      ..quadraticBezierTo(5.4, 4.5, 6.6, 4.5)
      ..close();
    canvas.drawPath(bag, stroke);
    canvas.drawPath(
      Path()
        ..moveTo(9, 8.4)
        ..quadraticBezierTo(12, 11.6, 15, 8.4),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_NavIconPainter old) =>
      old.type != type || old.color != color;
}
