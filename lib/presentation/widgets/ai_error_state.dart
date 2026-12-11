import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:fin_trace/presentation/providers/ai_provider.dart';

class AIErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const AIErrorState({super.key, required this.error, required this.onRetry});

  String get message {
    if (error is AIAuthenticationRequiredException) {
      return 'Votre session n’est pas active. Connectez-vous, puis réessayez.';
    }
    if (error is FirebaseException) {
      switch ((error as FirebaseException).code) {
        case 'network-request-failed':
        case 'unavailable':
          return 'Connexion indisponible. Vérifiez votre réseau, puis réessayez.';
        case 'deadline-exceeded':
          return 'La requête a expiré. Vérifiez votre connexion, puis réessayez.';
        case 'permission-denied':
        case 'unauthenticated':
          return 'Accès refusé ou session expirée. Reconnectez-vous, puis réessayez.';
      }
    }
    return 'Les analyses n’ont pas pu être chargées. Réessayez dans un instant.';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 44),
            const SizedBox(height: 12),
            const Text(
              'Impossible de charger cette analyse',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
