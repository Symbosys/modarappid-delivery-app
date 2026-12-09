/// Order lifecycle stages aligned with `moda-backend` `OrderStatusEnum`.
enum DeliveryOrderStage {
  readyForPickup('READY_FOR_PICKUP', 'Ready for Pickup'),
  partnerAssigned('PARTNER_ASSIGNED', 'Head to Store'),
  pickedUp('PICKED_UP', 'Picked Up'),
  outForDelivery('OUT_FOR_DELIVERY', 'Out for Delivery'),
  delivered('DELIVERED', 'Delivered'),
  cancelled('CANCELLED', 'Cancelled');

  const DeliveryOrderStage(this.apiValue, this.label);
  final String apiValue;
  final String label;

  bool get isActiveTrip =>
      this == partnerAssigned || this == pickedUp || this == outForDelivery;

  static DeliveryOrderStage fromString(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    for (final stage in values) {
      if (stage.apiValue == normalized) return stage;
    }
    return DeliveryOrderStage.readyForPickup;
  }
}

enum DeliveryPaymentMethod {
  prepaid('PREPAID', 'Prepaid'),
  cod('COD', 'Cash on Delivery');

  const DeliveryPaymentMethod(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DeliveryPaymentMethod fromString(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    if (normalized == 'COD') return DeliveryPaymentMethod.cod;
    return DeliveryPaymentMethod.prepaid;
  }
}

/// Line item summary aligned with `moda-backend` `OrderItem`.
class DeliveryOrderItemSummary {
  const DeliveryOrderItemSummary({
    required this.productName,
    required this.size,
    required this.color,
    required this.quantity,
    required this.unitPrice,
    this.brand = '',
  });

  final String productName;
  final String brand;
  final String size;
  final String color;
  final int quantity;
  final double unitPrice;

