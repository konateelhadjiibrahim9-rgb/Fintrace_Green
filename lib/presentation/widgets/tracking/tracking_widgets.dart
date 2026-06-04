import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/user_tracking_provider.dart';
import '../../../data/services/user_tracking_service.dart';

/// Widget pour tracker automatiquement les pages
///
/// Enveloppez vos écrans avec ce widget pour tracker automatiquement:
/// - La vue de page
/// - Le temps passé sur la page
/// - Les interactions
///
/// Usage:
/// ```dart
/// Route(
///   builder: (_) => TrackedScreen(
///     pageName: '/home',
///     child: HomeScreen(),
///   ),
/// )
/// ```
class TrackedScreen extends ConsumerStatefulWidget {
  final String pageName;
  final Widget child;
  final bool trackDuration;
  final Duration minDurationToTrack;

  const TrackedScreen({
    super.key,
    required this.pageName,
    required this.child,
    this.trackDuration = true,
    this.minDurationToTrack = const Duration(seconds: 1),
  });

  @override
  ConsumerState<TrackedScreen> createState() => _TrackedScreenState();
}

class _TrackedScreenState extends ConsumerState<TrackedScreen> {
  DateTime? _pageEnterTime;
  String? _actionId;

  @override
  void initState() {
    super.initState();
    _trackPageEnter();
  }

  @override
  void dispose() {
    _trackPageExit();
    super.dispose();
  }

  void _trackPageEnter() {
    _pageEnterTime = DateTime.now();

    final tracking = ref.read(trackingProvider);

    // Track page view
    tracking.trackEvent(
      eventType: TrackingEventType.navigation,
      eventName: 'screen_view_${widget.pageName}',
      page: widget.pageName,
      metadata: {
        'action': 'screen_view',
        'timestamp': DateTime.now().toIso8601String(),
      },
    );

    // Start session tracking for this page
    tracking
        .trackActionStart(actionType: 'screen_session', page: widget.pageName)
        .then((id) => _actionId = id);
  }

