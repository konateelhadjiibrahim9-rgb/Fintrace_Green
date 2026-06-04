import 'package:flutter/material.dart';
import 'package:fin_trace/core/constants/app_colors.dart';

/// Thème et styles visuels pour différencier le mode gratuit du mode Premium
class PremiumTheme {
  // Couleurs Premium — Or raffiné
  static const Color premiumGold = AppColors.accentColor;
  static const Color premiumGoldDark = AppColors.accentDark;
  static const Color premiumGradientStart = Color(0xFFD4A017);
  static const Color premiumGradientEnd = Color(0xFFB8860B);

  // Couleurs mode gratuit — Vert sobre
  static const Color freeModePrimary = AppColors.primaryColor;
  static const Color freeModeSecondary = AppColors.grey500;

  /// Gradient Premium pour les headers et cartes
  static const LinearGradient premiumGradient = LinearGradient(
    colors: [premiumGradientStart, premiumGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradient pour le mode gratuit
  static LinearGradient freeGradient = LinearGradient(
    colors: [
      AppColors.primaryColor.withValues(alpha: 0.7),
      AppColors.primaryDark.withValues(alpha: 0.5),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Badge Premium à afficher dans l'AppBar
  static Widget buildPremiumBadge({
    bool isInTrial = false,
    String? trialDaysRemaining,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: premiumGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: premiumGold.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Colors.white, size: 16),
          const SizedBox(width: 4),
          Text(
            isInTrial
                ? 'ESSAI${trialDaysRemaining != null ? " ($trialDaysRemaining j)" : ""}'
                : 'PREMIUM',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Badge "Gratuit" pour le mode gratuit
  static Widget buildFreeBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: freeModePrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline, color: Colors.white, size: 14),
          SizedBox(width: 4),
          Text(
            'GRATUIT',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Icône de verrouillage pour les fonctionnalités Premium
  static Widget buildLockedFeatureIcon() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.lock, size: 16, color: Colors.grey.shade600),
    );
  }

  /// Overlay pour les fonctionnalités verrouillées
  static Widget buildLockedOverlay({required VoidCallback onUpgrade}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock, size: 32, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            const Text(
              'Fonctionnalité Premium',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: onUpgrade,
              icon: const Icon(Icons.star),
              label: const Text('Passer à Premium'),
              style: ElevatedButton.styleFrom(
                backgroundColor: premiumGold,
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Card avec style Premium
  static Widget buildPremiumCard({
    required Widget child,
    EdgeInsets? padding,
    EdgeInsets? margin,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: premiumGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: premiumGold.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: premiumGold.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: child,
      ),
    );
  }

  /// Card avec style gratuit
  static Widget buildFreeCard({
    required Widget child,
    EdgeInsets? padding,
    EdgeInsets? margin,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }

  /// Shimmer effect pour Premium
  static Widget buildPremiumShimmer({required Widget child}) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  premiumGold.withValues(alpha: 0.1),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// AppBar avec style Premium
  static PreferredSizeWidget buildPremiumAppBar({
    required String title,
    List<Widget>? actions,
    Widget? leading,
    bool showPremiumBadge = true,
    bool isInTrial = false,
    String? trialDaysRemaining,
  }) {
    return AppBar(
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (showPremiumBadge)
            buildPremiumBadge(
              isInTrial: isInTrial,
              trialDaysRemaining: trialDaysRemaining,
            ),
        ],
      ),
      leading: leading,
      actions: actions,
      flexibleSpace: Container(
        decoration: const BoxDecoration(gradient: premiumGradient),
      ),
      elevation: 4,
    );
  }

  /// AppBar avec style gratuit
  static PreferredSizeWidget buildFreeAppBar({
    required String title,
    List<Widget>? actions,
    Widget? leading,
    bool showFreeBadge = true,
  }) {
    return AppBar(
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (showFreeBadge) buildFreeBadge(),
        ],
      ),
      leading: leading,
      actions: actions,
      backgroundColor: AppColors.primaryColor,
      elevation: 2,
    );
  }

  /// Bannière d'upgrade pour les utilisateurs gratuits
  static Widget buildUpgradeBanner({
    required VoidCallback onTap,
    String? message,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: premiumGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: premiumGold.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.star, color: Color(0xFFFFD700), size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Passez à Premium',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message ?? 'Débloquez toutes les fonctionnalités',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }
}
