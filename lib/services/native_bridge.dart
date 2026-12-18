import 'dart:io';
import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _ch = MethodChannel('com.tw1st.mah_wallet/native');

  static Future<bool> canAuthenticateDevice() async {
    if (!Platform.isAndroid) return false;
    try {
      return (await _ch.invokeMethod<bool>('canAuthenticateDevice')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticateDevice({
    String title = 'Unlock Mah Wallet',
    String subtitle = 'Use your fingerprint, face, PIN, or pattern',
  }) async {
    if (!Platform.isAndroid) return true;
    try {
      return (await _ch.invokeMethod<bool>('authenticateDevice', {
        'title': title,
        'subtitle': subtitle,
      })) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openAppSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod('openAppSettings');
    } catch (_) {}
  }

  static Future<bool> exportBackupJson(String json) async {
    if (!Platform.isAndroid) return false;
    try {
      return (await _ch.invokeMethod<bool>('exportBackupJson', {'json': json})) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> importBackupJson() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _ch.invokeMethod<String>('importBackupJson');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> shareAppApk() async {
    if (!Platform.isAndroid) return false;
    try {
      return (await _ch.invokeMethod<bool>('shareAppApk')) ?? false;
    } catch (_) {
      return false;
    }
  }
}
