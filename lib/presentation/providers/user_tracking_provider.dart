import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/user_tracking_service.dart';

/// Provider pour le service de tracking utilisateur
///
/// Usage:
/// ```dart
/// final tracking = ref.read(userTrackingServiceProvider);
/// await tracking.trackClick(elementId: 'save_button', page: '/profile');
/// ```
final userTrackingServiceProvider =
    Provider.family<UserTrackingService, String>((ref, userId) {
      return UserTrackingService(
        userId: userId,
        baseUrl: 'http://192.168.100.22:3000/api', // Changez selon votre config
      );
    });

/// Provider pour le service de tracking initialisé automatiquement
///
/// Ce provider initialise automatiquement le tracking quand l'utilisateur est connecté
final trackingProvider = Provider<TrackingNotifier>((ref) {
  return TrackingNotifier(ref);
});

/// Notifier pour gérer le tracking de manière réactive
class TrackingNotifier {
  final Ref _ref;
  UserTrackingService? _service;

  TrackingNotifier(this._ref);

  /// Initialise le tracking pour l'utilisateur connecté
  Future<void> initialize(String userId) async {
    _service = _ref.read(userTrackingServiceProvider(userId));
    await _service!.initialize();
  }

  /// Termine le tracking
  Future<void> dispose() async {
    if (_service != null) {
      await _service!.endSession();
      _service = null;
    }
  }

  /// Track un événement
  Future<void> trackEvent({
    required TrackingEventType eventType,
    required String eventName,
    required String page,
    String? component,
    String? elementId,
    Map<String, dynamic>? metadata,
  }) async {
    if (_service != null) {
      await _service!.trackEvent(
        eventType: eventType,
        eventName: eventName,
        page: page,
        component: component,
        elementId: elementId,
        metadata: metadata,
      );
    }
  }

  /// Track un clic
  Future<void> trackClick({
    required String elementId,
    required String page,
    String? component,
    Map<String, dynamic>? metadata,
  }) async {
    await trackEvent(
      eventType: TrackingEventType.click,
      eventName: 'click_$elementId',
      page: page,
      component: component,
      elementId: elementId,
      metadata: metadata,
    );
  }

  /// Track une navigation
  Future<void> trackNavigation({
    required String fromPage,
    required String toPage,
    String? navigationType,
  }) async {
    await trackEvent(
      eventType: TrackingEventType.navigation,
      eventName: 'nav_${fromPage}_to_$toPage',
      page: toPage,
      metadata: {
        'fromPage': fromPage,
        'toPage': toPage,
        'navigationType': navigationType,
      },
    );
  }

  /// Track une erreur
  Future<void> trackError({
    required String errorCode,
    required String errorMessage,
    required String page,
    String? component,
  }) async {
    await trackEvent(
      eventType: TrackingEventType.error,
      eventName: 'error_$errorCode',
      page: page,
      component: component,
      metadata: {'errorCode': errorCode, 'errorMessage': errorMessage},
    );
  }

  /// Track le début d'une action
  Future<String> trackActionStart({
    required String actionType,
    required String page,
    Map<String, dynamic>? metadata,
  }) async {
    if (_service != null) {
      return await _service!.trackActionStart(
        actionType: actionType,
        page: page,
        metadata: metadata,
      );
    }
    return '';
  }

  /// Track la fin d'une action
  Future<void> trackActionEnd({
    required String actionId,
    required String actionType,
    required ActionStatus status,
    required String page,
    int? duration,
    String? errorCode,
    String? errorMessage,
    Map<String, dynamic>? result,
  }) async {
    if (_service != null) {
      await _service!.trackActionEnd(
        actionId: actionId,
        actionType: actionType,
        status: status,
        page: page,
        duration: duration,
        errorCode: errorCode,
        errorMessage: errorMessage,
        result: result,
      );
    }
  }

  /// Track une transaction réussie
  Future<void> trackTransactionSuccess({
    required String transactionId,
    required double amount,
    required String type,
    required String category,
    int? duration,
  }) async {
    if (_service != null) {
      await _service!.trackTransactionSuccess(
        transactionId: transactionId,
        amount: amount,
        type: type,
        category: category,
        duration: duration,
      );
    }
  }

  /// Track un échec de transaction
  Future<void> trackTransactionFailure({
    required String errorCode,
    required String errorMessage,
    int? duration,
  }) async {
    if (_service != null) {
      await _service!.trackTransactionFailure(
        errorCode: errorCode,
        errorMessage: errorMessage,
        duration: duration,
      );
    }
  }
}

