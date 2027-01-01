import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Kunci aplikasi (opsional). PIN tidak disimpan, hanya hash-nya.
class AppLock {
  static const _storage = FlutterSecureStorage();
  static final _auth = LocalAuthentication();

  static bool enabled = false;
  static bool biometric = false;
  static int _failed = 0;
  static DateTime? _lockedUntil;

  /// Panggil di main() sebelum runApp.
  static Future<void> load() async {
    enabled = await _storage.read(key: 'lock_hash') != null;
    biometric = await _storage.read(key: 'lock_bio') == '1';
    _failed = int.tryParse(await _storage.read(key: 'lock_failed') ?? '') ?? 0;
    _lockedUntil = DateTime.tryParse(
      await _storage.read(key: 'lock_until') ?? '',
    );
  }

  static String _hash(String pin, String salt) {
    List<int> bytes = utf8.encode('$salt:$pin');
    for (var i = 0; i < 10000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64Encode(bytes);
  }

  static Future<void> setPin(String pin) async {
    final random = Random.secure();
    final salt = base64Encode(List.generate(16, (_) => random.nextInt(256)));
    await _storage.write(key: 'lock_salt', value: salt);
    await _storage.write(key: 'lock_hash', value: _hash(pin, salt));
    enabled = true;
  }

  /// null = PIN benar, selain itu pesan kesalahan.
  static Future<String?> verify(String pin) async {
    final until = _lockedUntil;
    if (until != null && DateTime.now().isBefore(until)) {
      final seconds = until.difference(DateTime.now()).inSeconds + 1;
      return 'Terlalu banyak percobaan. Tunggu $seconds detik.';
    }

    final salt = await _storage.read(key: 'lock_salt') ?? '';
    final ok = _hash(pin, salt) == await _storage.read(key: 'lock_hash');
    _failed = ok ? 0 : _failed + 1;
    // Mulai percobaan ke-5, tiap salah ditahan 30 detik.
    _lockedUntil = _failed >= 5
        ? DateTime.now().add(const Duration(seconds: 30))
        : null;
    await _storage.write(key: 'lock_failed', value: '$_failed');
    await _storage.write(
      key: 'lock_until',
      value: _lockedUntil?.toIso8601String() ?? '',
    );
    return ok ? null : 'PIN salah.';
  }

  static Future<void> disable() async {
    for (final key in ['lock_hash', 'lock_salt', 'lock_bio']) {
      await _storage.delete(key: key);
    }
    enabled = false;
    biometric = false;
  }

  static Future<void> setBiometric(bool value) async {
    await _storage.write(key: 'lock_bio', value: value ? '1' : '0');
    biometric = value;
  }

  static Future<bool> canUseBiometric() async {
    try {
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Buka kunci Sakuin',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false; // pengguna tetap bisa memakai PIN
    }
  }
}
