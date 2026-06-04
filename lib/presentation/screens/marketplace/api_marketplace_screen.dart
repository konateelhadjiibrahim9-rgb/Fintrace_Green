import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/firebase_auth_provider.dart';
import '../../widgets/common/loading_widget.dart';

/// Marketplace API pour la monétisation des données ESG
class APIMarketplaceScreen extends ConsumerWidget {
  const APIMarketplaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(firebaseAuthProvider);
    final user = authState.value;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Veuillez vous connecter pour accéder au marketplace API',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text(
          'Marketplace API',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
      ),
      body: const LoadingWidget(),
    );
  }
}
