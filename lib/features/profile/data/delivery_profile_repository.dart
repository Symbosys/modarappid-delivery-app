import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/delivery_api_constants.dart';
import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/services/delivery_storage_service.dart';
import '../../auth/data/models/rider_auth_models.dart';

/// Repository for Rider Profile, City Zone, Vehicle & Payout Account updates.
///
/// Talks to `/v1/delivery/profile` when `moda-backend` delivery routes are live
/// and cleanly falls back to local persistence when routes return 404/offline.
class DeliveryProfileRepository {
  DeliveryProfileRepository({
    required DeliveryDioClient dioClient,
    required DeliveryStorageService storageService,
  })  : _dio = dioClient,
        _storage = storageService;

  static const String _profileCacheKey = 'delivery_partner_profile_cache_v1';

  final DeliveryDioClient _dio;
  final DeliveryStorageService _storage;

  Future<RiderProfile> fetchProfile(RiderProfile fallback) async {
    try {
      final response = await _dio.get<dynamic>(DeliveryApiConstants.profile);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final fetched = RiderProfile.fromJson(payload);
        await _persistLocal(fetched);
        return fetched;
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }

    final cached = await _readLocal();
    return cached ?? fallback;
  }

  Future<RiderProfile> updateProfileDetails({
    required RiderProfile current,
    String? cityZone,
    String? upiId,
    String? bankAccountNumber,
    String? ifscCode,
  }) async {
    final updated = current.copyWith(
      cityZone: cityZone?.trim().isNotEmpty == true
          ? cityZone!.trim()
          : current.cityZone,
      upiId: upiId?.trim().isNotEmpty == true ? upiId!.trim() : current.upiId,
      bankAccountNumber: bankAccountNumber?.trim().isNotEmpty == true
          ? bankAccountNumber!.trim()
          : current.bankAccountNumber,
      ifscCode: ifscCode?.trim().isNotEmpty == true
          ? ifscCode!.trim().toUpperCase()
          : current.ifscCode,
    );

    RiderProfile resolved = updated;
    try {
      final response = await _dio.patch<dynamic>(
        DeliveryApiConstants.profile,
        data: updated.toJson(),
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

    await _persistLocal(resolved);
    await _storage.saveRiderMeta(
      riderId: resolved.id,
      name: resolved.name,
      phone: resolved.phone,
      vehicleNumber: resolved.vehicleNumber,
      kycStatus: resolved.kycStatus.apiValue,
    );
    return resolved;
  }

  Future<void> _persistLocal(RiderProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileCacheKey, jsonEncode(profile.toJson()));
    } catch (_) {}
  }

  Future<RiderProfile?> _readLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_profileCacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return RiderProfile.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }
}
