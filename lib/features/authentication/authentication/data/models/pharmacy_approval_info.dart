import 'package:depi_final_project/core/enums/pharmacy_status.dart';

class PharmacyApprovalInfo {
  final PharmacyStatus status;
  final String? rejectionReason;

  const PharmacyApprovalInfo({required this.status, this.rejectionReason});
}
