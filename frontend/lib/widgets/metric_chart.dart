import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class MetricChart extends StatelessWidget {
  final List<dynamic> data;
  final String metricKey; // 'weight', 'water_intake', 'calorie_intake'
  final Color lineColor;

  const MetricChart({
    super.key,
    required this.data,
    required this.metricKey,
    required this.lineColor,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(
        child: Text("No tracking history logged yet."),
      );
    }

    // Convert list database logs to FlSpots
    List<FlSpot> spots = [];
    double minY = double.maxFinite;
    double maxY = 0.0;
    
    for (int i = 0; i < data.length; i++) {
      final val = double.tryParse(data[i][metricKey].toString()) ?? 0.0;
      spots.add(FlSpot(i.toDouble(), val));
      if (val < minY) minY = val;
      if (val > maxY) maxY = val;
    }

    // Pad limits
    minY = (minY - 5).clamp(0.0, double.maxFinite);
    maxY = maxY + 5;

    return Column(
      children: [
        Expanded(
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                show: true,
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < data.length) {
                        // Return Date formatted as mm-dd
                        final String dateStr = data[idx]['date'];
                        if (dateStr.length >= 10) {
                          return Text(
                            dateStr.substring(5, 10),
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                      }
                      return const Text('');
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              minX: 0,
              maxX: (data.length - 1).toDouble(),
              minY: minY,
              maxY: maxY,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: lineColor,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: lineColor.withValues(alpha: 0.15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
