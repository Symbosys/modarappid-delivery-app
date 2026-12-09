/// Verification states for delivery partner KYC onboarding.
enum RiderKycStatus {
  notSubmitted,
  pending,
  verified,
  rejected;

  static RiderKycStatus fromString(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'VERIFIED':
      case 'APPROVED':
        return RiderKycStatus.verified;
      case 'PENDING':
      case 'UNDER_REVIEW':
        return RiderKycStatus.pending;
      case 'REJECTED':
        return RiderKycStatus.rejected;
      default:
        return RiderKycStatus.notSubmitted;
    }
  }

  String get apiValue {
    switch (this) {
      case RiderKycStatus.notSubmitted:
        return 'NOT_SUBMITTED';
      case RiderKycStatus.pending:
        return 'PENDING';
      case RiderKycStatus.verified:
        return 'VERIFIED';
      case RiderKycStatus.rejected:
        return 'REJECTED';
    }
  }

  String get label {
    switch (this) {
      case RiderKycStatus.notSubmitted:
        return 'Not Submitted';
      case RiderKycStatus.pending:
        return 'Under Review';
      case RiderKycStatus.verified:
        return 'Verified';
      case RiderKycStatus.rejected:
        return 'Action Needed';
    }
  }
}

/// Vehicle types supported for 30-minute hyperlocal fashion delivery.
enum RiderVehicleType {
  bike('Bike'),
  scooter('Scooter'),
  ev('EV'),
  cycle('Cycle');

  const RiderVehicleType(this.label);
  final String label;

  static RiderVehicleType fromString(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final v in values) {
      if (v.label.toLowerCase() == normalized) return v;
    }
    return RiderVehicleType.bike;
  }
}

/// Combined rider profile, vehicle, KYC, and payout metadata aligned with
/// `moda-backend` `DeliveryPartner` schema + onboarding workflow.
class RiderProfile {
  const RiderProfile({
    required this.id,
    required this.name,
    required this.phone,
    this.rating = 4.8,
    this.vehicleType = RiderVehicleType.bike,
    this.vehicleNumber = '',
    this.cityZone = 'Ranchi',
    this.avatar = '',
    this.isOnline = false,
    this.isAvailable = true,
    this.kycStatus = RiderKycStatus.notSubmitted,
    this.drivingLicenseNumber = '',
    this.rcNumber = '',
    this.idProofNumber = '',
    this.dlImagePath = '',
    this.dlBackImagePath = '',
    this.rcImagePath = '',
    this.idImagePath = '',
    this.email = '',
    this.accountHolderName = '',
    this.bankName = '',
    this.bankAccountNumber = '',
    this.ifscCode = '',
    this.upiId = '',
  });

  final String id;
  final String name;
  final String phone;
  final double rating;
  final RiderVehicleType vehicleType;
  final String vehicleNumber;
  final String cityZone;
  final String avatar;
  final bool isOnline;
  final bool isAvailable;
  final RiderKycStatus kycStatus;

  // KYC & Payout fields
  final String drivingLicenseNumber;
  final String rcNumber;
  final String idProofNumber;
  final String dlImagePath;
  final String dlBackImagePath;
  final String rcImagePath;
  final String idImagePath;
  final String email;
  final String accountHolderName;
  final String bankName;
  final String bankAccountNumber;
  final String ifscCode;
  final String upiId;

  bool get hasVehicleInfo =>
      name.trim().isNotEmpty &&
      cityZone.trim().isNotEmpty &&
      (vehicleType == RiderVehicleType.cycle ||
          vehicleNumber.trim().isNotEmpty);

