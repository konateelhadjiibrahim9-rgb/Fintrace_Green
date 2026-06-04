import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/data/models/subscription_model.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/subscription_provider.dart';

/// Mixin pour gérer l'essai gratuit Premium
mixin PremiumTrialHandler<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  bool _isProcessingTrial = false;

  bool get isProcessingTrial => _isProcessingTrial;

  /// Démarre l'essai gratuit de 3 jours
  Future<void> handleStartTrial({
    SubscriptionTier tier = SubscriptionTier.premium,
    VoidCallback? onSuccess,
    VoidCallback? onError,
  }) async {
    final authState = ref.read(firebaseAuthProvider);
    final user = authState.value;

    if (user == null) {
      AppSnackbar.showError(context, 'Vous devez être connecté');
      onError?.call();
      return;
    }

    // Vérifier si l'utilisateur a déjà un abonnement actif
    final currentSubscription = ref.read(userSubscriptionProvider).value;
    if (currentSubscription != null &&
        (currentSubscription.isActive || currentSubscription.isInTrial)) {
      AppSnackbar.showWarning(context, 'Vous avez déjà un abonnement actif');
      onError?.call();
      return;
    }

    // Confirmer le démarrage de l'essai
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.celebration, color: Colors.amber),
            SizedBox(width: 8),
            Text('Essai gratuit Premium'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Profitez de toutes les fonctionnalités Premium gratuitement pendant 15 jours !',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 20),
                      SizedBox(width: 8),
                      Expanded(child: Text('Aucune carte requise')),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 20),
                      SizedBox(width: 8),
                      Expanded(child: Text('Annulation automatique')),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 20),
                      SizedBox(width: 8),
                      Expanded(child: Text('Accès immédiat')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Après 15 jours, vous pourrez choisir de souscrire ou de revenir au plan gratuit.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black87,
            ),
            child: const Text('Commencer l\'essai'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      onError?.call();
      return;
    }

    setState(() => _isProcessingTrial = true);

    try {
      await ref
          .read(subscriptionNotifierProvider(user.uid).notifier)
          .startTrial(tier);

      if (mounted) {
        AppSnackbar.showSuccess(
          context,
          '🎉 Essai Premium activé ! Profitez-en pendant 15 jours.',
        );
        onSuccess?.call();
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Erreur lors de l\'activation de l\'essai',
        );
        onError?.call();
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessingTrial = false);
      }
    }
  }

  /// Affiche les informations sur l'essai en cours
  Widget buildTrialBanner(SubscriptionModel subscription) {
    if (!subscription.isInTrial || subscription.trialEndDate == null) {
      return const SizedBox.shrink();
    }

    final daysRemaining = subscription.trialEndDate!
        .difference(DateTime.now())
        .inDays;
    final hoursRemaining =
        subscription.trialEndDate!.difference(DateTime.now()).inHours % 24;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber.shade400, Colors.orange.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.celebration, color: Colors.white, size: 24),
              SizedBox(width: 8),
              Text(
                'Essai Premium actif',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            daysRemaining > 0
                ? 'Il vous reste $daysRemaining jour${daysRemaining > 1 ? 's' : ''} et $hoursRemaining heure${hoursRemaining > 1 ? 's' : ''}'
                : 'Il vous reste $hoursRemaining heure${hoursRemaining > 1 ? 's' : ''}',
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Fin de l\'essai : ${_formatDate(subscription.trialEndDate!)}',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year} à ${date.hour}h${date.minute.toString().padLeft(2, '0')}';
  }
}
