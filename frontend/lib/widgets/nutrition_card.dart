import 'package:flutter/material.dart';

class NutritionCard extends StatelessWidget {
  final String title;
  final double current;
  final double target;
  final String unit;
  final Color progressColor;

  const NutritionCard({
    super.key,
    required this.title,
    required this.current,
    required this.target,
    required this.unit,
    required this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    final double percent = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    
    return Card(
      elevation: 0,
      color: Theme.of(context).cardTheme.color?.withValues(alpha: 0.85),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        child: Row(
          children: [
            // Circular Progress
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 48,
                  width: 48,
                  child: CircularProgressIndicator(
                    value: percent,
                    strokeWidth: 5,
                    backgroundColor: progressColor.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                  ),
                ),
                Text(
                  "${(percent * 100).toInt()}%",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(width: 10),
            
            // Text values
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13, 
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "${unit == 'L' ? current.toStringAsFixed(1) : current.toInt()} / ${unit == 'L' ? target.toStringAsFixed(1) : target.toInt()} $unit",
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