  RiderProfile copyWith({
    String? id,
    String? name,
    String? phone,
    double? rating,
    RiderVehicleType? vehicleType,
    String? vehicleNumber,
    String? cityZone,
    String? avatar,
    bool? isOnline,
    bool? isAvailable,
    RiderKycStatus? kycStatus,
    String? drivingLicenseNumber,
    String? rcNumber,
    String? idProofNumber,
    String? dlImagePath,
    String? dlBackImagePath,
    String? rcImagePath,
    String? idImagePath,
    String? email,
    String? accountHolderName,
    String? bankName,
    String? bankAccountNumber,
    String? ifscCode,
    String? upiId,
  }) {
    return RiderProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      rating: rating ?? this.rating,
      vehicleType: vehicleType ?? this.vehicleType,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      cityZone: cityZone ?? this.cityZone,
      avatar: avatar ?? this.avatar,
      isOnline: isOnline ?? this.isOnline,
      isAvailable: isAvailable ?? this.isAvailable,
      kycStatus: kycStatus ?? this.kycStatus,
      drivingLicenseNumber:
          drivingLicenseNumber ?? this.drivingLicenseNumber,
      rcNumber: rcNumber ?? this.rcNumber,
      idProofNumber: idProofNumber ?? this.idProofNumber,
      dlImagePath: dlImagePath ?? this.dlImagePath,
      dlBackImagePath: dlBackImagePath ?? this.dlBackImagePath,
      rcImagePath: rcImagePath ?? this.rcImagePath,
      idImagePath: idImagePath ?? this.idImagePath,
      email: email ?? this.email,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      bankName: bankName ?? this.bankName,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      upiId: upiId ?? this.upiId,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'phone': phone,
      'rating': rating,
      'vehicleType': vehicleType.label,
      'vehicleNumber': vehicleNumber,
      'cityZone': cityZone,
      'avatar': avatar,
      'isOnline': isOnline,
      'isAvailable': isAvailable,
      'kycStatus': kycStatus.apiValue,
      'drivingLicenseNumber': drivingLicenseNumber,
      'rcNumber': rcNumber,
      'idProofNumber': idProofNumber,
      'dlImagePath': dlImagePath,
      'dlBackImagePath': dlBackImagePath,
      'rcImagePath': rcImagePath,
      'idImagePath': idImagePath,
      'email': email,
      'accountHolderName': accountHolderName,
      'bankName': bankName,
      'bankAccountNumber': bankAccountNumber,
      'ifscCode': ifscCode,
      'upiId': upiId,
    };
  }

  factory RiderProfile.fromJson(Map<String, dynamic> json) {
    return RiderProfile(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      vehicleType:
          RiderVehicleType.fromString(json['vehicleType']?.toString()),
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      cityZone: json['cityZone']?.toString() ?? 'Ranchi',
      avatar: json['avatar']?.toString() ?? '',
      isOnline: json['isOnline'] as bool? ?? false,
      isAvailable: json['isAvailable'] as bool? ?? true,
      kycStatus: RiderKycStatus.fromString(json['kycStatus']?.toString()),
      drivingLicenseNumber: json['drivingLicenseNumber']?.toString() ?? '',
      rcNumber: json['rcNumber']?.toString() ?? '',
      idProofNumber: json['idProofNumber']?.toString() ?? '',
      dlImagePath: json['dlImagePath']?.toString() ?? '',
      dlBackImagePath: json['dlBackImagePath']?.toString() ?? '',
      rcImagePath: json['rcImagePath']?.toString() ?? '',
      idImagePath: json['idImagePath']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      accountHolderName: json['accountHolderName']?.toString() ?? '',
      bankName: json['bankName']?.toString() ?? '',
      bankAccountNumber: json['bankAccountNumber']?.toString() ?? '',
      ifscCode: json['ifscCode']?.toString() ?? '',
      upiId: json['upiId']?.toString() ?? '',
    );
  }
}

/// Auth & onboarding state exposed by `riderAuthProvider`.
class RiderAuthState {
  const RiderAuthState({
    this.isInitialized = false,
    this.isLoading = false,
    this.isAuthenticated = false,
    this.profile,
    this.errorMessage,
    this.devOtp,
  });

  final bool isInitialized;
  final bool isLoading;
  final bool isAuthenticated;
  final RiderProfile? profile;
  final String? errorMessage;
  final String? devOtp;

  RiderKycStatus get kycStatus =>
      profile?.kycStatus ?? RiderKycStatus.notSubmitted;

  RiderAuthState copyWith({
    bool? isInitialized,
    bool? isLoading,
    bool? isAuthenticated,
    RiderProfile? profile,
    bool clearProfile = false,
    String? errorMessage,
    bool clearError = false,
    String? devOtp,
    bool clearDevOtp = false,
  }) {
    return RiderAuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      profile: clearProfile ? null : (profile ?? this.profile),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      devOtp: clearDevOtp ? null : (devOtp ?? this.devOtp),
    );
  }
}
