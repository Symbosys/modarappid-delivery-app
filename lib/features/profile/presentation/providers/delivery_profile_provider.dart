import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/delivery_core_providers.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../../data/delivery_profile_repository.dart';

final deliveryProfileRepositoryProvider =
    Provider<DeliveryProfileRepository>((ref) {
  return DeliveryProfileRepository(
    dioClient: ref.watch(deliveryDioClientProvider),
    storageService: ref.watch(deliveryStorageServiceProvider),
  );
});

class DeliveryProfileState {
  const DeliveryProfileState({
    this.isSaving = false,
    this.errorMessage,
  });

  final bool isSaving;
  final String? errorMessage;

  DeliveryProfileState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DeliveryProfileState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final deliveryProfileProvider =
    StateNotifierProvider<DeliveryProfileNotifier, DeliveryProfileState>((ref) {
  return DeliveryProfileNotifier(
    ref.watch(deliveryProfileRepositoryProvider),
    ref,
  );
});

class DeliveryProfileNotifier extends StateNotifier<DeliveryProfileState> {
  DeliveryProfileNotifier(this._repo, this._ref)
      : super(const DeliveryProfileState());

  final DeliveryProfileRepository _repo;
  final Ref _ref;

  Future<RiderProfile?> syncProfile() async {
    final current = _ref.read(riderAuthProvider).profile ??
        const RiderProfile(
          id: 'rider_demo',
          name: 'Md. Saif',
          phone: '9876543210',
          cityZone: 'Ranchi',
          vehicleNumber: 'JH01AB1234',
          kycStatus: RiderKycStatus.verified,
        );
    try {
      final fetched = await _repo.fetchProfile(current);
      if (!mounted) return fetched;
      _ref.read(riderAuthProvider.notifier).applyExternalProfile(fetched);
      return fetched;
    } catch (_) {
      return current;
    }
  }

  Future<bool> updatePayoutAndZone({
    required String cityZone,
    required String upiId,
    required String bankAccountNumber,
    required String ifscCode,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final current = _ref.read(riderAuthProvider).profile ??
          const RiderProfile(
            id: 'rider_demo',
            name: 'Md. Saif',
            phone: '9876543210',
            cityZone: 'Ranchi',
            vehicleNumber: 'JH01AB1234',
            kycStatus: RiderKycStatus.verified,
          );
      final updated = await _repo.updateProfileDetails(
        current: current,
        cityZone: cityZone,
        upiId: upiId,
        bankAccountNumber: bankAccountNumber,
        ifscCode: ifscCode,
      );
      if (!mounted) return false;
      _ref.read(riderAuthProvider.notifier).applyExternalProfile(updated);
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }
}
