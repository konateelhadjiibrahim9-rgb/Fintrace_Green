import 'package:flutter/material.dart';

class ProgressCircle extends StatelessWidget {
  final double percentage;
  final String label;
  final Color color;
  final double size;

  const ProgressCircle({
    super.key,
    required this.percentage,
    required this.label,
    required this.color,
    this.size = 120,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background circle
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey.withValues(alpha: 0.2),
                ),
              ),
              // Progress circle
              CircularProgressIndicator(
                value: (percentage / 100).clamp(0, 1),
                strokeWidth: 8,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              // Center text
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${percentage.toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