  factory DeliveryOrderItemSummary.fromJson(Map<String, dynamic> json) {
    return DeliveryOrderItemSummary(
      productName: json['productName']?.toString() ?? 'Apparel Item',
      brand: json['brand']?.toString() ?? '',
      size: json['size']?.toString() ?? 'M',
      color: json['color']?.toString() ?? 'Standard',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Complete delivery assignment task for a ModaRappid rider.
class DeliveryOrderTask {
  const DeliveryOrderTask({
    required this.orderId,
    required this.orderNumber,
    required this.stage,
    required this.storeId,
    required this.storeName,
    required this.storeAddress,
    required this.storePhone,
    required this.storeLatitude,
    required this.storeLongitude,
    required this.customerName,
    required this.customerPhone,
    required this.dropAddress,
    required this.dropArea,
    required this.dropCity,
    required this.dropPincode,
    required this.dropLatitude,
    required this.dropLongitude,
    required this.pickupDistanceKm,
    required this.dropDistanceKm,
    required this.estimatedMinutes,
    required this.orderTotal,
    required this.riderEarning,
    this.surgeBonus = 0,
    required this.paymentMethod,
    this.items = const [],
    this.deliveryOtp = '4829',
    this.placedAt,
  });

  final String orderId;
  final String orderNumber;
  final DeliveryOrderStage stage;
  final String storeId;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final double storeLatitude;
  final double storeLongitude;

  final String customerName;
  final String customerPhone;
  final String dropAddress;
  final String dropArea;
  final String dropCity;
  final String dropPincode;
  final double dropLatitude;
  final double dropLongitude;

  final double pickupDistanceKm;
  final double dropDistanceKm;
  final int estimatedMinutes;
  final double orderTotal;
  final double riderEarning;
  final double surgeBonus;
  final DeliveryPaymentMethod paymentMethod;
  final List<DeliveryOrderItemSummary> items;
  final String deliveryOtp;
  final DateTime? placedAt;

  double get totalTripPayout => riderEarning + surgeBonus;
  double get totalDistanceKm => pickupDistanceKm + dropDistanceKm;
  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  DeliveryOrderTask copyWith({
    DeliveryOrderStage? stage,
  }) {
    return DeliveryOrderTask(
      orderId: orderId,
      orderNumber: orderNumber,
      stage: stage ?? this.stage,
      storeId: storeId,
      storeName: storeName,
      storeAddress: storeAddress,
      storePhone: storePhone,
      storeLatitude: storeLatitude,
      storeLongitude: storeLongitude,
      customerName: customerName,
      customerPhone: customerPhone,
      dropAddress: dropAddress,
      dropArea: dropArea,
      dropCity: dropCity,
      dropPincode: dropPincode,
      dropLatitude: dropLatitude,
      dropLongitude: dropLongitude,
      pickupDistanceKm: pickupDistanceKm,
      dropDistanceKm: dropDistanceKm,
      estimatedMinutes: estimatedMinutes,
      orderTotal: orderTotal,
      riderEarning: riderEarning,
      surgeBonus: surgeBonus,
      paymentMethod: paymentMethod,
      items: items,
      deliveryOtp: deliveryOtp,
      placedAt: placedAt,
    );
  }

  factory DeliveryOrderTask.fromJson(Map<String, dynamic> json) {
    final store = json['store'] is Map<String, dynamic>
        ? json['store'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final address = json['deliveryAddress'] is Map<String, dynamic>
        ? json['deliveryAddress'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawItems = json['items'] is List ? json['items'] as List : const [];

    return DeliveryOrderTask(
      orderId: json['orderId']?.toString() ?? json['id']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ??
          json['orderId']?.toString() ??
          json['id']?.toString() ??
          '',
      stage: DeliveryOrderStage.fromString(json['orderStatus']?.toString()),
      storeId: store['id']?.toString() ?? json['storeId']?.toString() ?? '',
      storeName: store['name']?.toString() ??
          json['storeName']?.toString() ??
          'ModaRappid Store',
      storeAddress: store['addressText']?.toString() ??
          json['storeAddress']?.toString() ??
          '',
      storePhone: store['phone']?.toString() ?? '',
      storeLatitude: (store['latitude'] as num?)?.toDouble() ?? 23.3441,
      storeLongitude: (store['longitude'] as num?)?.toDouble() ?? 85.3096,
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerPhone: address['contactPhone']?.toString() ??
          json['customerPhone']?.toString() ??
          '',
      dropAddress: address['houseNo']?.toString() ??
          json['dropAddress']?.toString() ??
          '',
      dropArea:
          address['area']?.toString() ?? json['dropArea']?.toString() ?? '',
      dropCity:
          address['city']?.toString() ?? json['dropCity']?.toString() ?? 'Ranchi',
      dropPincode: address['pincode']?.toString() ?? '',
      dropLatitude: (address['latitude'] as num?)?.toDouble() ?? 23.3621,
      dropLongitude: (address['longitude'] as num?)?.toDouble() ?? 85.3218,
      pickupDistanceKm:
          (json['pickupDistanceKm'] as num?)?.toDouble() ?? 1.2,
      dropDistanceKm: (json['dropDistanceKm'] as num?)?.toDouble() ?? 2.4,
      estimatedMinutes:
          (json['estimatedDeliveryMinutes'] as num?)?.toInt() ?? 22,
      orderTotal: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      riderEarning: (json['riderEarning'] as num?)?.toDouble() ?? 55,
      surgeBonus: (json['surgeBonus'] as num?)?.toDouble() ?? 0,
      paymentMethod:
          DeliveryPaymentMethod.fromString(json['paymentMethod']?.toString()),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(DeliveryOrderItemSummary.fromJson)
          .toList(),
      deliveryOtp: json['deliveryOtp']?.toString() ?? '4829',
      placedAt: DateTime.tryParse(json['placedAt']?.toString() ?? ''),
    );
  }
}

/// Daily rider KPIs and available delivery feed returned by Dashboard.
class RiderDashboardSummary {
  const RiderDashboardSummary({
    required this.todayEarnings,
    required this.tripsCompleted,
    required this.onlineHours,
    required this.acceptanceRate,
    this.isOnline,
    this.isAvailable = true,
    this.availableOrders = const [],
    this.activeOrder,
    this.incomingRequest,
  });

  final double todayEarnings;
  final int tripsCompleted;
  final double onlineHours;
  final int acceptanceRate;
  final bool? isOnline;
  final bool isAvailable;
  final List<DeliveryOrderTask> availableOrders;
  final DeliveryOrderTask? activeOrder;
  final DeliveryOrderTask? incomingRequest;
}
