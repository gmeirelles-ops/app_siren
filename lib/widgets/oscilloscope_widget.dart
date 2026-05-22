import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Osciloscópio industrial — leitura de potência (W) × tempo (s).
class OscilloscopeWidget extends StatelessWidget {
  const OscilloscopeWidget({
    super.key,
    required this.amostras,
    required this.potenciaMinW,
    required this.potenciaMaxW,
    this.altura = 220,
    this.intervaloGradeW = 5,
  });

  static const Color _fundoGrafico = Color(0xFF1E1E1E);
  static const Color _corGrade = Color(0x22FFFFFF);

  final List<FlSpot> amostras;
  final double potenciaMinW;
  final double potenciaMaxW;
  final double altura;
  final double intervaloGradeW;

  @override
  Widget build(BuildContext context) {
    final double minY = (potenciaMinW * 0.85).clamp(0, double.infinity);
    final double maxY = (potenciaMaxW * 1.15).clamp(minY + 1, double.infinity);
    final double maxX = amostras.isEmpty
        ? 10
        : amostras.last.x.clamp(5, 120).toDouble();

    return Card(
      color: _fundoGrafico,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: kDipontoAmber.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.show_chart,
                  color: kDipontoAmber.withValues(alpha: 0.9),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Osciloscópio — Potência',
                  style: TextStyle(
                    color: kDipontoAmber,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: altura,
              child: amostras.length < 2
                  ? Center(
                      child: Text(
                        'Aguardando leituras do sensor…',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : LineChart(
                      _dadosGrafico(minY, maxY, maxX),
                      duration: const Duration(milliseconds: 180),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  LineChartData _dadosGrafico(double minY, double maxY, double maxX) {
    return LineChartData(
      minX: 0,
      maxX: maxX,
      minY: minY,
      maxY: maxY,
      backgroundColor: _fundoGrafico,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: true,
        drawHorizontalLine: true,
        horizontalInterval: intervaloGradeW,
        verticalInterval: maxX > 20 ? 5 : 2,
        getDrawingHorizontalLine: (_) => const FlLine(
          color: _corGrade,
          strokeWidth: 1,
        ),
        getDrawingVerticalLine: (_) => const FlLine(
          color: _corGrade,
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 44,
            interval: intervaloGradeW,
            getTitlesWidget: (double value, TitleMeta meta) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  '${value.toStringAsFixed(0)} W',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 10,
                  ),
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            interval: maxX > 20 ? 5 : 2,
            getTitlesWidget: (double value, TitleMeta meta) {
              return Text(
                '${value.toStringAsFixed(0)} s',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 10,
                ),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineTouchData: const LineTouchData(enabled: false),
      lineBarsData: [
        LineChartBarData(
          spots: amostras,
          isCurved: true,
          curveSmoothness: 0.22,
          color: Colors.amber,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.amber.withValues(alpha: 0.35),
                Colors.amber.withValues(alpha: 0.02),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
