import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/delivery_api_constants.dart';
import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/services/delivery_storage_service.dart';
import 'models/rider_auth_models.dart';

/// Auth & onboarding repository targeting `/v1/delivery/...` endpoints with
/// graceful local fallback while backend delivery routes are not yet live.
class DeliveryAuthRepository {
  DeliveryAuthRepository({
    required DeliveryDioClient dioClient,
    required DeliveryStorageService storageService,
  })  : _dio = dioClient,
        _storage = storageService;

  static const String _profileCacheKey = 'delivery_rider_profile_json';

  final DeliveryDioClient _dio;
  final DeliveryStorageService _storage;
  String? _lastDevOtp;

  String? get lastDevOtp => _lastDevOtp;

  Future<RiderProfile?> restoreSession() async {
    await _storage.init();
    final hasSession = await _storage.hasSession();
    if (!hasSession) return null;

    try {
      final response = await _dio.get<dynamic>(DeliveryApiConstants.profile);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final profile = RiderProfile.fromJson(payload);
        await _cacheProfile(profile);
        return profile;
      }
    } catch (_) {
      // Clear check: if refresh token was rejected (401/403), stay logged out;
      // otherwise keep cached profile during offline/transient network failures.
    }

    if (!(await _storage.hasSession())) {
      return null;
    }