/// Mixin pour faciliter le tracking dans les StatefulWidget
///
/// Usage:
/// ```dart
/// class _MyScreenState extends State<MyScreen> with TrackingMixin {
///   @override
///   String get pageName => '/my_screen';
///
///   @override
///   void initState() {
///     super.initState();
///     trackPageView();
///   }
/// }
/// ```
mixin TrackingMixin<T extends StatefulWidget> on State<T> {
  String get pageName;
  String? _currentActionId;

  TrackingNotifier? get _tracking => _getTrackingNotifier();

  TrackingNotifier? _getTrackingNotifier() {
    try {
      final container = ProviderScope.containerOf(context);
      return container.read(trackingProvider);
    } catch (e) {
      return null;
    }
  }

  /// Track la vue de la page
  void trackPageView() {
    _tracking?.trackEvent(
      eventType: TrackingEventType.navigation,
      eventName: 'page_view_$pageName',
      page: pageName,
      metadata: {'action': 'page_view'},
    );
  }

  /// Track un clic sur un élément
  void trackElementClick(String elementId, {Map<String, dynamic>? metadata}) {
    _tracking?.trackClick(
      elementId: elementId,
      page: pageName,
      metadata: metadata,
    );
  }

  /// Track une navigation entre pages
  void trackNavigation({
    required String fromPage,
    required String toPage,
    String? navigationType,
  }) {
    _tracking?.trackNavigation(
      fromPage: fromPage,
      toPage: toPage,
      navigationType: navigationType,
    );
  }

  /// Démarre le tracking d'une action
  Future<String> trackActionStart({
    required String actionType,
    Map<String, dynamic>? metadata,
  }) async {
    return await _tracking?.trackActionStart(
          actionType: actionType,
          page: pageName,
          metadata: metadata,
        ) ??
        '';
  }

  /// Démarre le tracking d'une action (alias)
  Future<void> startAction(
    String actionType, {
    Map<String, dynamic>? metadata,
  }) async {
    _currentActionId = await _tracking?.trackActionStart(
      actionType: actionType,
      page: pageName,
      metadata: metadata,
    );
  }

  /// Termine l'action avec succès
  Future<void> endActionSuccess({
    int? duration,
    Map<String, dynamic>? result,
    String? actionType,
  }) async {
    if (_currentActionId != null) {
      await _tracking?.trackActionEnd(
        actionId: _currentActionId!,
        actionType: actionType ?? 'action',
        status: ActionStatus.success,
        page: pageName,
        duration: duration,
        result: result,
      );
      _currentActionId = null;
    }
  }

  /// Termine l'action avec échec
  Future<void> endActionFailure({
    required String errorCode,
    required String errorMessage,
    int? duration,
    String? actionType,
  }) async {
    if (_currentActionId != null) {
      await _tracking?.trackActionEnd(
        actionId: _currentActionId!,
        actionType: actionType ?? 'action',
        status: ActionStatus.failure,
        page: pageName,
        duration: duration,
        errorCode: errorCode,
        errorMessage: errorMessage,
      );
      _currentActionId = null;
    }
  }

  /// Track une erreur
  void trackError(String errorCode, String errorMessage, {String? component}) {
    _tracking?.trackError(
      errorCode: errorCode,
      errorMessage: errorMessage,
      page: pageName,
      component: component,
    );
  }
}

/// Widget pour tracker automatiquement les événements
///
/// Usage:
/// ```dart
/// TrackingWrapper(
///   pageName: '/home',
///   child: HomeScreen(),
/// )
/// ```
class TrackingWrapper extends ConsumerStatefulWidget {
  final String pageName;
  final Widget child;
  final bool trackPageView;

  const TrackingWrapper({
    super.key,
    required this.pageName,
    required this.child,
    this.trackPageView = true,
  });

  @override
  ConsumerState<TrackingWrapper> createState() => _TrackingWrapperState();
}

class _TrackingWrapperState extends ConsumerState<TrackingWrapper> {
  @override
  void initState() {
    super.initState();
    if (widget.trackPageView) {
      _trackPageView();
    }
  }

  void _trackPageView() {
    final tracking = ref.read(trackingProvider);
    tracking.trackEvent(
      eventType: TrackingEventType.navigation,
      eventName: 'page_view_${widget.pageName}',
      page: widget.pageName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// Widget bouton avec tracking automatique
///
/// Usage:
/// ```dart
/// TrackingButton(
///   elementId: 'save_button',
///   pageName: '/profile',
///   onPressed: () => saveProfile(),
///   child: Text('Sauvegarder'),
/// )
/// ```
class TrackingButton extends ConsumerWidget {
  final String elementId;
  final String pageName;
  final VoidCallback onPressed;
  final Widget child;
  final Map<String, dynamic>? metadata;

  const TrackingButton({
    super.key,
    required this.elementId,
    required this.pageName,
    required this.onPressed,
    required this.child,
    this.metadata,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        // Track le clic
        final tracking = ref.read(trackingProvider);
        tracking.trackClick(
          elementId: elementId,
          page: pageName,
          metadata: metadata,
        );

        // Exécute l'action
        onPressed();
      },
      child: child,
    );
  }
}
