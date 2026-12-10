import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists rider JWT tokens securely and non-sensitive rider session flags locally.
class DeliveryStorageService {
  DeliveryStorageService({
    FlutterSecureStorage? secureStorage,
    SharedPreferences? prefs,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage() {
    _prefs = prefs;
  }

  static const String _accessTokenKey = 'delivery_access_token';
  static const String _refreshTokenKey = 'delivery_refresh_token';
  static const String _accessTokenBackupKey = 'delivery_access_token_backup';
  static const String _refreshTokenBackupKey = 'delivery_refresh_token_backup';
  static const String _riderIdKey = 'delivery_rider_id';
  static const String _riderNameKey = 'delivery_rider_name';
  static const String _riderPhoneKey = 'delivery_rider_phone';
  static const String _vehicleNumberKey = 'delivery_vehicle_number';
  static const String _kycStatusKey = 'delivery_kyc_status';
  static const String _isOnlineKey = 'delivery_is_online';

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _prefs;

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> init() async {
    await _ensurePrefs();
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await _secureStorage.write(key: _accessTokenKey, value: accessToken);
      await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
    } catch (_) {
      // Some Android OEMs throw KeyStore exceptions on debug reinstalls; backup below preserves session.
    }
    final prefs = await _ensurePrefs();
    await prefs.setString(_accessTokenBackupKey, accessToken);
    await prefs.setString(_refreshTokenBackupKey, refreshToken);
  }

  Future<String?> getAccessToken() async {
    try {
      final secure = await _secureStorage.read(key: _accessTokenKey);
      if (secure != null && secure.trim().isNotEmpty) {
        return secure;
      }
    } catch (_) {}
    final prefs = await _ensurePrefs();
    return prefs.getString(_accessTokenBackupKey);
  }

  Future<String?> getRefreshToken() async {
    try {
      final secure = await _secureStorage.read(key: _refreshTokenKey);
      if (secure != null && secure.trim().isNotEmpty) {
        return secure;
      }
    } catch (_) {}
    final prefs = await _ensurePrefs();
    return prefs.getString(_refreshTokenBackupKey);
  }

  Future<bool> hasSession() async {
    final token = await getAccessToken();
    return token != null && token.trim().isNotEmpty;
  }

  Future<void> saveRiderMeta({
    String? riderId,
    String? name,
    String? phone,
    String? vehicleNumber,
    String? kycStatus,
    bool? isOnline,
  }) async {
    final prefs = await _ensurePrefs();
    if (riderId != null) await prefs.setString(_riderIdKey, riderId);
    if (name != null) await prefs.setString(_riderNameKey, name);
    if (phone != null) await prefs.setString(_riderPhoneKey, phone);
    if (vehicleNumber != null) {
      await prefs.setString(_vehicleNumberKey, vehicleNumber);
    }
    if (kycStatus != null) await prefs.setString(_kycStatusKey, kycStatus);
    if (isOnline != null) await prefs.setBool(_isOnlineKey, isOnline);
  }

  Future<String?> getRiderId() async =>
      (await _ensurePrefs()).getString(_riderIdKey);

  Future<String?> getRiderName() async =>
      (await _ensurePrefs()).getString(_riderNameKey);

  Future<String?> getRiderPhone() async =>
      (await _ensurePrefs()).getString(_riderPhoneKey);

  Future<String?> getVehicleNumber() async =>
      (await _ensurePrefs()).getString(_vehicleNumberKey);

  Future<String> getKycStatus() async =>
      (await _ensurePrefs()).getString(_kycStatusKey) ?? 'PENDING';

  Future<bool> getIsOnline() async =>
      (await _ensurePrefs()).getBool(_isOnlineKey) ?? false;

  Future<void> clearSession() async {
    try {
      await _secureStorage.delete(key: _accessTokenKey);
      await _secureStorage.delete(key: _refreshTokenKey);
    } catch (_) {}
    final prefs = await _ensurePrefs();
    await prefs.remove(_accessTokenBackupKey);
    await prefs.remove(_refreshTokenBackupKey);
    await prefs.remove(_riderIdKey);
    await prefs.remove(_riderNameKey);
    await prefs.remove(_riderPhoneKey);
    await prefs.remove(_vehicleNumberKey);
    await prefs.remove(_kycStatusKey);
    await prefs.remove(_isOnlineKey);
  }
}