    return _readCachedProfile();
  }

  Future<void> requestOtp(String mobileNumber) async {
    _lastDevOtp = null;
    try {
      final response = await _dio.post<dynamic>(
        DeliveryApiConstants.requestOtp,
        data: <String, dynamic>{'mobileNumber': mobileNumber},
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final rawOtp = payload['devOtp']?.toString().trim() ??
            payload['otp']?.toString().trim();
        if (rawOtp != null && rawOtp.isNotEmpty) {
          _lastDevOtp = rawOtp;
        }
      }
    } on DeliveryApiException catch (e) {
      if (e.isNotFound || e.isNetworkError) {
        _lastDevOtp = '123456';
        return;
      }
      rethrow;
    }
  }

  Future<RiderProfile> verifyOtp({
    required String mobileNumber,
    required String otp,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        DeliveryApiConstants.verifyOtp,
        data: <String, dynamic>{
          'mobileNumber': mobileNumber,
          'otp': otp,
        },
      );
      final body = response.data;
      if (body is Map<String, dynamic>) {
        final payload = body['data'] is Map<String, dynamic>
            ? body['data'] as Map<String, dynamic>
            : body;
        final accessToken = payload['accessToken']?.toString() ?? '';
        final refreshToken = payload['refreshToken']?.toString() ?? '';
        if (accessToken.isNotEmpty) {
          await _storage.saveTokens(
            accessToken: accessToken,
            refreshToken: refreshToken.isNotEmpty ? refreshToken : accessToken,
          );
        }
        final riderJson = payload['rider'] is Map<String, dynamic>
            ? payload['rider'] as Map<String, dynamic>
            : (payload['partner'] is Map<String, dynamic>
                ? payload['partner'] as Map<String, dynamic>
                : <String, dynamic>{});
        final profile = riderJson.isNotEmpty
            ? RiderProfile.fromJson(riderJson)
            : RiderProfile(
                id: 'rider_${DateTime.now().millisecondsSinceEpoch}',
                name: '',
                phone: mobileNumber,
              );
        await _cacheProfile(profile);
        return profile;
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) {
        rethrow;
      }
    }

    // Frontend fallback session when `/v1/delivery/auth/verify-otp` is absent
    final existing = await _readCachedProfile();
    await _storage.saveTokens(
      accessToken: 'local_rider_access_${DateTime.now().millisecondsSinceEpoch}',
      refreshToken: 'local_rider_refresh_${DateTime.now().millisecondsSinceEpoch}',
    );
    final profile = (existing != null && existing.phone == mobileNumber)
        ? existing
        : RiderProfile(
            id: 'rider_${DateTime.now().millisecondsSinceEpoch}',
            name: existing?.name ?? '',
            phone: mobileNumber,
            kycStatus: existing?.kycStatus ?? RiderKycStatus.notSubmitted,
          );
    await _cacheProfile(profile);
    return profile;
  }

  Future<String> uploadDocument({
    required List<int> bytes,
    required String fileName,
    String folder = 'kyc',
    String? field,
    String? orderId,
  }) async {
    try {
      final response = await _dio.uploadFile<dynamic>(
        DeliveryApiConstants.uploadDocument,
        bytes: bytes,
        fileName: fileName,
        folder: folder,
        field: field,
        orderId: orderId,
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final url = payload['url']?.toString() ??
            payload['secureUrl']?.toString() ??
            payload['fileUrl']?.toString();
        if (url != null && url.trim().isNotEmpty) {
          return url.trim();
        }
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
    return fileName;
  }

  Future<RiderProfile> saveOnboardingStep(RiderProfile profile) async {
    RiderProfile resolved = profile;
    try {
      final response = await _dio.post<dynamic>(
        DeliveryApiConstants.onboarding,
        data: profile.toJson(),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        if (payload.containsKey('id') || payload.containsKey('phone')) {
          resolved = RiderProfile.fromJson(payload);
        }
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }

    await _cacheProfile(resolved);
    return resolved;
  }

  Future<RiderProfile> submitKyc(RiderProfile profile) async {
    RiderProfile submitted = profile.copyWith(kycStatus: RiderKycStatus.pending);
    try {
      final response = await _dio.post<dynamic>(
        DeliveryApiConstants.kycSubmit,
        data: submitted.toJson(),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        if (payload.containsKey('id') || payload.containsKey('phone')) {
          submitted = RiderProfile.fromJson(payload);
        }
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }

    await _cacheProfile(submitted);
    return submitted;
  }

  Future<RiderProfile> refreshStatus(RiderProfile current) async {
    try {
      final response = await _dio.get<dynamic>(DeliveryApiConstants.profile);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final fetched = RiderProfile.fromJson(payload);
        await _cacheProfile(fetched);
        return fetched;
      }
    } catch (_) {
      // Fallback keeps current state if offline/not implemented
    }
    return current;
  }

  Future<RiderProfile> approveDemoVerification(RiderProfile current) async {
    RiderProfile approved = current.copyWith(kycStatus: RiderKycStatus.verified);
    try {
      final response = await _dio.post<dynamic>(
        DeliveryApiConstants.kycDemoApprove,
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        if (payload.containsKey('id') || payload.containsKey('phone')) {
          approved = RiderProfile.fromJson(payload);
        }
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
    await _cacheProfile(approved);
    return approved;
  }

  Future<void> logout() async {
    try {
      await _dio.post<dynamic>(DeliveryApiConstants.logout);
    } catch (_) {
      // Clear local session regardless of network failure
    }
    await _storage.clearSession();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileCacheKey);
  }

  Future<void> _cacheProfile(RiderProfile profile) async {
    await _storage.saveRiderMeta(
      riderId: profile.id,
      name: profile.name,
      phone: profile.phone,
      vehicleNumber: profile.vehicleNumber,
      kycStatus: profile.kycStatus.apiValue,
      isOnline: profile.isOnline,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileCacheKey, jsonEncode(profile.toJson()));
  }

  Future<RiderProfile?> _readCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileCacheKey);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return RiderProfile.fromJson(decoded);
        }
      } catch (_) {}
    }

    final phone = await _storage.getRiderPhone();
    if (phone == null || phone.isEmpty) return null;

    return RiderProfile(
      id: (await _storage.getRiderId()) ?? 'rider_local',
      name: (await _storage.getRiderName()) ?? '',
      phone: phone,
      vehicleNumber: (await _storage.getVehicleNumber()) ?? '',
      kycStatus: RiderKycStatus.fromString(await _storage.getKycStatus()),
      isOnline: await _storage.getIsOnline(),
    );
  }
}
