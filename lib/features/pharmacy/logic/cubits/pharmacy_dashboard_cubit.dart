import 'dart:async';

import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/pharmacy/data/repositories/pharmacy_repository.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyDashboardCubit extends Cubit<PharmacyDashboardState> {
  final PharmacyRepository repository;

  StreamSubscription<PharmacyDetailModel?>? _profileSub;
  StreamSubscription<List<OrderModel>>? _ordersSub;
  StreamSubscription<List<PharmacyInventoryItemModel>>? _inventorySub;

  PharmacyDashboardCubit({required this.repository})
    : super(const PharmacyDashboardState());

  Future<void> syncWithPharmacy(String? pharmacyId) async {
    final normalized = (pharmacyId != null && pharmacyId.trim().isNotEmpty)
        ? pharmacyId.trim()
        : null;
    if (normalized == state.pharmacyId &&
        (normalized == null ||
            state.status == PharmacyDashboardStatus.loaded ||
            state.status == PharmacyDashboardStatus.loading)) {
      return;
    }

    await _cancelSubscriptions();

    if (normalized == null) {
      emit(const PharmacyDashboardState());
      return;
    }

    emit(
      PharmacyDashboardState(
        status: PharmacyDashboardStatus.loading,
        pharmacyId: normalized,
      ),
    );

    _profileSub = repository
        .watchPharmacyProfile(normalized)
        .listen(
          (pharmacy) {
            emit(
              state.copyWith(
                pharmacy: pharmacy,
                status: state.status == PharmacyDashboardStatus.loading
                    ? PharmacyDashboardStatus.loaded
                    : state.status,
                clearError: true,
              ),
            );
          },
          onError: (Object error) {
            emit(
              state.copyWith(
                status: PharmacyDashboardStatus.error,
                errorMessage: _errorMessage(error),
              ),
            );
          },
        );

    _ordersSub = repository
        .watchPharmacyOrders(normalized)
        .listen(
          (orders) {
            emit(
              state.copyWith(
                orders: orders,
                status: PharmacyDashboardStatus.loaded,
                clearError: true,
              ),
            );
          },
          onError: (Object error) {
            emit(
              state.copyWith(
                status: PharmacyDashboardStatus.error,
                errorMessage: _errorMessage(error),
              ),
            );
          },
        );

    _inventorySub = repository
        .watchPharmacyInventory(normalized)
        .listen(
          (inventory) {
            emit(
              state.copyWith(
                inventory: inventory,
                status: PharmacyDashboardStatus.loaded,
                clearError: true,
              ),
            );
          },
          onError: (Object error) {
            emit(
              state.copyWith(
                status: PharmacyDashboardStatus.error,
                errorMessage: _errorMessage(error),
              ),
            );
          },
        );
  }

  Future<void> refresh() async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;

    if (pharmacyId == null || pharmacyId.isEmpty) return;

    await _cancelSubscriptions();

    emit(
      state.copyWith(status: PharmacyDashboardStatus.initial, clearError: true),
    );

    await syncWithPharmacy(pharmacyId);
  }

  void setWorkspaceTab(PharmacyWorkspaceTab tab) {
    emit(state.copyWith(workspaceTab: tab));
  }

  void openLowStockInventory() {
    emit(
      state.copyWith(
        workspaceTab: PharmacyWorkspaceTab.inventory,
        inventoryFilter: PharmacyInventoryFilter.lowStock,
      ),
    );
  }

  void updateOrdersSearchQuery(String query) {
    emit(state.copyWith(ordersSearchQuery: query));
  }

  void setIncomingFilter(PharmacyIncomingFilter filter) {
    emit(state.copyWith(incomingFilter: filter));
  }

  void updateHistorySearchQuery(String query) {
    emit(state.copyWith(historySearchQuery: query));
  }

  void setHistoryFilter(PharmacyHistoryFilter filter) {
    emit(state.copyWith(historyFilter: filter));
  }

  void updateInventorySearchQuery(String query) {
    emit(state.copyWith(inventorySearchQuery: query));
  }

  void setInventoryFilter(PharmacyInventoryFilter filter) {
    emit(state.copyWith(inventoryFilter: filter));
  }

  void setInventoryCategory(String category) {
    emit(state.copyWith(inventoryCategory: category));
  }

  void clearMessages() {
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }

  Future<bool> updateOrderStatus(
    String orderId,
    OrderStatus nextStatus, {
    String? rejectionReason,
  }) async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;
    if (pharmacyId == null || pharmacyId.isEmpty) {
      emit(state.copyWith(errorMessage: 'يرجى تسجيل الدخول بحساب الصيدلية.'));
      return false;
    }
    if (state.processingOrderIds.contains(orderId)) return false;

    emit(
      state.copyWith(
        processingOrderIds: {...state.processingOrderIds, orderId},
        clearError: true,
        clearSuccess: true,
      ),
    );

    try {
      await repository.updateOrderStatus(
        pharmacyId: pharmacyId,
        orderId: orderId,
        nextStatus: nextStatus,
        rejectionReason: rejectionReason,
      );
      final remaining = {...state.processingOrderIds}..remove(orderId);
      emit(
        state.copyWith(
          processingOrderIds: remaining,
          successMessage: _orderTransitionSuccessMessage(nextStatus),
        ),
      );
      return true;
    } catch (error) {
      final remaining = {...state.processingOrderIds}..remove(orderId);
      emit(
        state.copyWith(
          processingOrderIds: remaining,
          errorMessage: _errorMessage(error),
        ),
      );
      return false;
    }
  }

  Future<bool> addInventoryItem(PharmacyInventoryItemModel item) async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;
    if (pharmacyId == null || pharmacyId.isEmpty) {
      emit(state.copyWith(errorMessage: 'يرجى تسجيل الدخول بحساب الصيدلية.'));
      return false;
    }

    emit(
      state.copyWith(isMutating: true, clearError: true, clearSuccess: true),
    );
    try {
      await repository.addInventoryItem(pharmacyId: pharmacyId, item: item);
      emit(
        state.copyWith(
          isMutating: false,
          successMessage: 'تمت إضافة "${item.name}" إلى المخزون بنجاح',
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(isMutating: false, errorMessage: _errorMessage(error)),
      );
      return false;
    }
  }

  Future<bool> updateInventoryItem(PharmacyInventoryItemModel item) async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;
    if (pharmacyId == null || pharmacyId.isEmpty) {
      emit(state.copyWith(errorMessage: 'يرجى تسجيل الدخول بحساب الصيدلية.'));
      return false;
    }

    emit(
      state.copyWith(
        isMutating: true,
        processingInventoryIds: {...state.processingInventoryIds, item.id},
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      await repository.updateInventoryItem(pharmacyId: pharmacyId, item: item);
      final remaining = {...state.processingInventoryIds}..remove(item.id);
      emit(
        state.copyWith(
          isMutating: false,
          processingInventoryIds: remaining,
          successMessage: 'تم تحديث بيانات "${item.name}"',
        ),
      );
      return true;
    } catch (error) {
      final remaining = {...state.processingInventoryIds}..remove(item.id);
      emit(
        state.copyWith(
          isMutating: false,
          processingInventoryIds: remaining,
          errorMessage: _errorMessage(error),
        ),
      );
      return false;
    }
  }

  Future<bool> updateInventoryStockAndPrice({
    required String itemId,
    required double price,
    required int quantity,
    bool? isAvailable,
    bool? publicVisible,
  }) async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;
    if (pharmacyId == null || pharmacyId.isEmpty) {
      emit(state.copyWith(errorMessage: 'يرجى تسجيل الدخول بحساب الصيدلية.'));
      return false;
    }
    if (state.processingInventoryIds.contains(itemId)) return false;

    emit(
      state.copyWith(
        processingInventoryIds: {...state.processingInventoryIds, itemId},
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      await repository.updateInventoryStockAndPrice(
        pharmacyId: pharmacyId,
        itemId: itemId,
        price: price,
        quantity: quantity,
        isAvailable: isAvailable,
        publicVisible: publicVisible,
      );
      final remaining = {...state.processingInventoryIds}..remove(itemId);
      emit(
        state.copyWith(
          processingInventoryIds: remaining,
          successMessage: 'تم تحديث السعر والكمية بنجاح',
        ),
      );
      return true;
    } catch (error) {
      final remaining = {...state.processingInventoryIds}..remove(itemId);
      emit(
        state.copyWith(
          processingInventoryIds: remaining,
          errorMessage: _errorMessage(error),
        ),
      );
      return false;
    }
  }

  Future<bool> deleteInventoryItem(String itemId) async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;
    if (pharmacyId == null || pharmacyId.isEmpty) {
      emit(state.copyWith(errorMessage: 'يرجى تسجيل الدخول بحساب الصيدلية.'));
      return false;
    }

    emit(
      state.copyWith(
        processingInventoryIds: {...state.processingInventoryIds, itemId},
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      await repository.deleteInventoryItem(
        pharmacyId: pharmacyId,
        itemId: itemId,
      );
      final remaining = {...state.processingInventoryIds}..remove(itemId);
      emit(
        state.copyWith(
          processingInventoryIds: remaining,
          successMessage: 'تم حذف الدواء من المخزون',
        ),
      );
      return true;
    } catch (error) {
      final remaining = {...state.processingInventoryIds}..remove(itemId);
      emit(
        state.copyWith(
          processingInventoryIds: remaining,
          errorMessage: _errorMessage(error),
        ),
      );
      return false;
    }
  }

  Future<bool> togglePharmacyOpen(bool isOpen) async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;
    if (pharmacyId == null || pharmacyId.isEmpty) return false;

    emit(
      state.copyWith(isMutating: true, clearError: true, clearSuccess: true),
    );
    try {
      await repository.updatePharmacyAvailability(
        pharmacyId: pharmacyId,
        isOpen: isOpen,
      );
      emit(
        state.copyWith(
          isMutating: false,
          successMessage: isOpen
              ? 'الصيدلية متاحة الآن لاستقبال الطلبات'
              : 'تم إيقاف استقبال الطلبات مؤقتاً',
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(isMutating: false, errorMessage: _errorMessage(error)),
      );
      return false;
    }
  }

  Future<bool> updatePharmacyProfile({
    required String name,
    required String phone,
    required String address,
    required String deliveryTime,
  }) async {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId;
    if (pharmacyId == null || pharmacyId.isEmpty) return false;

    emit(
      state.copyWith(isMutating: true, clearError: true, clearSuccess: true),
    );
    try {
      await repository.updatePharmacyProfile(
        pharmacyId: pharmacyId,
        name: name,
        phone: phone,
        address: address,
        deliveryTime: deliveryTime,
      );
      emit(
        state.copyWith(
          isMutating: false,
          successMessage: 'تم تحديث بيانات الصيدلية بنجاح',
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(isMutating: false, errorMessage: _errorMessage(error)),
      );
      return false;
    }
  }

  Future<List<PharmacyInventoryItemModel>> searchCatalogMedicines(
    String query,
  ) {
    final pharmacyId = state.pharmacyId ?? repository.currentPharmacyId ?? '';
    return repository.searchCatalogMedicines(query, pharmacyId: pharmacyId);
  }

  String _orderTransitionSuccessMessage(OrderStatus nextStatus) =>
      switch (nextStatus) {
        OrderStatus.accepted => 'تم قبول الطلب بنجاح',
        OrderStatus.rejected => 'تم رفض الطلب',
        OrderStatus.preparing => 'تم بدء تحضير الطلب',
        OrderStatus.ready => 'تم تأكيد جاهزية الطلب للتوصيل',
        OrderStatus.completed => 'تم تأكيد تسليم الطلب بنجاح',
        _ => 'تم تحديث حالة الطلب',
      };

  String _errorMessage(Object error) {
    if (error is PharmacyRepositoryException) return error.message;
    return error.toString();
  }

  Future<void> _cancelSubscriptions() async {
    await _profileSub?.cancel();
    await _ordersSub?.cancel();
    await _inventorySub?.cancel();
    _profileSub = null;
    _ordersSub = null;
    _inventorySub = null;
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    return super.close();
  }
}
