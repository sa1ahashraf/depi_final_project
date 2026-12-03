import 'package:depi_final_project/core/models/address_model.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/features/customer/cart/data/models/cart_pharmacy_group.dart';

/// Contract for customer-side order creation, tracking, and saved addresses.
abstract class CustomerOrderRepository {
  String get currentCustomerId;

  /// Updates the active authenticated customer ID when auth state changes.
  void setAuthenticatedCustomerId(String? customerId);

  /// Creates one [OrderModel] per selected [CartPharmacyGroup] using the
  /// agreed order contract ([OrderModel] / [OrderItemModel]).
  Future<List<OrderModel>> createOrdersFromCart({
    required List<CartPharmacyGroup> pharmacyGroups,
    required Map<String, dynamic> deliveryAddress,
    double deliveryFeePerPharmacy = 15.0,
    String paymentMethod = 'cash_on_delivery',
    String paymentStatus = 'unpaid',
    String? paymentTransactionId,
    DateTime? paidAt,
  });

  /// Live stream of all orders belonging to [customerId], newest first.
  Stream<List<OrderModel>> watchCustomerOrders([String? customerId]);

  /// Live stream of a single order by [orderId].
  Stream<OrderModel?> watchOrderById(String orderId);

  /// Cancels an order when it is still in `pending` state (and refunds if paid).
  Future<void> cancelOrder(String orderId);

  /// Requests a return & refund for a completed order.
  Future<void> requestReturn(String orderId, String reason);

  /// Returns saved delivery addresses for the customer.
  Future<List<AddressModel>> getSavedAddresses([String? customerId]);

  /// Persists or updates a delivery address for the customer.
  Future<AddressModel> saveAddress(AddressModel address);
}
