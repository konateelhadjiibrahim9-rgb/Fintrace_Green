import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../core/theme/theme_config.dart';

/// Widget ESG Dynamique avec jauge animée
/// Affiche le score ESG en temps réel avec une visualisation circulaire
class EsgGaugeWidget extends StatefulWidget {
  final double score;
  final String label;
  final Color? color;
  final double size;
  final Duration animationDuration;

  const EsgGaugeWidget({
    required this.score,
    this.label = 'Score ESG',
    this.color,
    this.size = 200,
    this.animationDuration = const Duration(milliseconds: 1500),
    super.key,
  });

  @override
  State<EsgGaugeWidget> createState() => _EsgGaugeWidgetState();
}

class _EsgGaugeWidgetState extends State<EsgGaugeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _animation = Tween<double>(begin: 0, end: widget.score).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOutCubic,
      ),
    );

    _controller.forward();
  }

  @override
  void didUpdateWidget(EsgGaugeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score) {
      _animation = Tween<double>(begin: oldWidget.score, end: widget.score).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Curves.easeInOutCubic,
        ),
      );
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getScoreColor(double score) {
    if (widget.color != null) return widget.color!;
    
    if (score >= 70) return ThemeConfig.emeraldGreen;
    if (score >= 50) return ThemeConfig.emeraldLight;
    if (score >= 30) return ThemeConfig.warning;
    return ThemeConfig.error;
  }

  String _getScoreLabel(double score) {
    if (score >= 70) return 'Excellent';
    if (score >= 50) return 'Bon';
    if (score >= 30) return 'Moyen';
    return 'À améliorer';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final currentScore = _animation.value;
        final scoreColor = _getScoreColor(currentScore);
        
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _EsgGaugePainter(
              score: currentScore,
              color: scoreColor,
              strokeWidth: widget.size * 0.15,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    currentScore.toStringAsFixed(0),
                    style: TextStyle(
                      fontSize: widget.size * 0.35,
                      fontWeight: FontWeight.bold,
                      color: scoreColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getScoreLabel(currentScore),
                    style: TextStyle(
                      fontSize: widget.size * 0.1,
                      color: ThemeConfig.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: widget.size * 0.08,
                      color: ThemeConfig.textHint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EsgGaugePainter extends CustomPainter {
  final double score;
  final Color color;
  final double strokeWidth;

  _EsgGaugePainter({
    required this.score,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Fond de la jauge (gris)
    final backgroundPaint = Paint()
      ..color = ThemeConfig.divider
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, backgroundPaint);

    // Arc de progression (couleur du score)
    final progressPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final startAngle = -math.pi / 2; // Commence en haut
    final sweepAngle = 2 * math.pi * (score / 100);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );

    // Effet de brillance
    final glowPaint = Paint()
      ..color = color.withOpacity(0.3)
      ..strokeWidth = strokeWidth * 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(_EsgGaugePainter oldDelegate) {
    return oldDelegate.score != score ||
        oldDelegate.color != color;
  }
}

/// Widget ESG Gauge avec filtres temporels
class EsgGaugeWithFilters extends StatefulWidget {
  const EsgGaugeWithFilters({super.key});

  @override
  State<EsgGaugeWithFilters> createState() => _EsgGaugeWithFiltersState();
}

class _EsgGaugeWithFiltersState extends State<EsgGaugeWithFilters> {
  String _selectedFilter = 'Mois';
  double _currentScore = 55.0;

  final Map<String, double> _scoresByPeriod = {
    'Semaine': 62.0,
    'Mois': 55.0,
    'Année': 48.0,
  };

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
      _currentScore = _scoresByPeriod[filter] ?? 55.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filtres temporels
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: ThemeConfig.lightGray,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: _scoresByPeriod.keys.map((filter) {
              final isSelected = filter == _selectedFilter;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: InkWell(
                  onTap: () => _onFilterChanged(filter),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? ThemeConfig.emeraldGreen
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      filter,
                      style: TextStyle(
                        color: isSelected ? Colors.white : ThemeConfig.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 40),
        // Jauge ESG
        EsgGaugeWidget(
          score: _currentScore,
          label: 'Score ESG - $_selectedFilter',
        ),
      ],
    );
  }
}
