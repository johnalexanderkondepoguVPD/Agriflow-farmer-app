import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

/// Singleton service that monitors internet connectivity.
///
/// Designed strictly according to the architecture requirement:
/// 1. Internet OFF -> request fails -> error state shown.
/// 2. Internet ON -> notifies listeners -> stale error cleared, restoring normal UI.
/// 3. Does NOT automatically spam or hammer backend APIs when internet returns;
///    instead leaves the UI in a clean state waiting for explicit user action
///    (Pull-to-Refresh or Retry tap).
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final ValueNotifier<bool> isOnlineNotifier = ValueNotifier<bool>(true);
  final List<VoidCallback> _onRestoredCallbacks = [];
  Timer? _pollTimer;
  bool _isChecking = false;

  bool get isOnline => isOnlineNotifier.value;

  void initialize() {
    _startPolling();
    checkConnectivity();
  }

  void dispose() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void addOnRestoredListener(VoidCallback callback) {
    if (!_onRestoredCallbacks.contains(callback)) {
      _onRestoredCallbacks.add(callback);
    }
  }

  void removeOnRestoredListener(VoidCallback callback) {
    _onRestoredCallbacks.remove(callback);
  }

  void _startPolling() {
    _pollTimer?.cancel();
    // Poll every 4 seconds to detect when network returns quickly
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      checkConnectivity();
    });
  }

  Future<bool> checkConnectivity() async {
    if (_isChecking) return isOnlineNotifier.value;
    _isChecking = true;

    bool connected = false;
    try {
      final lookup = await InternetAddress.lookup('8.8.8.8')
          .timeout(const Duration(seconds: 2));
      if (lookup.isNotEmpty && lookup[0].rawAddress.isNotEmpty) {
        connected = true;
      }
    } catch (_) {
      connected = false;
    } finally {
      _isChecking = false;
    }

    final wasOffline = !isOnlineNotifier.value;
    if (isOnlineNotifier.value != connected) {
      isOnlineNotifier.value = connected;
      if (wasOffline && connected) {
        // Network transitioned from offline -> online!
        // Notify screens to clear stale connectivity errors.
        _notifyRestored();
      }
    }

    return connected;
  }

  void markOffline() {
    if (isOnlineNotifier.value) {
      isOnlineNotifier.value = false;
    }
  }

  void _notifyRestored() {
    for (final cb in List<VoidCallback>.from(_onRestoredCallbacks)) {
      try {
        cb();
      } catch (_) {}
    }
  }
}
