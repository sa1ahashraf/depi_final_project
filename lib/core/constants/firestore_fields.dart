abstract final class FirestoreFields {
  // Common
  static const String id = 'id';
  static const String createdAt = 'createdAt';
  static const String updatedAt = 'updatedAt';
  static const String isActive = 'isActive';

  // Users
  static const String uid = 'uid';
  static const String name = 'name';
  static const String email = 'email';
  static const String phone = 'phone';
  static const String role = 'role';
  static const String photoUrl = 'photoUrl';

  // Pharmacies
  static const String ownerId = 'ownerId';
  static const String pharmacyId = 'pharmacyId';
  static const String approvalStatus = 'approvalStatus';
  static const String rejectionReason = 'rejectionReason';
  static const String address = 'address';
  static const String location = 'location';
  static const String latitude = 'latitude';
  static const String longitude = 'longitude';
  static const String imageUrl = 'imageUrl';
  static const String licenseUrl = 'licenseUrl';

  // Medicine Catalog
  static const String medicineName = 'medicineName';
  static const String medicineId = 'medicineId';
  static const String genericName = 'genericName';
  static const String strength = 'strength';
  static const String form = 'form';
  static const String category = 'category';
  static const String description = 'description';
  static const String searchKeywords = 'searchKeywords';

  // Inventory
  static const String price = 'price';
  static const String quantity = 'quantity';
  static const String reservedQuantity = 'reservedQuantity';
  static const String isAvailable = 'isAvailable';
  static const String publicVisible = 'publicVisible';

  // Orders
  static const String customerId = 'customerId';
  static const String items = 'items';
  static const String totalPrice = 'totalPrice';
  static const String unitPrice = 'unitPrice';
  static const String subtotal = 'subtotal';
  static const String deliveryFee = 'deliveryFee';
  static const String deliveryAddress = 'deliveryAddress';
  static const String status = 'status';
  static const String needsPharmacyConfirmation = 'needsPharmacyConfirmation';
  static const String paymentMethod = 'paymentMethod';
  static const String paymentStatus = 'paymentStatus';
  static const String paymentTransactionId = 'paymentTransactionId';
  static const String paidAt = 'paidAt';

  // Addresses
  static const String userId = 'userId';
  static const String label = 'label';
  static const String isDefault = 'isDefault';

  // Chat
  static const String customerName = 'customerName';
  static const String pharmacyName = 'pharmacyName';
  static const String customerPhotoUrl = 'customerPhotoUrl';
  static const String pharmacyPhotoUrl = 'pharmacyPhotoUrl';
  static const String customerPhone = 'customerPhone';
  static const String pharmacyPhone = 'pharmacyPhone';
  static const String lastMessage = 'lastMessage';
  static const String lastMessageAt = 'lastMessageAt';
  static const String lastMessageId = 'lastMessageId';
  static const String customerUnreadCount = 'customerUnreadCount';
  static const String pharmacyUnreadCount = 'pharmacyUnreadCount';
  static const String senderId = 'senderId';
  static const String senderRole = 'senderRole';
  static const String text = 'text';
  static const String isRead = 'isRead';
}
