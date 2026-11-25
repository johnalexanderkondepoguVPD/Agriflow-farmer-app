import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class CredentialManagerService {
  static const MethodChannel _channel = MethodChannel('com.srisivasai.seeds/credentials');

  /// Request saved login credentials from Android Credential Manager / Google Password Manager
  static Future<Map<String, String>?> getSavedCredential() async {
    try {
      final result = await _channel.invokeMethod<Map>('getSavedCredential');
      if (result != null && result['username'] != null && result['password'] != null) {
        return {
          'username': result['username'].toString(),
          'password': result['password'].toString(),
        };
      }
    } catch (e) {
      // Credential Manager note / prompt dismissed
      if (kDebugMode) {
        debugPrint('[CredentialManagerService] getSavedCredential note: $e');
      }
    }
    return null;
  }

  /// Prompt Android Credential Manager to save login password after successful login
  static Future<bool> saveCredential({
    required String username,
    required String password,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('saveCredential', {
        'username': username,
        'password': password,
      });
      return result ?? false;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[CredentialManagerService] saveCredential error: $e');
      }
      return false;
    }
  }
}
