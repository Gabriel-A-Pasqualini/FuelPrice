import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fuelprice/modules/postos/widget/fuel_theme.dart';

class ChartSeries {
  final String label;
  final Color color;
  final List<(DateTime, double)> points;
  const ChartSeries(this.label, this.color, this.points);
}

/// Gráfico de linhas simples (sem dependências) para históricos de preço.
class PriceLineChart extends StatelessWidget {
  final List<ChartSeries> series;
  final double height;
  const PriceLineChart({super.key, required this.series, this.height = 180});

  @override
  Widget build(BuildContext context) {
    final all = series.expand((s) => s.points).toList();
    if (all.length < 2) {
      return SizedBox(
        height: 60,
        child: Center(child: Text(all.isEmpty ? 'Sem histórico no período' : 'Apenas uma coleta no período',
            style: const TextStyle(color: FuelColors.muted))),
      );
    }
    final minDate = all.map((p) => p.$1).reduce((a, b) => a.isBefore(b) ? a : b);
    final maxDate = all.map((p) => p.$1).reduce((a, b) => a.isAfter(b) ? a : b);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(height: height, child: CustomPaint(size: Size.infinite, painter: _ChartPainter(series))),
      const SizedBox(height: 4),
      Row(children: [
        Text(formatDate(minDate), style: const TextStyle(fontSize: 11, color: FuelColors.muted)),
        const Spacer(),
        Text(formatDate(maxDate), style: const TextStyle(fontSize: 11, color: FuelColors.muted)),
      ]),
      const SizedBox(height: 6),
      Wrap(spacing: 12, children: [
        for (final s in series)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 3, color: s.color),
            const SizedBox(width: 4),
            Text(s.label, style: const TextStyle(fontSize: 12, color: FuelColors.text)),
          ]),
      ]),
    ]);
  }
}

class _ChartPainter extends CustomPainter {
  final List<ChartSeries> series;
  _ChartPainter(this.series);

  @override
  void paint(Canvas canvas, Size size) {
    final all = series.expand((s) => s.points).toList();
    final t0 = all.map((p) => p.$1.millisecondsSinceEpoch).reduce(math.min).toDouble();
    final t1 = all.map((p) => p.$1.millisecondsSinceEpoch).reduce(math.max).toDouble();
    var v0 = all.map((p) => p.$2).reduce(math.min);
    var v1 = all.map((p) => p.$2).reduce(math.max);
    final pad = math.max((v1 - v0) * 0.1, 0.05);
    v0 -= pad;
    v1 += pad;
    const left = 44.0;
    final w = size.width - left, h = size.height;

    final grid = Paint()..color = FuelColors.border..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final v = v0 + (v1 - v0) * i / 3;
      final y = h - (v - v0) / (v1 - v0) * h;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      final tp = TextPainter(
        text: TextSpan(text: v.toStringAsFixed(2).replaceAll('.', ','), style: const TextStyle(fontSize: 10, color: FuelColors.muted)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    for (final s in series) {
      if (s.points.isEmpty) continue;
      final pts = [...s.points]..sort((a, b) => a.$1.compareTo(b.$1));
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (var i = 0; i < pts.length; i++) {
        final x = left + (t1 == t0 ? w / 2 : (pts[i].$1.millisecondsSinceEpoch - t0) / (t1 - t0) * w);
        final y = h - (pts[i].$2 - v0) / (v1 - v0) * h;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        canvas.drawCircle(Offset(x, y), 2.5, Paint()..color = s.color);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.series != series;
}
