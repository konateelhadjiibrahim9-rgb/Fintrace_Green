import 'package:flutter/material.dart';
import 'green_impact_animation.dart';

/// Widget de feedback instantané lors de l'ajout d'une transaction
/// Affiche le conseil IA sous forme de Card élégante avec animation
class TransactionFeedbackWidget extends StatefulWidget {
  final Map<String, dynamic> transaction;
  final Map<String, dynamic>? esgAnalysis;
  final VoidCallback? onDismiss;

  const TransactionFeedbackWidget({
    required this.transaction,
    this.esgAnalysis,
    this.onDismiss,
    super.key,
  });

  @override
  State<TransactionFeedbackWidget> createState() =>
      _TransactionFeedbackWidgetState();
}

class _TransactionFeedbackWidgetState extends State<TransactionFeedbackWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      widget.onDismiss?.call();
    });
  }

  IconData _getCategoryIcon(String category) {
    final iconMap = {
      'Transport': Icons.directions_car,
      'Alimentation': Icons.restaurant,
      'Énergie': Icons.bolt,
      'Shopping': Icons.shopping_cart,
      'Logement': Icons.home,
      'Santé': Icons.local_hospital,
      'Éducation': Icons.school,
      'Divertissement': Icons.movie,
      'Voyage': Icons.flight,
    };
    return iconMap[category] ?? Icons.category;
  }

  Color _getCategoryColor(String category) {
    final colorMap = {
      'Transport': Colors.blue,
      'Alimentation': Colors.orange,
      'Énergie': Colors.amber,
      'Shopping': Colors.purple,
      'Logement': Colors.teal,
      'Santé': Colors.red,
      'Éducation': Colors.indigo,
      'Divertissement': Colors.pink,
      'Voyage': Colors.cyan,
    };
    return colorMap[category] ?? Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.transaction['category'] as String? ?? 'Autres';
    final amount = widget.transaction['amount'] as num? ?? 0;
    final advice = widget.esgAnalysis?['advice'] as String? ?? '';
    final isEcoFriendly =
        widget.esgAnalysis?['isEcoFriendly'] as bool? ?? false;

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: const EdgeInsets.all(16),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isEcoFriendly
                      ? [Colors.green[50]!, Colors.green[100]!]
                      : [Colors.orange[50]!, Colors.orange[100]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header avec transaction
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(category),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _getCategoryIcon(category),
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[800],
                                ),
                              ),
                              Text(
                                '${amount.toStringAsFixed(0)} FCFA',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Badge éco
                        if (isEcoFriendly)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.eco, color: Colors.white, size: 16),
                                SizedBox(width: 4),
                                Text(
                                  'Éco',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Animation plante si éco
                    if (isEcoFriendly)
                      const GreenImpactAnimation(isEcoFriendly: true),
                    if (isEcoFriendly) const SizedBox(height: 16),
                    // Conseil IA
                    if (advice.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isEcoFriendly ? Colors.green : Colors.orange,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isEcoFriendly ? Icons.lightbulb : Icons.info,
                              color: isEcoFriendly
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                advice,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Bouton dismiss
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _dismiss,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.grey[700],
                          ),
                          child: const Text('Fermer'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