  void _trackPageExit() {
    if (_pageEnterTime == null || _actionId == null) return;

    final duration = DateTime.now().difference(_pageEnterTime!).inMilliseconds;

    // Only track if user spent enough time on the page
    if (duration >= widget.minDurationToTrack.inMilliseconds) {
      final tracking = ref.read(trackingProvider);
      tracking.trackActionEnd(
        actionId: _actionId!,
        actionType: 'screen_session',
        status: ActionStatus.success,
        page: widget.pageName,
        duration: duration,
        result: {
          'durationMs': duration,
          'durationSeconds': (duration / 1000).round(),
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// Bouton avec tracking automatique des clics
///
/// Usage:
/// ```dart
/// TrackedButton(
///   elementId: 'add_transaction_button',
///   pageName: '/home',
///   onPressed: () => navigateToAddTransaction(),
///   child: Text('Ajouter'),
/// )
/// ```
class TrackedButton extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final VoidCallback? onPressed;
  final Widget child;
  final Map<String, dynamic>? metadata;
  final ButtonStyle? style;

  const TrackedButton({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.onPressed,
    required this.child,
    this.metadata,
    this.style,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton(
      style: style,
      onPressed: onPressed != null
          ? () {
              // Track the click
              final tracking = ref.read(trackingProvider);
              tracking.trackClick(
                elementId: elementId,
                page: pageName,
                metadata: metadata,
              );

              // Execute the action
              onPressed!();
            }
          : null,
      child: child,
    );
  }
}

/// IconButton avec tracking automatique
class TrackedIconButton extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final VoidCallback? onPressed;
  final Widget icon;
  final Map<String, dynamic>? metadata;

  const TrackedIconButton({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.onPressed,
    required this.icon,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      onPressed: onPressed != null
          ? () {
              final tracking = ref.read(trackingProvider);
              tracking.trackClick(
                elementId: elementId,
                page: pageName,
                metadata: metadata,
              );
              onPressed!();
            }
          : null,
      icon: icon,
    );
  }
}

/// ListTile avec tracking automatique
class TrackedListTile extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? title;
  final Widget? subtitle;
  final Widget? trailing;
  final Map<String, dynamic>? metadata;

  const TrackedListTile({
    super.key,
    required this.elementId,
    required this.pageName,
    this.onTap,
    this.leading,
    this.title,
    this.subtitle,
    this.trailing,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap != null
          ? () {
              final tracking = ref.read(trackingProvider);
              tracking.trackClick(
                elementId: elementId,
                page: pageName,
                metadata: metadata,
              );
              onTap!();
            }
          : null,
    );
  }
}

/// GestureDetector avec tracking automatique
class TrackedGestureDetector extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final VoidCallback? onTap;
  final Widget child;
  final Map<String, dynamic>? metadata;

  const TrackedGestureDetector({
    super.key,
    required this.elementId,
    required this.pageName,
    this.onTap,
    required this.child,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: onTap != null
          ? () {
              final tracking = ref.read(trackingProvider);
              tracking.trackClick(
                elementId: elementId,
                page: pageName,
                metadata: metadata,
              );
              onTap!();
            }
          : null,
      child: child,
    );
  }
}

/// FloatingActionButton avec tracking
class TrackedFAB extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final VoidCallback? onPressed;
  final Widget child;
  final Map<String, dynamic>? metadata;
  final String? tooltip;

  const TrackedFAB({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.onPressed,
    required this.child,
    this.metadata,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FloatingActionButton(
      onPressed: onPressed != null
          ? () {
              final tracking = ref.read(trackingProvider);
              tracking.trackClick(
                elementId: elementId,
                page: pageName,
                metadata: metadata,
              );
              onPressed!();
            }
          : null,
      tooltip: tooltip,
      child: child,
    );
  }
}

/// BottomNavigationBar avec tracking automatique
class TrackedBottomNavBar extends ConsumerWidget {
  final String pageName;
  final int currentIndex;
  final Function(int) onTap;
  final List<BottomNavigationBarItem> items;
  final Map<String, dynamic>? metadata;

  const TrackedBottomNavBar({
    super.key,
    required this.pageName,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      items: items,
      onTap: (index) {
        final tracking = ref.read(trackingProvider);
        tracking.trackClick(
          elementId: 'nav_item_$index',
          page: pageName,
          metadata: {'fromIndex': currentIndex, 'toIndex': index, ...?metadata},
        );
        onTap(index);
      },
    );
  }
}

/// TabBar avec tracking automatique
class TrackedTabBar extends ConsumerWidget implements PreferredSizeWidget {
  final String pageName;
  final TabController controller;
  final List<Tab> tabs;
  final Map<String, dynamic>? metadata;

  const TrackedTabBar({
    super.key,
    required this.pageName,
    required this.controller,
    required this.tabs,
    this.metadata,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TabBar(
      controller: controller,
      tabs: tabs,
      onTap: (index) {
        final tracking = ref.read(trackingProvider);
        tracking.trackClick(
          elementId: 'tab_$index',
          page: pageName,
          metadata: {
            'tabIndex': index,
            'tabLabel': tabs[index].text ?? 'tab_$index',
            ...?metadata,
          },
        );
      },
    );
  }
}

/// DropdownButton avec tracking
class TrackedDropdownButton<T> extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final Function(T?) onChanged;
  final Map<String, dynamic>? metadata;

  const TrackedDropdownButton({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.value,
    required this.items,
    required this.onChanged,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DropdownButton<T>(
      value: value,
      items: items,
      onChanged: (newValue) {
        final tracking = ref.read(trackingProvider);
        tracking.trackClick(
          elementId: elementId,
          page: pageName,
          metadata: {
            'previousValue': value.toString(),
            'newValue': newValue.toString(),
            ...?metadata,
          },
        );
        onChanged(newValue);
      },
    );
  }
}

/// Checkbox avec tracking
class TrackedCheckbox extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final bool value;
  final Function(bool?) onChanged;
  final Map<String, dynamic>? metadata;

  const TrackedCheckbox({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.value,
    required this.onChanged,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Checkbox(
      value: value,
      onChanged: (newValue) {
        final tracking = ref.read(trackingProvider);
        tracking.trackClick(
          elementId: elementId,
          page: pageName,
          metadata: {
            'previousValue': value,
            'newValue': newValue,
            ...?metadata,
          },
        );
        onChanged(newValue);
      },
    );
  }
}

/// Switch avec tracking
class TrackedSwitch extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final bool value;
  final Function(bool) onChanged;
  final Map<String, dynamic>? metadata;

  const TrackedSwitch({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.value,
    required this.onChanged,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Switch(
      value: value,
      onChanged: (newValue) {
        final tracking = ref.read(trackingProvider);
        tracking.trackClick(
          elementId: elementId,
          page: pageName,
          metadata: {
            'previousValue': value,
            'newValue': newValue,
            ...?metadata,
          },
        );
        onChanged(newValue);
      },
    );
  }
}

/// Slider avec tracking
class TrackedSlider extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final double value;
  final double min;
  final double max;
  final Function(double) onChanged;
  final Map<String, dynamic>? metadata;

  const TrackedSlider({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Slider(
      value: value,
      min: min,
      max: max,
      onChanged: (newValue) {
        final tracking = ref.read(trackingProvider);
        tracking.trackClick(
          elementId: elementId,
          page: pageName,
          metadata: {
            'previousValue': value,
            'newValue': newValue,
            'min': min,
            'max': max,
            ...?metadata,
          },
        );
        onChanged(newValue);
      },
    );
  }
}
