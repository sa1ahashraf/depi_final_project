import 'package:depi_final_project/features/customer/profile/domain/models/customer_profile.dart';

enum ProfileStatus { initial, loading, loaded, saving, failure }

class ProfileState {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.error,
  });

  final ProfileStatus status;
  final CustomerProfile? profile;
  final Object? error;

  bool get isLoading => status == ProfileStatus.loading;
  bool get isSaving => status == ProfileStatus.saving;

  ProfileState copyWith({
    ProfileStatus? status,
    CustomerProfile? profile,
    Object? error,
    bool clearError = false,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
