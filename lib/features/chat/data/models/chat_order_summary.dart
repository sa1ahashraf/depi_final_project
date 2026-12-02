class ChatOrderSummary {
  final String? latestOrderId;
  final DateTime? latestOrderAt;
  final String? latestStatus;
  final String? activeOrderId;
  final DateTime? activeOrderAt;
  final String? activeOrderStatus;
  final List<String> medicineNames;

  const ChatOrderSummary({
    this.latestOrderId,
    this.latestOrderAt,
    this.latestStatus,
    this.activeOrderId,
    this.activeOrderAt,
    this.activeOrderStatus,
    this.medicineNames = const [],
  });

  bool get hasActiveOrder => activeOrderId != null;

  String? get orderReference {
    final orderId = activeOrderId ?? latestOrderId;
    if (orderId == null || orderId.isEmpty) return null;
    final shortId = orderId.length > 8
        ? orderId.substring(orderId.length - 8)
        : orderId;
    return 'طلب #$shortId';
  }

  bool matchesMedicineSearch(String query) {
    final normalized = query.trim().toLowerCase();
    return normalized.isEmpty ||
        medicineNames.any((name) => name.toLowerCase().contains(normalized));
  }

  ChatOrderSummary withOrder({
    required String orderId,
    required DateTime? createdAt,
    required String status,
    required bool isActive,
    required List<String> medicineNames,
  }) {
    final latestOrderIsNewer =
        latestOrderAt == null ||
        (createdAt != null && !createdAt.isBefore(latestOrderAt!));
    final activeOrderIsNewer =
        activeOrderAt == null ||
        (createdAt != null && !createdAt.isBefore(activeOrderAt!));

    return ChatOrderSummary(
      latestOrderId: latestOrderIsNewer ? orderId : latestOrderId,
      latestOrderAt: latestOrderIsNewer ? createdAt : latestOrderAt,
      latestStatus: latestOrderIsNewer ? status : latestStatus,
      activeOrderId: isActive && activeOrderIsNewer ? orderId : activeOrderId,
      activeOrderAt: isActive && activeOrderIsNewer ? createdAt : activeOrderAt,
      activeOrderStatus: isActive && activeOrderIsNewer
          ? status
          : activeOrderStatus,
      medicineNames: {...this.medicineNames, ...medicineNames}.toList(),
    );
  }
}
