import 'package:flutter/services.dart';

class OsIntegrationService {
  OsIntegrationService._();

  static final instance = OsIntegrationService._();
  static const _channel = MethodChannel('com.recall.app/os_bridge');

  bool _initialized = false;
  void Function(String text)? _onSharedText;

  Future<void> initialize({
    required void Function(String text) onSharedText,
  }) async {
    _onSharedText = onSharedText;
    if (!_initialized) {
      _initialized = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onSharedText' && call.arguments is String) {
          final text = (call.arguments as String).trim();
          if (text.isNotEmpty) {
            _onSharedText?.call(text);
          }
        }
      });
    }

    try {
      final initialText = await _channel.invokeMethod<String>(
        'getInitialSharedText',
      );
      if (initialText != null && initialText.trim().isNotEmpty) {
        _onSharedText?.call(initialText.trim());
      }
    } catch (_) {
      // Ignored in tests or non-Android platforms
    }
  }

  Future<void> updateHomeWidget({
    required int dueCount,
    required int streakDays,
    required int totalCards,
  }) async {
    try {
      await _channel.invokeMethod<bool>('updateHomeWidget', {
        'dueCount': dueCount,
        'streakDays': streakDays,
        'totalCards': totalCards,
      });
    } catch (_) {
      // Ignored in tests or non-Android platforms
    }
  }

  /// Checks native Android device integrity (detects known billing patchers
  /// or repackaged package IDs). Returns true in headless/test environments.
  Future<bool> isBillingEnvironmentSafe() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'checkDeviceIntegrity',
      );
      if (result == null) return true;
      final hasPatcher = result['hasPatcher'] == true;
      final packageValid = result['packageValid'] != false;
      return !hasPatcher && packageValid;
    } catch (_) {
      return true;
    }
  }

  /// Plays a bundled native sound effect (`flip`, `correct`, `wrong`, `streak`, `reminder`).
  Future<void> playSoundEffect(String sound) async {
    try {
      await _channel.invokeMethod<bool>('playSoundEffect', {'sound': sound});
    } catch (_) {
      // Ignored in tests or non-Android platforms
    }
  }
}
