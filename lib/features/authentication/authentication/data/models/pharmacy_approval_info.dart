import 'package:depi_final_project/core/enums/pharmacy_status.dart';

class PharmacyApprovalInfo {
  final PharmacyStatus status;
  final String? rejectionReason;
  final bool isActive;

  const PharmacyApprovalInfo({
    required this.status,
    required this.isActive,
    this.rejectionReason,
  });
}
