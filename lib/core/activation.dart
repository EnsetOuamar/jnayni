import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'money.dart' show normalizeDigits;

enum ActivationResult { success, wrong, tooManyAttempts }

/// First-launch activation code. Once the right code is typed, the phone
/// remembers it and never asks again.
///
/// To change the code, generate its SHA-256 and replace [_codeHash]:
///   printf '%s' "mynewcode" | sha256sum
class Activation {
  static const _prefsKey = 'activated_v1';

  // SHA-256 of the activation code (the code itself is not stored in the app).
  static const _codeHash =
      '6b2230d3ac7397f082c245c1fa58d58c85a72a424f4d2f599afa2bcce2d57af4';

  static int _failures = 0;
  static DateTime? _blockedUntil;

  static String _hash(String s) => sha256.convert(utf8.encode(s)).toString();

  static String _normalize(String s) =>
      normalizeDigits(s.trim()).toLowerCase().replaceAll(' ', '');

  static Future<bool> isActivated() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefsKey) ?? false;
  }

  static Future<ActivationResult> tryActivate(String input) async {
    final now = DateTime.now();
    if (_blockedUntil != null && now.isBefore(_blockedUntil!)) {
      return ActivationResult.tooManyAttempts;
    }
    if (_hash(_normalize(input)) == _codeHash) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, true);
      _failures = 0;
      return ActivationResult.success;
    }
    _failures++;
    if (_failures >= 5) {
      _failures = 0;
      _blockedUntil = now.add(const Duration(seconds: 30));
    }
    return ActivationResult.wrong;
  }
}
