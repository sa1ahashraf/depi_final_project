import 'dart:typed_data';

class RegisterPharmacyParams {
  final String email;
  final String phone;
  final String password;
  final String address;
  final double latitude;
  final double longitude;
  final Uint8List licenseBytes;
  final String licenseFileName;

  const RegisterPharmacyParams({
    required this.email,
    required this.phone,
    required this.password,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.licenseBytes,
    required this.licenseFileName,
  });
}
