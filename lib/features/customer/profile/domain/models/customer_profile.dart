class CustomerProfile {
  const CustomerProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.emailVerified,
    required this.profileDocumentExists,
    this.photoUrl,
    this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final bool emailVerified;
  final bool profileDocumentExists;
  final String? photoUrl;
  final DateTime? createdAt;
}
