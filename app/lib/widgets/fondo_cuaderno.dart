import 'package:flutter/material.dart';

import '../app.dart';

/// Fondo de papel cuadriculado, como una hoja de cuaderno.
class FondoCuaderno extends StatelessWidget {
  const FondoCuaderno({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _Cuadricula(),
      child: child,
    );
  }
}

class _Cuadricula extends CustomPainter {
  static const _lado = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colores.papel);
    final linea = Paint()
      ..color = Colores.cuadricula
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += _lado) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linea);
    }
    for (var y = 0.0; y <= size.height; y += _lado) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linea);
    }
  }

  @override
  bool shouldRepaint(covariant _Cuadricula oldDelegate) => false;
}
