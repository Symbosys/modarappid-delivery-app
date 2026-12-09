import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/providers/delivery_core_providers.dart';
import '../../data/delivery_auth_repository.dart';
import '../../data/models/rider_auth_models.dart';

final deliveryAuthRepositoryProvider = Provider<DeliveryAuthRepository>((ref) {
  return DeliveryAuthRepository(
    dioClient: ref.watch(deliveryDioClientProvider),
    storageService: ref.watch(deliveryStorageServiceProvider),
  );
});

final riderAuthProvider =
    StateNotifierProvider<RiderAuthNotifier, RiderAuthState>((ref) {
  return RiderAuthNotifier(ref.watch(deliveryAuthRepositoryProvider));
});

class RiderAuthNotifier extends StateNotifier<RiderAuthState> {
  RiderAuthNotifier(this._repo) : super(const RiderAuthState());

  final DeliveryAuthRepository _repo;

  Future<RiderAuthState> restoreSession() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repo.restoreSession();
      if (!mounted) return state;
      state = RiderAuthState(
        isInitialized: true,
        isLoading: false,
        isAuthenticated: profile != null,
        profile: profile,
      );
      return state;
    } catch (e) {
      if (!mounted) return state;
      state = RiderAuthState(
        isInitialized: true,
        isLoading: false,
        isAuthenticated: false,
        errorMessage: e.toString(),
      );
      return state;
    }
  }

  Future<bool> requestOtp(String mobileNumber) async {
    state = state.copyWith(isLoading: true, clearError: true, clearDevOtp: true);
    try {
      await _repo.requestOtp(mobileNumber);
      if (!mounted) return false;
      state = state.copyWith(isLoading: false, devOtp: _repo.lastDevOtp);
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return false;
    }
  }

  Future<RiderProfile?> verifyOtp({
    required String mobileNumber,
    required String otp,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repo.verifyOtp(
        mobileNumber: mobileNumber,
        otp: otp,
      );
      if (!mounted) return null;
      state = RiderAuthState(
        isInitialized: true,
        isLoading: false,
        isAuthenticated: true,
        profile: profile,
      );
      return profile;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return null;
    }
  }

  Future<RiderProfile?> updateOnboardingStep(
    RiderProfile Function(RiderProfile current) transform, {
    bool submitKyc = false,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final base = state.profile ??
          const RiderProfile(
            id: 'rider_local',
            name: '',
            phone: '+91 9876543210',
          );
      final nextProfile = transform(base);
      final saved = submitKyc
          ? await _repo.submitKyc(nextProfile)
          : await _repo.saveOnboardingStep(nextProfile);
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        profile: saved,
      );
      return saved;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return null;
    }
  }

  Future<RiderProfile?> savePersonalAndVehicle({
    required String fullName,
    required String cityZone,
    required RiderVehicleType vehicleType,
    required String vehicleNumber,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final base = state.profile ??
          const RiderProfile(id: 'rider_local', name: '', phone: '');
      final updated = await _repo.saveOnboardingStep(
        base.copyWith(
          name: fullName.trim(),
          cityZone: cityZone.trim(),
          vehicleType: vehicleType,
          vehicleNumber: vehicleNumber.trim().toUpperCase(),
        ),
      );
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        profile: updated,
      );
      return updated;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return null;
    }
  }

  Future<RiderProfile?> submitKycDocuments({
    required String drivingLicenseNumber,
    required String rcNumber,
    required String idProofNumber,
    required String dlImagePath,
    required String rcImagePath,
    required String idImagePath,
    required String bankAccountNumber,
    required String ifscCode,
    required String upiId,
    bool saveAsDraft = false,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final base = state.profile ??
          const RiderProfile(id: 'rider_local', name: '', phone: '');
      final nextProfile = base.copyWith(
        drivingLicenseNumber: drivingLicenseNumber.trim().toUpperCase(),
        rcNumber: rcNumber.trim().toUpperCase(),
        idProofNumber: idProofNumber.trim().toUpperCase(),
        dlImagePath: dlImagePath,
        rcImagePath: rcImagePath,
        idImagePath: idImagePath,
        bankAccountNumber: bankAccountNumber.trim(),
        ifscCode: ifscCode.trim().toUpperCase(),
        upiId: upiId.trim(),
      );
      final saved = saveAsDraft
          ? await _repo.saveOnboardingStep(nextProfile)
          : await _repo.submitKyc(nextProfile);
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        profile: saved,
      );
      return saved;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return null;
    }
  }

  Future<RiderProfile?> refreshVerificationStatus() async {
    final current = state.profile;
    if (current == null) return null;
    state = state.copyWith(isLoading: true, clearError: true);
    final updated = await _repo.refreshStatus(current);
    if (!mounted) return null;
    state = state.copyWith(isLoading: false, profile: updated);
    return updated;
  }

  Future<String> uploadPickedFile(
    XFile? file, {
    required String fallbackName,
    String folder = 'kyc',
    String? field,
    String? orderId,
  }) async {
    if (file == null) return fallbackName;
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return file.name;
      final uploaded = await _repo.uploadDocument(
        bytes: bytes,
        fileName: file.name,
        folder: folder,
        field: field,
        orderId: orderId,
      );
      if (mounted && state.profile != null) {
        final target = (field ?? folder).toLowerCase();
        if (target == 'avatar') {
          state = state.copyWith(
            profile: state.profile!.copyWith(avatar: uploaded),
          );
        } else if (target == 'dl_front') {
          state = state.copyWith(
            profile: state.profile!.copyWith(dlImagePath: uploaded),
          );
        } else if (target == 'dl_back') {
          state = state.copyWith(
            profile: state.profile!.copyWith(dlBackImagePath: uploaded),
          );
        } else if (target == 'rc') {
          state = state.copyWith(
            profile: state.profile!.copyWith(rcImagePath: uploaded),
          );
        } else if (target == 'id') {
          state = state.copyWith(
            profile: state.profile!.copyWith(idImagePath: uploaded),
          );
        }
      }
      return uploaded;
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) {
        if (mounted) {
          state = state.copyWith(errorMessage: e.message);
        }
        rethrow;
      }
      return file.name.isNotEmpty ? file.name : fallbackName;
    } catch (_) {
      return file.name.isNotEmpty ? file.name : fallbackName;
    }
  }

  Future<RiderProfile?> approveDemoVerification() async {
    final current = state.profile ??
        const RiderProfile(
          id: 'rider_demo',
          name: 'Rider Partner',
          phone: '+91 9876543210',
        );
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final approved = await _repo.approveDemoVerification(current);
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        profile: approved,
      );
      return approved;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return null;
    }
  }

  void applyExternalProfile(RiderProfile profile) {
    if (!mounted) return;
    state = state.copyWith(
      isAuthenticated: true,
      profile: profile,
    );
  }

  Future<void> logout() async {
    await _repo.logout();
    if (!mounted) return;
    state = const RiderAuthState(
      isInitialized: true,
      isLoading: false,
      isAuthenticated: false,
      profile: null,
    );
  }
}
