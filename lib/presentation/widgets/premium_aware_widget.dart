import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/theme/premium_theme.dart';
import 'package:fin_trace/presentation/providers/subscription_provider.dart';

/// Widget qui adapte son apparence selon le statut Premium de l'utilisateur
class PremiumAwareWidget extends ConsumerWidget {
  final Widget Function(BuildContext context, bool isPremium) builder;

  const PremiumAwareWidget({super.key, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumUserProvider);
    return builder(context, isPremium);
  }
}

/// AppBar qui s'adapte automatiquement au statut Premium
class PremiumAwareAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showBadge;

  const PremiumAwareAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumUserProvider);
    final subscription = ref.watch(userSubscriptionProvider).value;

    if (isPremium && subscription != null) {
      final isInTrial = subscription.isInTrial;
      String? trialDays;

      if (isInTrial && subscription.trialEndDate != null) {
        final daysRemaining = subscription.trialEndDate!
            .difference(DateTime.now())
            .inDays;
        trialDays = daysRemaining.toString();
      }

      return PremiumTheme.buildPremiumAppBar(
        title: title,
        actions: actions,
        leading: leading,
        showPremiumBadge: showBadge,
        isInTrial: isInTrial,
        trialDaysRemaining: trialDays,
      );
    }

    return PremiumTheme.buildFreeAppBar(
      title: title,
      actions: actions,
      leading: leading,
      showFreeBadge: showBadge,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// Card qui s'adapte au statut Premium
class PremiumAwareCard extends ConsumerWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;

  const PremiumAwareCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumUserProvider);

    if (isPremium) {
      return PremiumTheme.buildPremiumCard(
        padding: padding,
        margin: margin,
        child: child,
      );
    }

    return PremiumTheme.buildFreeCard(
      padding: padding,
      margin: margin,
      child: child,
    );
  }
}

/// Widget pour les fonctionnalités verrouillées
class LockedFeature extends ConsumerWidget {
  final Widget child;
  final bool isLocked;
  final String? featureName;

  const LockedFeature({
    super.key,
    required this.child,
    this.isLocked = true,
    this.featureName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumUserProvider);

    if (!isLocked || isPremium) {
      return child;
    }

    return Stack(
      children: [
        Opacity(opacity: 0.5, child: child),
        Positioned.fill(
          child: PremiumTheme.buildLockedOverlay(
            onUpgrade: () {
              Navigator.pushNamed(context, '/premium');
            },
          ),
        ),
      ],
    );
  }
}

/// Prevents Premium-only screens from loading data for free accounts and
/// gives them a direct, clear path to the upgrade screen.
class PremiumOnlyFeature extends ConsumerWidget {
  final String featureName;
  final Widget child;

  const PremiumOnlyFeature({
    super.key,
    required this.featureName,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isPremiumUserProvider)) return child;
    return Scaffold(
      appBar: AppBar(title: Text(featureName)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 52),
              const SizedBox(height: 16),
              Text('$featureName est inclus dans FinTrace Premium.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/premium'),
                child: const Text('Découvrir Premium'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge Premium à afficher n'importe où
class PremiumBadgeWidget extends ConsumerWidget {
  const PremiumBadgeWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumUserProvider);
    final subscription = ref.watch(userSubscriptionProvider).value;

    if (!isPremium) {
      return const SizedBox.shrink();
    }

    final isInTrial = subscription?.isInTrial ?? false;
    String? trialDays;

    if (isInTrial && subscription?.trialEndDate != null) {
      final daysRemaining = subscription!.trialEndDate!
          .difference(DateTime.now())
          .inDays;
      trialDays = daysRemaining.toString();
    }

    return PremiumTheme.buildPremiumBadge(
      isInTrial: isInTrial,
      trialDaysRemaining: trialDays,
    );
  }
}

/// Bannière d'upgrade pour utilisateurs gratuits
class UpgradeBanner extends ConsumerWidget {
  final String? message;

  const UpgradeBanner({super.key, this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumUserProvider);

    if (isPremium) {
      return const SizedBox.shrink();
    }

    return PremiumTheme.buildUpgradeBanner(
      onTap: () {
        Navigator.pushNamed(context, '/premium');
      },
      message: message,
    );
  }
}

/// Liste des fonctionnalités avec indicateurs Premium
class FeatureList extends ConsumerWidget {
  final List<FeatureItem> features;

  const FeatureList({super.key, required this.features});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumUserProvider);

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: features.length,
      itemBuilder: (context, index) {
        final feature = features[index];
        final isLocked = feature.isPremiumOnly && !isPremium;

        return ListTile(
          leading: isLocked
              ? PremiumTheme.buildLockedFeatureIcon()
              : Icon(
                  feature.icon,
                  color: isPremium
                      ? PremiumTheme.premiumGold
                      : Theme.of(context).primaryColor,
                ),
          title: Text(
            feature.title,
            style: TextStyle(
              color: isLocked ? Colors.grey : null,
              fontWeight: isPremium ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          subtitle: feature.subtitle != null
              ? Text(
                  feature.subtitle!,
                  style: TextStyle(
                    color: isLocked ? Colors.grey.shade400 : null,
                  ),
                )
              : null,
          trailing: isLocked
              ? TextButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/premium');
                  },
                  child: const Text('Débloquer'),
                )
              : feature.trailing,
          onTap: isLocked
              ? () {
                  Navigator.pushNamed(context, '/premium');
                }
              : feature.onTap,
        );
      },
    );
  }
}

/// Modèle pour les items de fonctionnalités
class FeatureItem {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool isPremiumOnly;
  final VoidCallback? onTap;
  final Widget? trailing;

  const FeatureItem({
    required this.title,
    this.subtitle,
    required this.icon,
    this.isPremiumOnly = false,
    this.onTap,
    this.trailing,
  });
}
