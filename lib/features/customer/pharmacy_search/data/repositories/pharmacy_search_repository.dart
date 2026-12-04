import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';

import '../models/pharmacy_search_bounds.dart';

abstract class PharmacySearchRepository {
  Stream<List<PharmacyDetailModel>> getPharmaciesStream(
    PharmacySearchBounds bounds,
  );
  Stream<List<PharmacyInventoryItemModel>> getInventoryForPharmaciesStream(
    List<String> pharmacyIds,
  );
  Future<PharmacyDetailModel?> getPharmacyById(String pharmacyId);
  Future<List<PharmacyInventoryItemModel>> getInventoryForPharmacy(
    String pharmacyId,
  );
}
