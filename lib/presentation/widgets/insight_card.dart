import 'package:flutter/material.dart';

class InsightCard extends StatelessWidget {
  final String icon;
  final String title;
  final String message;
  final String type; // INFO, WARNING, SUCCESS
  final VoidCallback? onTap;

  const InsightCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.type,
    this.onTap,
  });

  Color get _bgColor {
    switch (type) {
      case 'WARNING':
        return Colors.orange.withValues(alpha: 0.1);
      case 'SUCCESS':
        return Colors.green.withValues(alpha: 0.1);
      case 'INFO':
      default:
        return Colors.blue.withValues(alpha: 0.1);
    }
  }

  Color get _borderColor {
    switch (type) {
      case 'WARNING':
        return Colors.orange;
      case 'SUCCESS':
        return Colors.green;
      case 'INFO':
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _bgColor,
          border: Border.all(color: _borderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: _borderColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onTap != null) Icon(Icons.arrow_forward, color: _borderColor),
          ],
        ),
      ),
    );
  }
}
