import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../routing/app_router.dart';
import '../../data/repositories/farmer_repository.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (kDebugMode) {
    debugPrint('Handling background/terminated message: ${message.messageId}');
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  FirebaseMessaging? get _fcm {
    try {
      return FirebaseMessaging.instance;
    } catch (_) {
      return null;
    }
  }
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  static const String _channelId = 'high_importance_channel';
  static const String _channelName = 'High Importance Notifications';
  static const String _channelDescription = 'This channel is used for important notifications.';

  bool _initialized = false;
  String? _currentToken;
  bool _isTokenRegistered = false;
  String? _registeredUserId;
  FarmerRepository? _farmerRepository;
  Map<String, dynamic>? _pendingData;

  void _log(String msg) {
    if (kDebugMode) {
      debugPrint(msg);
    }
  }

  // ── Reactive Notification State Notifiers ─────────────────────────────────
  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  final ValueNotifier<List<Map<String, dynamic>>> notifications =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(false);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  String? get currentToken => _currentToken;
  bool get isTokenRegistered => _isTokenRegistered;
  bool get hasPendingNotification => _pendingData != null;

  void setRepository(FarmerRepository repository) {
    _farmerRepository = repository;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    } catch (e) {
      if (kDebugMode) debugPrint('Firebase initializeApp error: $e');
    }

    // Android notification channel setup
    try {
      const AndroidNotificationChannel channel1 = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      const AndroidNotificationChannel channel2 = AndroidNotificationChannel(
        'srisivasai_high_importance_channel',
        'Sri Siva Sai Notifications',
        description: 'Important notifications, order updates, and booking alerts.',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      const AndroidInitializationSettings androidInitSettings =
          AndroidInitializationSettings('@drawable/ic_notification');

      const InitializationSettings initSettings = InitializationSettings(
        android: androidInitSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          if (response.payload != null && response.payload!.isNotEmpty) {
            try {
              final decoded = jsonDecode(response.payload!);
              if (decoded is Map<String, dynamic>) {
                _dispatchNotificationTap(decoded);
                return;
              }
            } catch (_) {}
            _dispatchNotificationTap({'raw': response.payload});
          } else {
            _dispatchNotificationTap({});
          }
        },
      );

      final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImplementation != null) {
        await androidImplementation.createNotificationChannel(channel1);
        await androidImplementation.createNotificationChannel(channel2);
        await androidImplementation.requestNotificationsPermission();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Local notifications init error: $e');
    }

    // Request permissions (Android 13+) non-blockingly with timeout
    unawaited(_requestPermissions());

    // Listeners for Foreground, Background Tap, and Terminated Tap
    _setupFCMListeners();

    // Fetch initial FCM token safely into memory
    unawaited(_initToken());
  }

  String? _lastTokenError;
  String? _lastRegistrationError;
  String? _lastRegistrationStatus;

  String? get lastTokenError => _lastTokenError;
  String? get lastRegistrationError => _lastRegistrationError;
  String? get lastRegistrationStatus => _lastRegistrationStatus;

  Future<void> _requestPermissions() async {
    try {
      final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
      }

      final fcm = _fcm;
      if (fcm == null) return;
      final settings = await fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      ).timeout(const Duration(seconds: 8));
      _log('[FCM-T02] notification permission status = ${settings.authorizationStatus}');
    } catch (e) {
      _log('[FCM-T02] Error requesting notification permission: $e');
    }
  }

  Future<void> _initToken() async {
    try {
      final fcm = _fcm;
      if (fcm == null) return;
      final token = await fcm.getToken().timeout(const Duration(seconds: 15));
      if (token != null && token.isNotEmpty) {
        _currentToken = token;
        _lastTokenError = null;
        final preview = token.length > 6 ? token.substring(token.length - 6) : token;
        _log('[FCM-T03] getToken completed');
        _log('[FCM-T04] token fingerprint = ******$preview');
        // Attempt registration in case session was already restored
        await registerTokenWithBackend();
      } else {
        _lastTokenError = 'getToken returned null or empty';
        _log('[FCM-T03] getToken returned empty or null');
      }
    } catch (e) {
      _lastTokenError = e.toString();
      _log('[FCM-T03] Error getting FCM token: $e');
    }

    _fcm?.onTokenRefresh.listen((newToken) {
      _currentToken = newToken;
      _isTokenRegistered = false;
      final preview = newToken.length > 6 ? newToken.substring(newToken.length - 6) : newToken;
      _log('[FCM-T11] token refresh received = ******$preview');
      _log('[FCM-T12] token re-registration attempted');
      registerTokenWithBackend(force: true);
    });
  }

  /// Reliable Post-Authentication FCM Token Registration Handshake
  Future<bool> registerTokenWithBackend({bool force = false}) async {
    final repo = _farmerRepository ?? FarmerRepository();
    final hasAuth = await repo.hasValidToken();
    _log('[FCM-T06] access token available = $hasAuth');
    if (!hasAuth) {
      // Not authenticated yet — token is safely buffered in memory
      _isTokenRegistered = false;
      _lastRegistrationStatus = 'Not authenticated (no JWT)';
      return false;
    }

    if (_currentToken == null || _currentToken!.isEmpty) {
      try {
        final fcm = _fcm;
        if (fcm != null) {
          _currentToken = await fcm.getToken().timeout(const Duration(seconds: 15));
        }
        _lastTokenError = null;
        if (_currentToken != null && _currentToken!.isNotEmpty) {
          final preview = _currentToken!.length > 6 ? _currentToken!.substring(_currentToken!.length - 6) : _currentToken!;
          _log('[FCM-T03] getToken completed during registration');
          _log('[FCM-T04] token fingerprint = ******$preview');
        }
      } catch (e) {
        _lastTokenError = e.toString();
        _log('[FCM-T03] getToken during registration failed: $e');
      }
    }

    if (_currentToken == null || _currentToken!.isEmpty) {
      _lastRegistrationStatus = 'FCM token unavailable: ${_lastTokenError ?? "null"}';
      _log('[FCM-T10] token registration FAILURE: FCM token unavailable');
      return false;
    }

    final currentUserId = repo.currentUser?.id;
    _log('[FCM-T05] authenticated user ID = $currentUserId');
    if (!force && _isTokenRegistered && _registeredUserId == currentUserId && currentUserId != null) {
      _lastRegistrationStatus = 'Already registered for active user session';
      return true; // Already registered for this active user session
    }

    final preview = _currentToken!.length > 6 ? _currentToken!.substring(_currentToken!.length - 6) : _currentToken!;
    _log('[FCM-T07] registering token with backend (suffix: $preview)');

    try {
      await repo.registerPushToken(_currentToken!);
      _isTokenRegistered = true;
      _registeredUserId = currentUserId;
      _lastRegistrationError = null;
      _lastRegistrationStatus = 'SUCCESS (200 OK)';
      _log('[FCM-T08] registration HTTP status = 200');
      _log('[FCM-T10] token registration SUCCESS');
      return true;
    } catch (e) {
      _isTokenRegistered = false;
      _lastRegistrationError = e.toString();
      _lastRegistrationStatus = 'FAILED: $e';
      _log('[FCM-T08] registration error = $e');
      _log('[FCM-T10] token registration FAILURE');
      return false;
    }
  }

  /// Authoritative backend notification refresh — updates in-app notification count & list
  Future<void> refreshNotifications() async {
    final repo = _farmerRepository ?? FarmerRepository();
    final hasAuth = await repo.hasValidToken();
    if (!hasAuth) return;

    try {
      isLoading.value = true;
      error.value = null;

      final results = await Future.wait([
        repo.getNotifications(),
        repo.getUnreadNotificationsCount(),
      ]);

      notifications.value = results[0] as List<Map<String, dynamic>>;
      unreadCount.value = results[1] as int;
      error.value = null;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  /// Mark single notification as read and update state
  Future<void> markNotificationRead(String notificationId) async {
    final repo = _farmerRepository ?? FarmerRepository();
    try {
      await repo.markNotificationRead(notificationId);
      final currentList = List<Map<String, dynamic>>.from(notifications.value);
      for (var n in currentList) {
        if (n['id']?.toString() == notificationId) {
          n['is_read'] = true;
        }
      }
      notifications.value = currentList;
      if (unreadCount.value > 0) {
        unreadCount.value = unreadCount.value - 1;
      }
    } catch (_) {}
  }

  /// Mark all notifications as read and update state
  Future<void> markAllNotificationsRead() async {
    final repo = _farmerRepository ?? FarmerRepository();
    try {
      await repo.markAllNotificationsRead();
      final currentList = List<Map<String, dynamic>>.from(notifications.value);
      for (var n in currentList) {
        n['is_read'] = true;
      }
      notifications.value = currentList;
      unreadCount.value = 0;
    } catch (_) {}
  }

  /// Reset state on user logout
  void onSignOut() {
    _isTokenRegistered = false;
    _registeredUserId = null;
    unreadCount.value = 0;
    notifications.value = [];
  }

  void _setupFCMListeners() {
    // 1. FOREGROUND MESSAGES: Refresh authoritative backend data immediately & display banner
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final title = (message.notification?.title != null && message.notification!.title!.trim().isNotEmpty)
          ? message.notification!.title!
          : (message.data['title']?.toString().trim().isNotEmpty == true)
              ? message.data['title'].toString()
              : 'Sri Siva Sai Seeds';

      final body = (message.notification?.body != null && message.notification!.body!.trim().isNotEmpty)
          ? message.notification!.body!
          : (message.data['body']?.toString().trim().isNotEmpty == true)
              ? message.data['body'].toString()
              : (message.data['message']?.toString().trim().isNotEmpty == true)
                  ? message.data['message'].toString()
                  : 'You have a new update.';

      _log('[FCM-TRACE-1] FOREGROUND FCM RECEIVED');
      _log('[FCM-TRACE-2] messageId: ${message.messageId}');
      _log('[FCM-TRACE-3] notification title: $title');
      _log('[FCM-TRACE-4] notification body: $body');
      _log('[FCM-TRACE-5] data payload: ${message.data}');
      _log('[FCM-TRACE-6] data keys: ${message.data.keys.toList()}');
      _log('[FCM-TRACE-7] notification object null/non-null: ${message.notification != null}');

      // Authoritative real-time sync with backend
      refreshNotifications();

      // Display local banner notification
      _log('[FCM-TRACE-8] CALLING LOCAL NOTIFICATION');
      _showLocalNotification(message);
    }, onError: (err, stack) {
      _log('[FCM-TRACE-ERROR] onMessage error: $err');
      _log('$stack');
    });

    try {
      // 2. BACKGROUND TAP (App in background, tapped notification)
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _log('[FCM-DEBUG] Notification tapped while app in background: ${message.data}');
        refreshNotifications();
        _dispatchNotificationTap(message.data);
      });

      // 3. TERMINATED TAP (App was completely closed, opened via notification)
      _fcm?.getInitialMessage().then((RemoteMessage? message) {
        if (message != null && message.data.isNotEmpty) {
          _pendingData = message.data;
          _log('[FCM-DEBUG] Stored initial message for deferred handling: ${message.data}');
        }
      });
    } catch (_) {}
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    try {
      final notification = message.notification;
      final title = (notification?.title != null && notification!.title!.trim().isNotEmpty)
          ? notification.title!
          : (message.data['title']?.toString().trim().isNotEmpty == true)
              ? message.data['title'].toString()
              : 'Sri Siva Sai Seeds';

      final body = (notification?.body != null && notification!.body!.trim().isNotEmpty)
          ? notification.body!
          : (message.data['body']?.toString().trim().isNotEmpty == true)
              ? message.data['body'].toString()
              : (message.data['message']?.toString().trim().isNotEmpty == true)
                  ? message.data['message'].toString()
                  : 'You have a new update.';

      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@drawable/ic_notification',
        ticker: 'Sri Siva Sai Seeds',
        channelShowBadge: true,
        visibility: NotificationVisibility.public,
      );

      const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
      final int notificationId = (DateTime.now().millisecondsSinceEpoch ~/ 1000) & 0x7FFFFFFF;

      await _localNotifications.show(
        notificationId,
        title,
        body,
        platformDetails,
        payload: jsonEncode(message.data),
      );

      _log('[FCM-TRACE-9] LOCAL NOTIFICATION SHOW COMPLETED');
    } catch (e) {
      _log('[FCM-TRACE-ERROR] _showLocalNotification error: $e');
    }
  }

  /// Diagnostic Test for Local Notification rendering without FCM
  Future<void> showDiagnosticNotification() async {
    try {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@drawable/ic_notification',
        ticker: 'Sri Siva Sai Seeds',
        channelShowBadge: true,
        visibility: NotificationVisibility.public,
      );

      const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
      final int notificationId = (DateTime.now().millisecondsSinceEpoch ~/ 1000) & 0x7FFFFFFF;

      await _localNotifications.show(
        notificationId,
        'FCM Diagnostic Test',
        'Local notification rendering verified successfully.',
        platformDetails,
        payload: jsonEncode({'route': '/notifications'}),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Diagnostic notification error: $e');
    }
  }

  /// ONE centralized notification-tap dispatcher
  void _dispatchNotificationTap(Map<String, dynamic> data) {
    final route = resolveRouteFromData(data);
    if (kDebugMode) {
      debugPrint('Centralized notification tap navigating to: $route with payload: $data');
    }
    try {
      appRouter.go(route);
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to navigate to $route: $e');
    }
  }

  /// Consumes and returns the pending route if the app was launched from a terminated notification tap.
  String? consumePendingRoute() {
    if (_pendingData == null) return null;
    final data = _pendingData!;
    _pendingData = null;
    return resolveRouteFromData(data);
  }

  /// Resolves actual FCM data payload to existing Farmer destinations
  static String resolveRouteFromData(Map<String, dynamic> data) {
    // 1. Direct deep link or destination if explicitly provided
    final destination = data['destination'] ?? data['deep_link'] ?? data['route'];
    if (destination != null && destination.toString().trim().isNotEmpty) {
      final destStr = destination.toString().trim();
      if (destStr.startsWith('/')) return destStr;
    }

    // 2. Resolve based on actual backend reference_type / entity_type / event_type
    final refType = (data['reference_type'] ?? data['entity_type'] ?? data['event_type'] ?? '')
        .toString()
        .toLowerCase()
        .trim();
    final refId = (data['reference_id'] ?? data['entity_id'] ?? '').toString().trim();

    // A. Seed Purchase submitted / updated
    if (refType.contains('seed') || refType.contains('purchase')) {
      return '/seeds?tab=history';
    }

    // B. Grain Sale reviewed / Payment released / Delivery inspected / Procurement
    if (refType.contains('grain') || refType.contains('sale') || refType.contains('procure')) {
      return '/grain';
    }

    // C. Booking confirmed / cancelled / Slot updated
    if (refType.contains('booking') || refType.contains('slot')) {
      return '/grain';
    }

    // D. Farm Visit / Crop stage updated
    if (refType.contains('crop') || refType.contains('visit') || refType.contains('farm')) {
      if (refId.isNotEmpty) {
        return '/crops?crop_id=$refId';
      }
      return '/crops';
    }

    // E. Bank change request / approval / rejection
    if (refType.contains('bank')) {
      return '/account?tab=bank';
    }

    // F. Farmer Profile approved / KYC / Document
    if (refType.contains('profile') ||
        refType.contains('farmer') ||
        refType.contains('kyc') ||
        refType.contains('document')) {
      return '/account';
    }

    // F. Transaction / Ledger credit / debit
    if (refType.contains('transaction') || refType.contains('ledger')) {
      return '/account';
    }

    // G. Unknown / generic notification -> safe fallback to notification screen
    return '/notifications';
  }
}
